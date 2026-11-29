"""
Learning Galaxy フェーズ2の実験: 講義の星(トピック1つ=星1個)を CORE_EXTRACTION だけから作れるか。
設計は README.md。DB への書き込みはしない。LLM は呼ばない(embedding だけ、--embed-one / --embed-all のとき呼ぶ)。

  Q1 CORE_EXTRACTION だけで星の材料(title / keywords)は足りるか
  Q2 CORE_EXTRACTION のトピック数と lecture_topics の件数は一致するか
  Q3 ACADEMIC 以外のトピックはあるか
  Q4 講義の星の1日あたりは、2026-11-24 の結果(開発者 3.63 / 友人A 3.24 / 友人B 2.17)と一致するか
  Q5 星の embedding(title + keywords)の時間・トークン・費用、近傍の様子
  Q6 星を作る関数は、同じ入力に2回かけて同じ結果になるか

使い方:
  .venv/bin/python <this>/run.py --dry-run      # R2 と DB を読むだけ。embedding は呼ばない
  .venv/bin/python <this>/run.py --embed-one    # 開発者の1講義だけ embedding を呼ぶ
  .venv/bin/python <this>/run.py --embed-all    # 3人の全星の embedding を呼ぶ
"""

import argparse
import asyncio
import json
import os
import random
import statistics
import sys
import time
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[4]
sys.path.insert(0, str(REPO_ROOT / "lefture_backend"))

from dotenv import load_dotenv  # noqa: E402

load_dotenv(REPO_ROOT / "lefture_backend" / ".env")

from supabase import create_client  # noqa: E402

from app.core.r2_storage import R2StorageService  # noqa: E402
from app.services.helpers.llm_unified import BillingEngine  # noqa: E402
from app.services.knowledge_index import KNOWLEDGE_EMBEDDING_DIMENSIONS, KNOWLEDGE_EMBEDDING_MODEL, _embed  # noqa: E402

ALLOWLIST = REPO_ROOT / "tools" / "experiment_privacy" / "allowlist.json"
RESULTS = HERE / "results"
STAR_TOPIC_TYPES = {"ACADEMIC"}  # 星にするトピックの種類(Q3で確認する想定)
WINDOW = (date(2026, 9, 28), date(2026, 11, 20))  # 2026-11-24_daily_star_yield と同じ期間
PREVIOUS_PER_DAY = {"developer": 3.63, "friend-a": 3.24, "friend-b": 2.17}  # 同実験の結果
EMBED_BATCH = 50


# ---------------------------------------------------------------- 星を作る関数(純粋関数。本番に移す想定)

def normalize_keywords(raw) -> list[dict]:
    """CORE_EXTRACTION の keywords は {"keyword", "definition"} の形が大半で、古い講義は文字列だけ。両方を受ける。"""
    out = []
    for k in raw or []:
        if isinstance(k, str):
            name, definition = k.strip(), ""
        elif isinstance(k, dict):
            name = str(k.get("keyword") or "").strip()
            definition = str(k.get("definition") or "").strip()
        else:
            continue
        if name:
            out.append({"keyword": name, "definition": definition})
    return out


def embedding_texts(title: str, keywords: list[dict], summary: str) -> dict:
    """embedding に入れる文の3案。書式は knowledge_index の文書側(title: ... | text: ...)に合わせる。"""
    names = ", ".join(k["keyword"] for k in keywords)
    return {
        "title": f"title: {title} | text: none",
        "summary": f"title: {title} | text: {summary or 'none'}",
        "summary_keywords": f"title: {title} | text: {summary or 'none'} Keywords: {names or 'none'}",
    }


