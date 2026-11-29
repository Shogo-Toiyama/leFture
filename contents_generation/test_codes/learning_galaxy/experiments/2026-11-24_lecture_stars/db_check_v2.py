"""
migration(20261128000000_galaxy_stars_parent_children.sql)を本番に push した後の確認。
galaxy_stars を「1行 = 親の星、子の星は children(jsonb)」に変えたあと、次を確かめる。

  1. 新しい列(children / earned_at / star_count)が読める。古い形のテスト用の行が消えている
  2. replace_lecture_star で講義1つ = 親1行が保存でき、star_count = 1 + 子の数 になる。embedding(768次元)も入る
  3. もう一度かけても1行のまま(作り直し)。子の数が減る・増えると star_count も変わる
  4. 途中で失敗したら、元の行が残る(1つのトランザクション)
  5. 星の数(galaxy_star_counts_for)が 1 + 子の数 だけ増える
  6. ゴミ箱の講義の星は、星の数に入らない
  7. チャットの星(テスト用の行を直接入れる)も、1 + 子の数 で数えられる。確認後に消す
  後片付け: 開発者の1講義(ルーティングの講義)の星だけは本物として残す。

まだ確かめないもの(本物のチャットのデータを動かすため。必要なら別に相談する):
  - メッセージの論理削除・復元に星が合わせて消える・戻るトリガー
  - スレッド・講義の完全削除で星が消えるトリガー
  - get_my_galaxy_star_counts を本人の JWT で呼ぶこと、RLS

使い方:
  .venv/bin/python <this>/db_check_v2.py --dry-run   # 読むだけ。親と子の形を作って表示する。embedding も書き込みもしない
  .venv/bin/python <this>/db_check_v2.py --run       # embedding 1回(親1つ分) + 本番 DB への書き込みと確認
"""
import argparse
import asyncio
import json
import os
import sys
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import run as R  # noqa: E402  (同じフォルダの run.py。.env の読み込みとバックエンドの import もここで行う)

DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"
LECTURE_ID = "3c5ca517-a8e1-4d1b-b506-a1452829567c"  # 開発者のルーティングの講義(2026-11-24 の db_check と同じ)
results: list[dict] = []


# ---------------------------------------------------------------- 親と子を作る関数(純粋関数。本番に移す想定)

def lecture_star_title(lecture: dict) -> str:
    """星の名前。手動で付けた title を優先し、無ければ AI が付けた title_generated(task_runners.py と同じ順)。"""
    return (lecture.get("title") or "").strip() or (lecture.get("title_generated") or "").strip()


def build_lecture_star(lecture: dict, topics: list[dict]) -> dict | None:
    """講義1つ = 親の星1つ。子は ACADEMIC のトピック(番号順)。名前が無い講義は星にしない(None)。"""
    title = lecture_star_title(lecture)
    if not title:
        return None
    children = []
    for t in sorted((t for t in topics if (t.get("topic_type") or "ACADEMIC") in R.STAR_TOPIC_TYPES), key=lambda t: t["index"]):
        children.append({
            "idx": t["index"],
            "kind": "topic",
            "title": (t.get("topic_title") or "").strip(),
            "description": (t.get("summary") or "").strip(),
            "source_ref": {"topic_idx": t["index"]},
            "attributes": {},
            "visual_attributes": {},
        })
    description = (lecture.get("summary") or "").strip()
    return {
        "title": title,
        "description": description,
        "occurred_at": lecture.get("lecture_datetime") or lecture["created_at"],
        "children": children,
        # 親の embedding の元の文(2026-11-24 に決めた「タイトル + 要約」の形)
        "embedding_text": f"title: {title} | text: {description or 'none'}",
    }


# ---------------------------------------------------------------- 確認

def check(name: str, ok: bool, detail=""):
    results.append({"check": name, "ok": bool(ok), "detail": detail})
    print(("PASS" if ok else "FAIL"), name, detail if detail != "" else "")


def counts(client):
    r = client.rpc("galaxy_star_counts_for", {"p_user_id": DEV}).execute().data
    return r[0] if isinstance(r, list) and r else r


def lecture_rows(client, lecture_id):
    return (client.table("galaxy_stars")
            .select("id, title, description, kind, source, source_id, children, star_count, earned_at, occurred_at, embedding, embedding_model")
            .eq("user_id", DEV).eq("source", "lecture").eq("source_id", lecture_id).is_("deleted_at", "null").execute().data)


