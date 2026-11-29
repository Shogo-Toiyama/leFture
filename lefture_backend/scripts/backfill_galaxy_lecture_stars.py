#!/usr/bin/env python3
"""
Learning Galaxy: 既存の講義に「講義の星」を作るバックフィル(一度きりのローカル実行)。

新しい講義は FINALIZE_JOB が rebuild_lecture_star(app/services/galaxy_stars.py)で星を作る。
このスクリプトは、それより前に分析が終わった講義に、同じ関数で星を作るだけ(ここだけの特別なロジックは
「対象の講義を選ぶ」部分のみ)。

対象: 分析ジョブ(processing_jobs)が COMPLETED になったことがあり、チュートリアル(metadata.is_tutorial)でない講義。
  ゴミ箱の講義も対象にする(FINALIZE_JOB で作られた星と同じく、数える関数がゴミ箱の間は除外し、戻すと数える)。
  名前(title / title_generated)が無い講義は rebuild_lecture_star が星にしない。
  既に星がある講義は、--rebuild-existing を付けない限り飛ばす。

使い方 (リポジトリのルートから):
    .venv/bin/python lefture_backend/scripts/backfill_galaxy_lecture_stars.py
        dry-run(既定)。DB を読むだけ。対象数と embedding の費用の見積もりを出す。書き込み・API 呼び出しはしない。
    .venv/bin/python lefture_backend/scripts/backfill_galaxy_lecture_stars.py --user-id <uid> --run
        1ユーザーだけ実行。
    .venv/bin/python lefture_backend/scripts/backfill_galaxy_lecture_stars.py --run
        全ユーザー分を実行。

途中で止めても安全: 再実行すると、まだ星が無い講義だけを処理する。
"""
import argparse
import asyncio
import json
import os
import sys
import time
from collections import Counter
from datetime import datetime

_BACKEND_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if _BACKEND_ROOT not in sys.path:
    sys.path.insert(0, _BACKEND_ROOT)

from dotenv import load_dotenv  # noqa: E402

load_dotenv(os.path.join(_BACKEND_ROOT, ".env"))

from app.core.supabase import get_supabase_client  # noqa: E402
from app.services.galaxy_stars import build_lecture_star, rebuild_lecture_star  # noqa: E402
from app.services.helpers.llm_unified import PRICE_MATRIX, BillingEngine  # noqa: E402
from app.services.knowledge_index import KNOWLEDGE_EMBEDDING_MODEL  # noqa: E402

PAGE = 1000


def _all(query_fn) -> list[dict]:
    """Supabase の1回の上限(1000行)を超えて全件読む。"""
    out, start = [], 0
    while True:
        rows = query_fn().range(start, start + PAGE - 1).execute().data or []
        out.extend(rows)
        if len(rows) < PAGE:
            return out
        start += PAGE


def select_targets(supabase, user_id: str | None) -> tuple[list[dict], Counter]:
    stats = Counter()

    def jobs_q():
        q = supabase.table("processing_jobs").select("lecture_id").eq("status", "COMPLETED")
        return q.eq("user_id", user_id) if user_id else q

    completed = {j["lecture_id"] for j in _all(jobs_q)}

    def lectures_q():
        q = (supabase.table("lectures")
             .select("id, user_id, title, title_generated, summary, lecture_datetime, created_at, deleted_at, metadata")
             .order("id"))
        return q.eq("user_id", user_id) if user_id else q

    lectures = _all(lectures_q)

    def stars_q():
        q = supabase.table("galaxy_stars").select("source_id").eq("source", "lecture").is_("deleted_at", "null")
        return q.eq("user_id", user_id) if user_id else q

    starred = {s["source_id"] for s in _all(stars_q)}

    targets = []
    for lec in lectures:
        stats["lectures_total"] += 1
        if (lec.get("metadata") or {}).get("is_tutorial") is True:
            stats["skip_tutorial"] += 1
            continue
        if lec["id"] not in completed:
            stats["skip_not_completed"] += 1
            continue
        if lec["id"] in starred:
            stats["already_starred"] += 1
            lec["_starred"] = True
        if lec.get("deleted_at"):
            stats["trashed_included"] += 1
        targets.append(lec)
    return targets, stats


