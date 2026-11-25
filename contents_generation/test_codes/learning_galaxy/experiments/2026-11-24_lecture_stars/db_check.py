"""
migration(20261124000000_add_galaxy_stars.sql)を本番に push した後の確認。
開発者の1講義(ルーティングの講義、7星)を、本番の galaxy_stars に実際に保存して、次を確かめる。

  1. galaxy_stars が読める / 星の数の関数が呼べる(最初は 0)
  2. replace_lecture_stars で保存でき、embedding(768次元)も入る
  3. 同じ講義をもう一度かけても、星の数は変わらない(重ならない)
  4. 途中で失敗したら、元の星が残る(1つのトランザクション)
  5. 星の数(galaxy_star_counts_for)が保存した数と一致する
  6. ゴミ箱の講義の星は、星の数に入らない
  7. 後片付け: ゴミ箱の講義に付けたテストの星を消す。開発者の1講義の星(本物)は残す

embedding は1講義分(7星、約 $0.0003)だけ呼ぶ。LLM は呼ばない。
"""
import asyncio
import json
import os
import sys
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import run as R  # noqa: E402  (同じフォルダの run.py)

DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"
VARIANT = "summary"
results: list[dict] = []


def check(name: str, ok: bool, detail=""):
    results.append({"check": name, "ok": bool(ok), "detail": detail})
    print(("PASS" if ok else "FAIL"), name, detail if detail != "" else "")


def counts(client):
    r = client.rpc("galaxy_star_counts_for", {"p_user_id": DEV}).execute().data
    return r[0] if isinstance(r, list) and r else r


def rows_for(client, lecture_id):
    return (client.table("galaxy_stars").select("id, title, description, kind, source, source_id, source_ref, occurred_at, star_count, embedding, embedding_model, created_at")
            .eq("user_id", DEV).eq("source", "lecture").eq("source_id", lecture_id).order("created_at").execute().data)