def load_lecture(client, lecture_id):
    lecture = (client.table("lectures").select("id, title, title_generated, summary, lecture_datetime, created_at, deleted_at")
               .eq("id", lecture_id).single().execute().data)
    topics = (client.table("lecture_topics").select("index, topic_title, summary, topic_type")
              .eq("lecture_id", lecture_id).is_("deleted_at", "null").execute().data)
    return lecture, topics


def rpc_payload(star: dict, vector=None) -> dict:
    p = {k: v for k, v in star.items() if k != "embedding_text"}
    p["embedding"] = vector
    p["embedding_model"] = R.KNOWLEDGE_EMBEDDING_MODEL if vector else None
    return p


def dry_run(client):
    lecture, topics = load_lecture(client, LECTURE_ID)
    star = build_lecture_star(lecture, topics)
    print(json.dumps({**star, "children": [{k: (v[:40] + "…" if isinstance(v, str) and len(v) > 40 else v) for k, v in c.items()}
                                           for c in star["children"]]}, ensure_ascii=False, indent=1))
    print(f"\n親1 + 子{len(star['children'])} = 星 {1 + len(star['children'])} 個")
    try:
        client.table("galaxy_stars").select("id, children, earned_at, star_count").limit(1).execute()
        print("新しい列: ある(migration は push 済み)")
    except Exception as e:
        print("新しい列: まだ無い(migration を push する前):", str(e)[:120])