def load_topics(supabase, lecture_ids: list[str]) -> dict[str, list[dict]]:
    by_lecture: dict[str, list[dict]] = {}
    for i in range(0, len(lecture_ids), 200):
        chunk = lecture_ids[i:i + 200]
        rows = _all(lambda: supabase.table("lecture_topics")
                    .select("lecture_id, index, topic_title, summary, topic_type")
                    .in_("lecture_id", chunk).is_("deleted_at", "null").order("id"))
        for r in rows:
            by_lecture.setdefault(r["lecture_id"], []).append(r)
    return by_lecture


async def run_all(supabase, todo: list[dict], concurrency: int) -> dict:
    billing = BillingEngine(task_type="GALAXY_STARS_BACKFILL")
    sem = asyncio.Semaphore(concurrency)
    done = Counter()
    failures = []

    async def one(lec):
        async with sem:
            try:
                r = await rebuild_lecture_star(supabase, lec["user_id"], lec["id"], billing=billing)
                if r["skipped"]:
                    done[f"skipped_{r['skipped']}"] += 1
                else:
                    done["rows"] += 1
                    done["stars"] += r["star_count"]
                done["embedding_tokens"] += r["embedding_tokens"]
            except Exception as e:  # 1講義の失敗で全体を止めない
                failures.append({"lecture_id": lec["id"], "error": str(e)[:300]})
            done["processed"] += 1
            if done["processed"] % 25 == 0:
                print(f"  ... {done['processed']}/{len(todo)}")

    t0 = time.perf_counter()
    await asyncio.gather(*(one(lec) for lec in todo))
    return {"counts": dict(done), "failures": failures, "usd": billing.total_usd(),
            "seconds": round(time.perf_counter() - t0, 1)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run", action="store_true", help="実際に embedding を呼び、星を書き込む(無ければ dry-run)")
    ap.add_argument("--user-id", help="1ユーザーだけ対象にする")
    ap.add_argument("--rebuild-existing", action="store_true", help="既に星がある講義も作り直す")
    ap.add_argument("--concurrency", type=int, default=4)
    ap.add_argument("--out", help="結果の JSON を書く場所(任意)")
    a = ap.parse_args()

    supabase = get_supabase_client()
    t0 = time.perf_counter()
    targets, stats = select_targets(supabase, a.user_id)
    todo = [lec for lec in targets if a.rebuild_existing or not lec.get("_starred")]
    topics = load_topics(supabase, [lec["id"] for lec in todo])

    # 見積もり: build_lecture_star で作る形をそのまま数える(API は呼ばない)
    users = Counter()
    est = Counter()
    for lec in todo:
        star = build_lecture_star(lec, topics.get(lec["id"], []))
        if star is None:
            est["no_title"] += 1
            continue
        users[lec["user_id"]] += 1
        est["rows"] += 1
        est["stars"] += 1 + len(star["children"])
        est["embedding_chars"] += len(star["embedding_text"])
    rate = PRICE_MATRIX["tokens"][KNOWLEDGE_EMBEDDING_MODEL]["input"]
    summary = {
        "mode": "run" if a.run else "dry_run",
        "at": datetime.now().isoformat(timespec="seconds"),
        "user_filter": bool(a.user_id),
        "selection": dict(stats),
        "to_process": len(todo),
        "users_with_stars": len(users),
        "estimate": {**dict(est),
                     # 2026-11-28 の実測: 184 文字 → 191 トークン。1文字 ≈ 1トークン強として上限側に 1.2 倍を見る
                     "embedding_tokens_upper": int(est["embedding_chars"] * 1.2),
                     "usd_upper": round(est["embedding_chars"] * 1.2 * rate / 1e6, 6)},
        "read_seconds": round(time.perf_counter() - t0, 1),
    }

    if a.run:
        summary["result"] = asyncio.run(run_all(supabase, todo, a.concurrency))

    print(json.dumps(summary, ensure_ascii=False, indent=1))
    if a.out:
        with open(a.out, "w") as f:
            json.dump(summary, f, ensure_ascii=False, indent=1)
        print("saved", a.out)


if __name__ == "__main__":
    main()