def build_stars(core: dict, summaries: dict | None = None) -> tuple[list[dict], list[str], Counter]:
    """CORE_EXTRACTION の出力と lecture_topics の summary から、講義の星の行(DB に入れる前の形)を作る。

    戻り値: (星のリスト, 問題のリスト, 星にしなかったトピックの種類の数)
    """
    stars: list[dict] = []
    problems: list[str] = []
    skipped: Counter = Counter()
    seen_idx: set = set()
    for t in core.get("topics") or []:
        ttype = t.get("topic_type")
        if ttype not in STAR_TOPIC_TYPES:
            skipped[str(ttype)] += 1
            continue
        idx = t.get("idx")
        title = (t.get("title") or "").strip() if isinstance(t.get("title"), str) else ""
        keywords = normalize_keywords(t.get("keywords"))
        if not isinstance(idx, int):
            problems.append(f"idx is not int: {idx!r}")
            continue
        if idx in seen_idx:
            problems.append(f"duplicate idx {idx}")
            continue
        seen_idx.add(idx)
        if not title:
            problems.append(f"empty title at idx {idx}")
            continue
        summary = ((summaries or {}).get(idx) or "").strip()
        stars.append({
            "topic_idx": idx,
            "title": title,
            "description": summary,  # lecture_topics.summary(DETAIL_CONTENTS_GENERATION が書く)。CORE_EXTRACTION の summary はほぼ空
            "keywords": [k["keyword"] for k in keywords],
            "has_summary": bool(summary),
            "embedding_texts": embedding_texts(title, keywords, summary),
        })
    stars.sort(key=lambda s: s["topic_idx"])
    return stars, problems, skipped


# ---------------------------------------------------------------- 読み込み

def load_users() -> list[dict]:
    out = []
    for u in json.loads(ALLOWLIST.read_text())["users"]:
        out.append({"label": u["label"].split(" ")[0], "user_id": u["user_id"]})
    return out


def lecture_day(row: dict) -> date:
    ts = row.get("lecture_datetime") or row["created_at"]
    return datetime.fromisoformat(ts.replace("Z", "+00:00")).date()


def load_user(client, r2: R2StorageService, user: dict) -> dict:
    uid = user["user_id"]
    lectures_all = client.table("lectures").select("id, title, lecture_datetime, created_at, deleted_at").eq("user_id", uid).execute().data
    lectures = [x for x in lectures_all if x["deleted_at"] is None]
    topics = client.table("lecture_topics").select("lecture_id, index, summary, deleted_at").eq("user_id", uid).execute().data
    lt_count = Counter(t["lecture_id"] for t in topics if t["deleted_at"] is None)
    summaries: dict = defaultdict(dict)
    for t in topics:
        if t["deleted_at"] is None:
            summaries[t["lecture_id"]][t["index"]] = t["summary"]
    jobs = client.table("processing_jobs").select("lecture_id, status, created_at").eq("user_id", uid).execute().data
    latest_job: dict = {}
    for j in sorted(jobs, key=lambda j: j["created_at"]):
        latest_job[j["lecture_id"]] = j["status"]
    job_count = Counter(j["lecture_id"] for j in jobs)

    def fetch(lec):
        return lec["id"], r2.load_json_cache(f"{uid}/{lec['id']}/pipeline_logs/core_extraction.json")

    with ThreadPoolExecutor(max_workers=8) as ex:
        cores = dict(ex.map(fetch, lectures))
    return {
        "user": user, "lectures": lectures, "trashed": len(lectures_all) - len(lectures),
        "lt_count": lt_count, "summaries": summaries, "latest_job": latest_job, "job_count": job_count, "cores": cores,
    }


# ---------------------------------------------------------------- 集計