def run(client):
    # 1. 列と、古いテスト用の行
    try:
        old = client.table("galaxy_stars").select("id, children, earned_at, star_count").eq("user_id", DEV).execute().data
        check("new columns exist", True)
        check("old-shape test rows removed", len(old) == 0, f"rows for developer={len(old)}")
    except Exception as e:
        check("new columns exist", False, str(e)[:150])
        return finish()
    c0 = counts(client)

    lecture, topics = load_lecture(client, LECTURE_ID)
    star = build_lecture_star(lecture, topics)
    n_children = len(star["children"])
    vecs, tokens, seconds = asyncio.run(R.embed_texts([star["embedding_text"]], R.BillingEngine()))
    vec = vecs[0]
    # ベクトルは捨てない(git 管理外の vectors/ に保存する)
    vdir = HERE / "vectors"
    vdir.mkdir(exist_ok=True)
    vpath = vdir / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_lecture_parent_vectors.json"
    vpath.write_text(json.dumps({"model": R.KNOWLEDGE_EMBEDDING_MODEL, "items": [{"lecture_id": LECTURE_ID, "title": star["title"],
                                                                                "text": star["embedding_text"], "vector": vec}]},
                                ensure_ascii=False))
    print(f"embedding: {tokens} tokens, {seconds:.2f}s, saved {vpath.relative_to(R.REPO_ROOT)}")

    def replace(p):
        return client.rpc("replace_lecture_star", {"p_user_id": DEV, "p_lecture_id": LECTURE_ID, "p_star": p}).execute().data

    # 2. 保存
    n = replace(rpc_payload(star, vec))
    rows = lecture_rows(client, LECTURE_ID)
    r0 = rows[0] if rows else {}
    check("one parent row per lecture", len(rows) == 1, f"rows={len(rows)}")
    check("returns and stores star_count = 1 + children", n == r0.get("star_count") == 1 + n_children == 1 + len(r0.get("children") or []),
          f"returned {n}, star_count {r0.get('star_count')}, children {len(r0.get('children') or [])}")
    emb = r0.get("embedding")
    emb_len = len(json.loads(emb) if isinstance(emb, str) else (emb or []))
    check("fields are right", r0.get("kind") == "learning" and r0.get("earned_at") and r0.get("title") == star["title"]
          and [c["idx"] for c in r0["children"]] == [c["idx"] for c in star["children"]] and emb_len == 768,
          f"embedding dims={emb_len}, model={r0.get('embedding_model')}")
    id1 = r0.get("id")

    # 3. 作り直し・子の数の増減
    replace(rpc_payload(star, vec))
    rows = lecture_rows(client, LECTURE_ID)
    check("rebuild keeps one row (new id)", len(rows) == 1 and rows[0]["id"] != id1)
    fewer = {**star, "children": star["children"][:2]}
    replace(rpc_payload(fewer, vec))
    rows = lecture_rows(client, LECTURE_ID)
    check("fewer children -> star_count 3", len(rows) == 1 and rows[0]["star_count"] == 3, rows[0]["star_count"] if rows else None)
    replace(rpc_payload(star, vec))
    rows = lecture_rows(client, LECTURE_ID)
    check("more children again", len(rows) == 1 and rows[0]["star_count"] == 1 + n_children)

    # 4. 途中で失敗(名前が無い) → 元の行が残る
    failed = False
    try:
        replace({**rpc_payload(star, vec), "title": None})
    except Exception as e:
        failed = True
        print("   expected error:", str(e)[:140])
    rows = lecture_rows(client, LECTURE_ID)
    check("failed rebuild is rolled back", failed and len(rows) == 1 and rows[0]["star_count"] == 1 + n_children,
          f"failed={failed}, rows={len(rows)}")

    # 5. 星の数
    c1 = counts(client)
    check("counts grow by 1 + children", int(c1["total_stars"]) - int(c0["total_stars"]) == 1 + n_children
          and int(c1["star_rows"]) - int(c0["star_rows"]) == 1, c1)

    # 6. ゴミ箱の講義の星は数えない
    trashed = client.table("lectures").select("id").eq("user_id", DEV).not_.is_("deleted_at", "null").limit(1).execute().data
    if trashed:
        tid = trashed[0]["id"]
        client.rpc("replace_lecture_star", {"p_user_id": DEV, "p_lecture_id": tid, "p_star": {
            "title": "__galaxy_test__", "occurred_at": datetime.now().astimezone().isoformat(),
            "children": [{"idx": 1, "kind": "topic", "title": "t"}]}}).execute()
        has_row = len(lecture_rows(client, tid)) == 1
        c2 = counts(client)
        check("trashed lecture's star is not counted", has_row and int(c2["total_stars"]) == int(c1["total_stars"]), c2)
        client.rpc("replace_lecture_star", {"p_user_id": DEV, "p_lecture_id": tid, "p_star": None}).execute()
        check("cleanup: trashed-lecture test star removed", len(lecture_rows(client, tid)) == 0)
    else:
        check("trashed lecture's star is not counted", False, "no trashed lecture to test with")

    # 7. チャットの星(テスト用の行を直接入れて、数え方だけ確かめる。メッセージは動かさない)
    thread = (client.table("chat_threads").select("id").eq("user_id", DEV).is_("deleted_at", "null")
              .order("last_message_at", desc=True).limit(1).execute().data)
    msg = (client.table("chat_messages").select("id, created_at").eq("thread_id", thread[0]["id"]).eq("role", "user")
           .is_("deleted_at", "null").order("created_at", desc=True).limit(1).execute().data) if thread else []
    if msg:
        ins = client.table("galaxy_stars").insert({
            "user_id": DEV, "title": "__galaxy_test_chat__", "kind": "idea", "source": "chat", "source_id": thread[0]["id"],
            "source_ref": {"message_id": msg[0]["id"], "topic_idx": 1}, "occurred_at": msg[0]["created_at"],
            "children": [{"idx": 1, "kind": "experience", "title": "a"}, {"idx": 2, "kind": "value", "title": "b"}],
        }).execute().data
        c3 = counts(client)
        check("chat star counted as 1 + children", ins and ins[0]["star_count"] == 3
              and int(c3["total_stars"]) - int(c1["total_stars"]) == 3 and int((c3["by_source"] or {}).get("chat", 0)) >= 3, c3)
        dup_blocked = False
        try:
            client.table("galaxy_stars").insert({
                "user_id": DEV, "title": "__galaxy_test_chat_dup__", "kind": "idea", "source": "chat", "source_id": thread[0]["id"],
                "source_ref": {"message_id": msg[0]["id"], "topic_idx": 1}, "occurred_at": msg[0]["created_at"]}).execute()
        except Exception:
            dup_blocked = True
        check("same message + topic_idx cannot be stored twice", dup_blocked)
        client.table("galaxy_stars").delete().eq("user_id", DEV).eq("source", "chat").like("title", "__galaxy_test_chat%").execute()
        c4 = counts(client)
        check("cleanup: chat test star removed", int(c4["total_stars"]) == int(c1["total_stars"]), c4)
    else:
        check("chat star counted as 1 + children", False, "no live developer message to reference")

    finish(n_children, tokens)


def finish(n_children=None, tokens=None):
    ok = all(r["ok"] for r in results)
    print("\nALL PASS" if ok else "\nSOME FAILED")
    R.RESULTS.mkdir(exist_ok=True)
    p = R.RESULTS / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_db_check_v2.json"
    p.write_text(json.dumps({"lecture_id": LECTURE_ID, "children": n_children, "embedding_tokens": tokens, "checks": results},
                            ensure_ascii=False, indent=1, default=str))
    print("saved", p.relative_to(R.REPO_ROOT))


def main():
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--dry-run", action="store_true")
    g.add_argument("--run", action="store_true")
    a = ap.parse_args()
    client = R.create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    dry_run(client) if a.dry_run else run(client)


if __name__ == "__main__":
    main()