def main():
    client = R.create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    r2 = R.R2StorageService()

    # 1. テーブルと関数
    try:
        before = client.table("galaxy_stars").select("id", count="exact").limit(1).execute().count
        check("galaxy_stars is readable", True, f"rows(all users)={before}")
    except Exception as e:
        check("galaxy_stars is readable", False, str(e)[:150])
        return finish()
    c0 = counts(client)
    check("galaxy_star_counts_for callable", c0 is not None, c0)

    # 星を作る(実験と同じ関数)。embedding は1講義分だけ
    user = next(u for u in R.load_users() if u["label"] == "developer")
    data = R.load_user(client, r2, user)
    analysis = R.analyse(data)
    lec = next(r for r in sorted(analysis["rows"], key=lambda r: -r["n_stars"]) if r["n_stars"] >= 4)
    lecture_id, stars = lec["lecture_id"], lec["stars"]
    lecture = next(x for x in data["lectures"] if x["id"] == lecture_id)
    occurred = lecture.get("lecture_datetime") or lecture["created_at"]
    vecs, tokens, seconds = asyncio.run(R.embed_texts([s["embedding_texts"][VARIANT] for s in stars], R.BillingEngine()))
    print(f"lecture {lecture_id}: {len(stars)} stars, embedding {tokens} tokens {seconds:.2f}s")

    def payload(subset=None, with_embedding=True):
        out = []
        for s, v in zip(stars, vecs):
            if subset is not None and s["topic_idx"] not in subset:
                continue
            out.append({"topic_idx": s["topic_idx"], "title": s["title"], "description": s["description"], "tags": [],
                        "embedding": v if with_embedding else None, "embedding_model": R.KNOWLEDGE_EMBEDDING_MODEL})
        return out

    # 2. 保存
    n = client.rpc("replace_lecture_stars", {"p_user_id": DEV, "p_lecture_id": lecture_id, "p_occurred_at": occurred, "p_stars": payload()}).execute().data
    rows = rows_for(client, lecture_id)
    check("replace_lecture_stars saved the stars", n == len(stars) == len(rows), f"returned {n}, rows {len(rows)}")
    emb_ok = all(r["embedding"] and len(json.loads(r["embedding"]) if isinstance(r["embedding"], str) else r["embedding"]) == 768 for r in rows)
    check("embedding stored (768 dims) for every star", emb_ok)
    check("fields are right", all(r["kind"] == "learning" and r["source"] == "lecture" and r["star_count"] == 1 and r["description"] for r in rows)
          and sorted(int(r["source_ref"]["topic_idx"]) for r in rows) == sorted(s["topic_idx"] for s in stars),
          f"model={rows[0]['embedding_model']}")
    ids1 = {r["id"] for r in rows}

    # 3. もう一度かける(作り直し)
    client.rpc("replace_lecture_stars", {"p_user_id": DEV, "p_lecture_id": lecture_id, "p_occurred_at": occurred, "p_stars": payload()}).execute()
    rows2 = rows_for(client, lecture_id)
    check("rebuild keeps the count (no duplicates)", len(rows2) == len(stars), f"{len(rows2)} rows; ids replaced={not (ids1 & {r['id'] for r in rows2})}")

    # 3b. トピックが減った再分析
    client.rpc("replace_lecture_stars", {"p_user_id": DEV, "p_lecture_id": lecture_id, "p_occurred_at": occurred,
                                         "p_stars": payload(subset={s["topic_idx"] for s in stars[:3]})}).execute()
    check("rebuild with fewer topics leaves exactly those", len(rows_for(client, lecture_id)) == 3)
    client.rpc("replace_lecture_stars", {"p_user_id": DEV, "p_lecture_id": lecture_id, "p_occurred_at": occurred, "p_stars": payload()}).execute()
    check("rebuild with more topics again", len(rows_for(client, lecture_id)) == len(stars))

    # 4. 途中で失敗(同じトピック番号が2つ) → 元の星が残る
    bad = payload() + payload(subset={stars[0]["topic_idx"]})
    failed = False
    try:
        client.rpc("replace_lecture_stars", {"p_user_id": DEV, "p_lecture_id": lecture_id, "p_occurred_at": occurred, "p_stars": bad}).execute()
    except Exception as e:
        failed = True
        print("   expected error:", str(e)[:140])
    after = rows_for(client, lecture_id)
    check("failed rebuild is rolled back (old stars remain)", failed and len(after) == len(stars), f"failed={failed}, rows={len(after)}")

    # 5. 星の数
    c1 = counts(client)
    check("galaxy_star_counts_for matches", int(c1["total_stars"]) - int(c0["total_stars"]) == len(stars), c1)

    # 6. ゴミ箱の講義の星は数えない
    trashed = client.table("lectures").select("id").eq("user_id", DEV).not_.is_("deleted_at", "null").limit(1).execute().data
    if trashed:
        tid = trashed[0]["id"]
        client.rpc("replace_lecture_stars", {"p_user_id": DEV, "p_lecture_id": tid, "p_occurred_at": datetime.now().astimezone().isoformat(),
                                             "p_stars": [{"topic_idx": 1, "title": "__galaxy_test__", "description": "test"}]}).execute()
        has_row = len(rows_for(client, tid)) == 1
        c2 = counts(client)
        check("trashed lecture's star is not counted", has_row and int(c2["total_stars"]) == int(c1["total_stars"]), c2)
        # 7. 後片付け
        client.rpc("replace_lecture_stars", {"p_user_id": DEV, "p_lecture_id": tid, "p_occurred_at": datetime.now().astimezone().isoformat(), "p_stars": []}).execute()
        check("cleanup: test star on the trashed lecture removed", len(rows_for(client, tid)) == 0)
    else:
        check("trashed lecture's star is not counted", False, "no trashed lecture to test with")

    finish(lecture_id, len(stars), tokens)


def finish(lecture_id=None, n=None, tokens=None):
    ok = all(r["ok"] for r in results)
    print("\nALL PASS" if ok else "\nSOME FAILED")
    R.RESULTS.mkdir(exist_ok=True)
    p = R.RESULTS / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_db_check.json"
    p.write_text(json.dumps({"lecture_id": lecture_id, "stars": n, "embedding_tokens": tokens, "checks": results}, ensure_ascii=False, indent=1, default=str))
    print("saved", p.relative_to(R.REPO_ROOT))


if __name__ == "__main__":
    main()