def analyse(data: dict) -> dict:
    label = data["user"]["label"]
    rows, all_problems = [], []
    types: Counter = Counter()
    kw_counts: list[int] = []
    sum_lens: list[int] = []
    no_summary = 0
    title_lens: list[int] = []
    for lec in data["lectures"]:
        core = data["cores"].get(lec["id"])
        lt = data["lt_count"].get(lec["id"], 0)
        row = {"lecture_id": lec["id"], "date": lecture_day(lec).isoformat(), "n_lecture_topics": lt,
               "latest_job_status": data["latest_job"].get(lec["id"]), "jobs": data["job_count"].get(lec["id"], 0)}
        if core is None:
            row.update(core_file=False, n_core_topics=None, n_stars=0, status="no_core_file" if lt == 0 else "no_core_file_but_has_topics")
            rows.append(row)
            continue
        stars, problems, skipped = build_stars(core, data["summaries"].get(lec["id"]))
        # Q6: 同じ入力に2回かけて同じ結果か
        stars2, _, _ = build_stars(json.loads(json.dumps(core)), data["summaries"].get(lec["id"]))
        row["idempotent"] = json.dumps(stars, sort_keys=True) == json.dumps(stars2, sort_keys=True)
        for t in core.get("topics") or []:
            types[str(t.get("topic_type"))] += 1
        for s in stars:
            kw_counts.append(len(s["keywords"]))
            if s["has_summary"]:
                sum_lens.append(len(s["description"]))
            else:
                no_summary += 1
            title_lens.append(len(s["title"]))
        row.update(core_file=True, n_core_topics=len(core.get("topics") or []), n_stars=len(stars),
                   skipped_types=dict(skipped), problems=problems)
        if problems:
            all_problems += [f"{lec['id']}: {p}" for p in problems]
        if len(stars) == lt:
            row["status"] = "match"
        elif lt == 0:
            row["status"] = "no_lecture_topics"
        elif len(stars) > lt:
            row["status"] = "core_more_than_lecture_topics"
        else:
            row["status"] = "core_fewer_than_lecture_topics"
        row["stars"] = stars
        rows.append(row)

    with_core = [r for r in rows if r.get("core_file")]
    status = Counter(r["status"] for r in rows)
    days = (WINDOW[1] - WINDOW[0]).days + 1
    in_window = [r for r in rows if WINDOW[0] <= date.fromisoformat(r["date"]) <= WINDOW[1]]
    stars_win = sum(r["n_stars"] for r in in_window)
    lt_win = sum(r["n_lecture_topics"] for r in in_window if r["n_lecture_topics"] > 0)
    return {
        "label": label, "lectures": len(rows), "trashed_excluded": data["trashed"],
        "with_core_file": len(with_core), "status": dict(status),
        "topic_types": dict(types), "stars_total": sum(r["n_stars"] for r in rows),
        "lecture_topics_total": sum(r["n_lecture_topics"] for r in rows),
        "stars_per_lecture": {"mean": round(statistics.mean([r["n_stars"] for r in with_core]), 2) if with_core else None,
                              "median": statistics.median([r["n_stars"] for r in with_core]) if with_core else None},
        "keywords_per_star": {"mean": round(statistics.mean(kw_counts), 2) if kw_counts else None,
                              "zero_keywords": sum(1 for k in kw_counts if k == 0), "stars": len(kw_counts),
                              "without_summary": no_summary,
                              "summary_chars": {"mean": round(statistics.mean(sum_lens), 1) if sum_lens else None,
                                                "max": max(sum_lens) if sum_lens else None}},
        "title_chars": {"mean": round(statistics.mean(title_lens), 1) if title_lens else None,
                        "max": max(title_lens) if title_lens else None},
        "problems": all_problems, "not_idempotent": [r["lecture_id"] for r in with_core if not r.get("idempotent", True)],
        "per_day": {"window": [WINDOW[0].isoformat(), WINDOW[1].isoformat()], "days": days,
                    "lectures": len(in_window), "stars_from_core": stars_win,
                    "stars_per_day_from_core": round(stars_win / days, 2),
                    "topics_from_lecture_topics": lt_win, "per_day_from_lecture_topics": round(lt_win / days, 2),
                    "previous_result": PREVIOUS_PER_DAY.get(label)},
        "rows": rows,
    }


# ---------------------------------------------------------------- embedding (Q5)

def cosine(a: list[float], b: list[float]) -> float:
    dot = sum(x * y for x, y in zip(a, b))
    na = sum(x * x for x in a) ** 0.5
    nb = sum(y * y for y in b) ** 0.5
    return dot / (na * nb) if na and nb else 0.0


