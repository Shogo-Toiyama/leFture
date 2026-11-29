"""
Learning Galaxy フェーズA: 本番に入れた講義の星の関数(app/services/galaxy_stars.py)を、本番と同じ形で確かめる。
FINALIZE_JOB が呼ぶのと同じ rebuild_lecture_star を、開発者の1講義に対して呼ぶ。

  1. build_lecture_star の境目(名前なし・ACADEMIC 以外・並び順・トピック無し)  … 純粋関数。DB も API も使わない
  2. 開発者の講義から作る星の形                                              … DB を読むだけ
  3. rebuild_lecture_star(embedding 1回 + replace_lecture_star)を2回呼ぶ      … --run のときだけ
     - 1行のまま / star_count = 1 + 子の数 / embedding 768次元 / 2回目でも earned_at が変わらない
     - galaxy_star_counts_for の合計が変わらない(同じ講義の作り直しなので)

使い方(リポジトリのルートで):
  .venv/bin/python contents_generation/test_codes/learning_galaxy/experiments/2026-11-28_lecture_star_pipeline/check.py --dry-run
  .venv/bin/python contents_generation/test_codes/learning_galaxy/experiments/2026-11-28_lecture_star_pipeline/check.py --run
"""

import argparse
import asyncio
import json
import os
import sys
import time
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[4]
sys.path.insert(0, str(REPO_ROOT / "lefture_backend"))

from dotenv import load_dotenv  # noqa: E402

load_dotenv(REPO_ROOT / "lefture_backend" / ".env")

from supabase import create_client  # noqa: E402

from app.services.galaxy_stars import _load_lecture_sync, build_lecture_star, rebuild_lecture_star  # noqa: E402
from app.services.helpers.llm_unified import BillingEngine  # noqa: E402

DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"
LECTURE_ID = "3c5ca517-a8e1-4d1b-b506-a1452829567c"  # 開発者の講義(2026-11-24 / 11-28 の db_check と同じ)
RESULTS = HERE / "results"
results: list[dict] = []


def check(name: str, ok: bool, detail=""):
    results.append({"check": name, "ok": bool(ok), "detail": detail})
    print(f"{'PASS' if ok else 'FAIL'}  {name}  {detail}")


def pure_checks():
    base = {"title": "", "title_generated": "", "summary": "s", "lecture_datetime": None, "created_at": "2026-11-28T00:00:00+00:00"}
    check("no title -> None", build_lecture_star(base, []) is None)
    check("title_generated used when title empty",
          (build_lecture_star({**base, "title_generated": " Gen "}, []) or {}).get("title") == "Gen")
    check("manual title wins", build_lecture_star({**base, "title": "Manual", "title_generated": "Gen"}, [])["title"] == "Manual")
    topics = [{"index": 3, "topic_title": "c", "summary": "", "topic_type": "ACADEMIC"},
              {"index": 1, "topic_title": "a", "summary": "x", "topic_type": "ACADEMIC"},
              {"index": 2, "topic_title": "b", "summary": "y", "topic_type": "LOGISTICS"},
              {"index": 4, "topic_title": "d", "summary": None, "topic_type": None}]
    s = build_lecture_star({**base, "title": "T"}, topics)
    check("non-ACADEMIC dropped, sorted by index", [c["idx"] for c in s["children"]] == [1, 3, 4], [c["idx"] for c in s["children"]])
    check("no topics -> parent only", build_lecture_star({**base, "title": "T"}, [])["children"] == [])
    check("occurred_at falls back to created_at", s["occurred_at"] == base["created_at"])


def counts(client):
    r = client.rpc("galaxy_star_counts_for", {"p_user_id": DEV}).execute().data
    return r[0] if isinstance(r, list) and r else r


def rows(client):
    return (client.table("galaxy_stars")
            .select("id, star_count, children, earned_at, embedding, embedding_model")
            .eq("user_id", DEV).eq("source", "lecture").eq("source_id", LECTURE_ID).is_("deleted_at", "null").execute().data)


def dry_run(client):
    pure_checks()
    lecture, topics, earned_at = _load_lecture_sync(client, LECTURE_ID)
    star = build_lecture_star(lecture, topics)
    check("developer lecture builds a star", star is not None)
    if star:
        print(f"   title={star['title']!r}  children={len(star['children'])}  -> stars {1 + len(star['children'])}")
        print(f"   embedding_text chars={len(star['embedding_text'])}  existing earned_at={earned_at}")
    print("   counts now:", counts(client))
    finish("dry_run")


def run(client):
    pure_checks()
    c0 = counts(client)
    before = rows(client)
    earned0 = before[0]["earned_at"] if before else None
    print("   before:", {"rows": len(before), "earned_at": earned0, "counts": c0})

    timings = []
    for i in (1, 2):
        billing = BillingEngine(task_type="GALAXY_STARS")
        t0 = time.perf_counter()
        r = asyncio.run(rebuild_lecture_star(client, DEV, LECTURE_ID, billing=billing))
        timings.append({"call": i, "wall_seconds": round(time.perf_counter() - t0, 2), "result": r, "usd": billing.total_usd()})
        print(f"   call {i}: {timings[-1]}")
        after = rows(client)
        a0 = after[0] if after else {}
        emb = a0.get("embedding")
        dims = len(json.loads(emb) if isinstance(emb, str) else (emb or []))
        check(f"call {i}: one row", len(after) == 1, f"rows={len(after)}")
        check(f"call {i}: star_count = 1 + children = returned", a0.get("star_count") == 1 + len(a0.get("children") or []) == r["star_count"],
              f"star_count={a0.get('star_count')} returned={r['star_count']}")
        check(f"call {i}: embedding 768 dims", dims == 768 and a0.get("embedding_model"), f"dims={dims} model={a0.get('embedding_model')}")
        if earned0:
            check(f"call {i}: earned_at kept", a0.get("earned_at") == earned0, f"{earned0} -> {a0.get('earned_at')}")
        elif i == 1:
            earned0 = a0.get("earned_at")

    c1 = counts(client)
    check("total count unchanged by rebuild (same lecture, same topics)",
          int(c1["total_stars"]) == int(c0["total_stars"]) or not before, {"before": c0, "after": c1})
    finish("run", timings)


def finish(mode, timings=None):
    ok = all(r["ok"] for r in results)
    print("\nALL PASS" if ok else "\nSOME FAILED")
    RESULTS.mkdir(exist_ok=True)
    p = RESULTS / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_{mode}.json"
    p.write_text(json.dumps({"mode": mode, "lecture_id": LECTURE_ID, "timings": timings, "checks": results},
                            ensure_ascii=False, indent=1, default=str))
    print("saved", p.relative_to(REPO_ROOT))


def main():
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--dry-run", action="store_true")
    g.add_argument("--run", action="store_true")
    a = ap.parse_args()
    client = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    dry_run(client) if a.dry_run else run(client)


if __name__ == "__main__":
    main()
