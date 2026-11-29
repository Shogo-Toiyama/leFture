"""
ステップ3の DB 確認(本番)。開発者のアカウントにテスト用のスレッドを作り、本番の関数で確かめる。
  A「[テスト] 星の保存の確認」(残す): make_chat_stars(AI 1回)→ save_chat_stars。
     - 返答が streaming のうちは保存されない(0)/ complete にすると保存される
     - 同じものをもう一度保存しても増えない / chat_messages.galaxy_stars に {"count", "stars"} が入る
  B「[テスト] 星のトリガーの確認」(最後に完全削除): 2往復それぞれに星(A の星を使い回す。AI は呼ばない)。
     1. 編集(truncate_chat_thread_from で2往復目から消す)→ 2往復目の星が消える
     2. ゴミ箱(DELETE /chat/threads と同じ更新)→ 1往復目の星も消える
     3. 復元(restore_chat_thread)→ 1往復目の星だけ戻る(編集で消えた星は消えたまま)
     4. 完全削除(_hard_delete_chat_thread と同じ DELETE)→ B の星が全部消える
  各段階で galaxy_star_counts_for の値も見る。
  .venv/bin/python <this> --dry-run   # 書き込みも AI も無し。今の数だけ見る
  .venv/bin/python <this> --run
"""
import argparse
import asyncio
import json
import os
from datetime import datetime, timezone

import star_maker_lib as L  # .env と path
from supabase import create_client

from app.services import chat_stars as CS

HERE, REPO_ROOT = L.HERE, L.REPO_ROOT
DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"
results = []


def check(name, ok, detail=""):
    results.append({"check": name, "ok": bool(ok), "detail": detail})
    print(f"{'PASS' if ok else 'FAIL'}  {name}  {detail}")


def now():
    return datetime.now(timezone.utc).isoformat()


def counts(c):
    r = c.rpc("galaxy_star_counts_for", {"p_user_id": DEV}).execute().data
    r = r[0] if isinstance(r, list) else r
    return {"total": int(r["total_stars"]), "chat": int((r["by_source"] or {}).get("chat", 0))}


def live_stars(c, message_id):
    return c.table("galaxy_stars").select("id, star_count, deleted_at").eq("source", "chat") \
        .eq("source_ref->>message_id", message_id).is_("deleted_at", "null").execute().data


def new_thread(c, title):
    return c.table("chat_threads").insert({"user_id": DEV, "title": title, "mode": "learning"}).execute().data[0]["id"]


def add_round(c, tid, user_text, status="complete"):
    u = c.table("chat_messages").insert({"thread_id": tid, "user_id": DEV, "role": "user", "content": user_text}).execute().data[0]
    a = c.table("chat_messages").insert({"thread_id": tid, "user_id": DEV, "role": "assistant", "status": status,
                                         "content": "(星の保存のテスト用の返答です)"}).execute().data[0]
    return u, a


async def save(c, tid, u, a, draft):
    return await CS.save_chat_stars(c, user_id=DEV, thread_id=tid, user_message_id=u["id"], assistant_message_id=a["id"], draft=draft)