async def embed_texts(texts: list[str], billing: BillingEngine) -> tuple[list[list[float]], int, float]:
    t0 = time.perf_counter()
    vecs, total_tokens = [], 0
    for i in range(0, len(texts), EMBED_BATCH):
        v, tok = await _embed(texts[i:i + EMBED_BATCH])
        billing.add_token_cost(KNOWLEDGE_EMBEDDING_MODEL, tok, 0)
        vecs += v
        total_tokens += tok
    return vecs, total_tokens, time.perf_counter() - t0


def neighbours(items: list[dict], vecs: list[list[float]], pick: list[int], k: int = 3) -> list[dict]:
    out = []
    for i in pick:
        sims = sorted(((cosine(vecs[i], vecs[j]), j) for j in range(len(items)) if j != i and items[j]["lecture_id"] != items[i]["lecture_id"]),
                      key=lambda p: -p[0])[:k]
        out.append({"star": items[i]["title"], "neighbours": [{"sim": round(s, 3), "title": items[j]["title"]} for s, j in sims]})
    return out


async def run_embedding(analysis: list[dict], mode: str, variant: str) -> dict:
    billing = BillingEngine()
    dev = next(a for a in analysis if a["label"] == "developer")
    if mode == "one":
        lec = next(r for r in sorted(dev["rows"], key=lambda r: -r["n_stars"]) if r["n_stars"] >= 4)
        items = [{"lecture_id": lec["lecture_id"], "title": s["title"], "texts": s["embedding_texts"]} for s in lec["stars"]]
    else:
        items = [{"lecture_id": r["lecture_id"], "label": a["label"], "title": s["title"], "texts": s["embedding_texts"]}
                 for a in analysis for r in a["rows"] for s in r.get("stars", [])]
    if mode == "one":
        # 1講義では、3案すべてを試して、トークン数・時間・費用と、星どうしの類似度を比べる
        per_variant = {}
        for v in ("title", "summary", "summary_keywords"):
            b = BillingEngine()
            vecs_v, tok_v, sec_v = await embed_texts([i["texts"][v] for i in items], b)
            per_variant[v] = {"tokens": tok_v, "tokens_per_star": round(tok_v / len(items), 1), "seconds": round(sec_v, 2),
                              "cost_usd": round(b.total_usd(), 6), "dims": sorted({len(x) for x in vecs_v}),
                              "similarity": [{"a": items[i]["title"], "b": items[j]["title"], "sim": round(cosine(vecs_v[i], vecs_v[j]), 3)}
                                             for i in range(len(items)) for j in range(i + 1, len(items))]}
        return {"mode": "one", "stars_embedded": len(items), "expected_dims": KNOWLEDGE_EMBEDDING_DIMENSIONS, "variants": per_variant}
    for i in items:
        i["text"] = i["texts"][variant]
    vecs, tokens, seconds = await embed_texts([i["text"] for i in items], billing)
    dims = {len(v) for v in vecs}
    result = {"mode": mode, "variant": variant, "stars_embedded": len(items), "dims": sorted(dims), "expected_dims": KNOWLEDGE_EMBEDDING_DIMENSIONS,
              "tokens": tokens, "seconds": round(seconds, 2), "cost_usd": round(billing.total_usd(), 6),
              "tokens_per_star": round(tokens / len(items), 1) if items else None}
    # ベクトルは捨てない(お金をかけて作ったもの)。git 管理外の vectors/ に保存する
    vdir = HERE / "vectors"
    vdir.mkdir(exist_ok=True)
    vpath = vdir / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_{variant}_vectors.json"
    vpath.write_text(json.dumps({"model": KNOWLEDGE_EMBEDDING_MODEL, "dims": KNOWLEDGE_EMBEDDING_DIMENSIONS, "variant": variant,
                                 "items": [{"lecture_id": it["lecture_id"], "label": it["label"], "title": it["title"], "vector": v}
                                           for it, v in zip(items, vecs)]}, ensure_ascii=False))
    result["vectors_saved_to"] = str(vpath.relative_to(REPO_ROOT))
    # 近傍の目視確認は開発者の星だけ(友人の内容は結果に残さない)
    dev_idx = [i for i, it in enumerate(items) if it["label"] == "developer"]
    pick = random.Random(0).sample(dev_idx, min(8, len(dev_idx)))
    result["developer_nearest_other_lecture"] = neighbours(items, vecs, pick)
    return result


# ---------------------------------------------------------------- main

def main() -> None:
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--dry-run", action="store_true", help="R2 と DB を読むだけ。embedding は呼ばない")
    g.add_argument("--embed-one", action="store_true", help="開発者の1講義だけ embedding を呼ぶ")
    g.add_argument("--embed-all", action="store_true", help="3人の全星の embedding を呼ぶ")
    ap.add_argument("--variant", choices=["title", "summary", "summary_keywords"], default="summary",
                    help="--embed-all で埋める文の案(--embed-one は3案とも試す)")
    args = ap.parse_args()

    client = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    r2 = R2StorageService()
    t0 = time.perf_counter()
    analysis = [analyse(load_user(client, r2, u)) for u in load_users()]
    read_seconds = round(time.perf_counter() - t0, 1)

    print(f"read R2 + Supabase: {read_seconds}s")
    for a in analysis:
        print(f"\n== {a['label']} ==")
        print(f"lectures {a['lectures']} (trashed excluded {a['trashed_excluded']}), with core file {a['with_core_file']}")
        print(f"status: {a['status']}")
        print(f"topic types in CORE_EXTRACTION: {a['topic_types']}")
        print(f"stars from core {a['stars_total']} / lecture_topics {a['lecture_topics_total']}  stars per lecture {a['stars_per_lecture']}")
        print(f"keywords per star {a['keywords_per_star']}  title chars {a['title_chars']}")
        print(f"per day (window {a['per_day']['window']}): from core {a['per_day']['stars_per_day_from_core']} / "
              f"from lecture_topics {a['per_day']['per_day_from_lecture_topics']} / previous result {a['per_day']['previous_result']}")
        print(f"problems {len(a['problems'])}, not idempotent {len(a['not_idempotent'])}")
        for p in a["problems"][:5]:
            print("   problem:", p)

    all_stars = [s for a in analysis for r in a["rows"] for s in r.get("stars", [])]
    chars_by_variant = {v: sum(len(s["embedding_texts"][v]) for s in all_stars) for v in ("title", "summary", "summary_keywords")}
    print(f"\nstars to embed: {len(all_stars)}; characters per variant {chars_by_variant}")
    for v, ch in chars_by_variant.items():
        print(f"  {v}: cost upper bound if 1 token per character ${ch * 0.20 / 1e6:.4f} ({KNOWLEDGE_EMBEDDING_MODEL}, $0.20 / 1M tokens)")
    all_texts = all_stars

    out = {"timestamp": datetime.now().strftime("%Y%m%d_%H%M%S"), "mode": "dry-run" if args.dry_run else ("embed-one" if args.embed_one else "embed-all"),
           "read_seconds": read_seconds, "embedding_model": KNOWLEDGE_EMBEDDING_MODEL, "stars_to_embed": len(all_stars),
           "characters_by_variant": chars_by_variant, "users": []}
    for a in analysis:
        slim = {k: v for k, v in a.items() if k != "rows"}
        # 星の中身(タイトル・keywords)は開発者のものだけ結果に残す。友人は件数だけ
        slim["lectures_detail"] = [
            {k: v for k, v in r.items() if k != "stars"} | ({"stars": r.get("stars", [])} if a["label"] == "developer" else {})
            for r in a["rows"]]
        out["users"].append(slim)

    if not args.dry_run:
        mode = "one" if args.embed_one else "all"
        print(f"\ncalling embedding ({mode}) ...")
        out["embedding"] = asyncio.run(run_embedding(analysis, mode, args.variant))
        print(json.dumps(out["embedding"], ensure_ascii=False, indent=1))

    RESULTS.mkdir(exist_ok=True)
    path = RESULTS / f"{out['timestamp']}_{out['mode'].replace('-', '_')}.json"
    path.write_text(json.dumps(out, ensure_ascii=False, indent=1, default=str))
    print("\nsaved", path.relative_to(REPO_ROOT))


if __name__ == "__main__":
    main()