async def run(c):
    c0 = counts(c)
    tricky = {x["id"]: x for x in json.load(open(HERE / "tricky_cases.json"))["cases"]}
    msg_a = tricky["t09"]["message"]

    # ---------------- A: 保存
    ta = new_thread(c, "[テスト] 星の保存の確認")
    ua, aa = add_round(c, ta, msg_a, status="streaming")
    draft = await CS.make_chat_stars(c, DEV, msg_a, [], "ja", datetime.now().strftime("%Y-%m-%d"))
    print(f"   star maker: {len(draft.stars)} parents, {draft.seconds}s, ${draft.billing.total_usd():.5f}, error={draft.error}")
    check("A: star maker made stars", draft.stars, [s["title"] for s in draft.stars])
    s0 = await save(c, ta, ua, aa, draft)
    check("A: not saved while the answer is streaming", s0 is None and not live_stars(c, ua["id"]))
    c.table("chat_messages").update({"status": "complete"}).eq("id", aa["id"]).execute()
    s1 = await save(c, ta, ua, aa, draft)
    rows = live_stars(c, ua["id"])
    expect = sum(1 + len(s["children"]) for s in draft.stars)
    check("A: saved after complete", s1 and s1["count"] == expect == sum(r["star_count"] for r in rows) and len(rows) == len(draft.stars),
          {"summary_count": (s1 or {}).get("count"), "expected": expect, "rows": len(rows)})
    stored = c.table("chat_messages").select("galaxy_stars").eq("id", aa["id"]).single().execute().data["galaxy_stars"]
    check("A: chat_messages.galaxy_stars has the summary", stored == s1, stored)
    s2 = await save(c, ta, ua, aa, draft)
    check("A: saving twice does not add stars", s2 and s2["count"] == expect and len(live_stars(c, ua["id"])) == len(draft.stars))
    c1 = counts(c)
    check("A: counts grew by the stars", c1["total"] - c0["total"] == expect and c1["chat"] - c0["chat"] == expect, {"before": c0, "after": c1})

    # ---------------- B: トリガー
    tb = new_thread(c, "[テスト] 星のトリガーの確認")
    u1, a1 = add_round(c, tb, msg_a)
    u2, a2 = add_round(c, tb, msg_a + "\n(2往復目)")
    await save(c, tb, u1, a1, draft)
    await save(c, tb, u2, a2, draft)
    c2 = counts(c)
    check("B: both rounds saved", len(live_stars(c, u1["id"])) == len(live_stars(c, u2["id"])) == len(draft.stars)
          and c2["total"] - c1["total"] == 2 * expect, {"after": c2})

    c.rpc("truncate_chat_thread_from", {"p_thread_id": tb, "p_user_id": DEV, "p_message_id": u2["id"]}).execute()
    c3 = counts(c)
    check("B1: edit removes the edited round's stars", not live_stars(c, u2["id"]) and len(live_stars(c, u1["id"])) == len(draft.stars)
          and c2["total"] - c3["total"] == expect, {"after": c3})

    t = now()  # DELETE /chat/threads/{id} と同じ更新(main.py)
    c.table("chat_messages").update({"deleted_at": t}).eq("thread_id", tb).is_("deleted_at", "null").execute()
    c.table("chat_attachments").update({"deleted_at": t}).eq("thread_id", tb).is_("deleted_at", "null").execute()
    c.table("chat_threads").update({"deleted_at": t}).eq("id", tb).execute()
    c4 = counts(c)
    check("B2: trash hides the thread's stars", not live_stars(c, u1["id"]) and c3["total"] - c4["total"] == expect, {"after": c4})

    ok = c.rpc("restore_chat_thread", {"p_thread_id": tb, "p_user_id": DEV}).execute().data
    c5 = counts(c)
    check("B3: restore brings back only the stars trashed with the thread", ok and len(live_stars(c, u1["id"])) == len(draft.stars)
          and not live_stars(c, u2["id"]) and c5["total"] == c3["total"], {"restored": ok, "after": c5})

    c.table("chat_threads").delete().eq("id", tb).eq("user_id", DEV).execute()  # _hard_delete_chat_thread と同じ
    left = c.table("galaxy_stars").select("id").eq("source", "chat").eq("source_id", tb).execute().data
    c6 = counts(c)
    check("B4: hard delete removes all the thread's stars", not left and c6["total"] == c1["total"], {"left_rows": len(left), "after": c6})

    finish({"thread_a": ta, "thread_a_user_message": ua["id"], "thread_b_deleted": tb, "stars_a": s1,
            "star_maker": {"seconds": draft.seconds, "cost_usd": draft.billing.total_usd(), "attempts": draft.attempts}})


def finish(extra):
    ok = all(r["ok"] for r in results)
    print("\nALL PASS" if ok else "\nSOME FAILED")
    p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_step3_db_check.json"
    p.write_text(json.dumps({**extra, "checks": results}, ensure_ascii=False, indent=1, default=str))
    print("saved", p.relative_to(REPO_ROOT))


def main():
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--dry-run", action="store_true")
    g.add_argument("--run", action="store_true")
    a = ap.parse_args()
    c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    if a.dry_run:
        print("counts now:", counts(c))
        print("test threads already there:", c.table("chat_threads").select("id, title").eq("user_id", DEV).like("title", "[テスト]%").execute().data)
        print("DRY RUN OK (no writes, no API calls)")
        return
    asyncio.run(run(c))


if __name__ == "__main__":
    main()
