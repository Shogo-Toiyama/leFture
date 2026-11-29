"""
Learning Galaxy フェーズ B ステップ0: 開発者のチャットのデータ把握(DB を読むだけ。LLM も embedding も呼ばない)。

  - 開発者のスレッド・メッセージの数、期間、intent の分布、返答の状態
  - ユーザー発言の長さの分布(長文貼り付けなど極端なケース)
  - 添付ファイルのあるメッセージの数
  - 2026-11-22 の実験(40スレッド・489往復)と今の差
  - inputs/messages.json に、ラベル付けの元になるユーザー発言一覧を書く(git 管理外)

実行: .venv/bin/python contents_generation/test_codes/learning_galaxy/experiments/2026-11-29_chat_star_maker/survey.py
"""
import json
import os
import statistics
import sys
from collections import Counter
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[4]
sys.path.insert(0, str(REPO_ROOT / "lefture_backend"))
from dotenv import load_dotenv  # noqa: E402

load_dotenv(REPO_ROOT / "lefture_backend" / ".env")
from supabase import create_client  # noqa: E402

DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"  # allowlist の developer
c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])


def all_rows(fn):
    out, s = [], 0
    while True:
        b = fn().range(s, s + 999).execute().data or []
        out += b
        if len(b) < 1000:
            return out
        s += 1000


threads = all_rows(lambda: c.table("chat_threads").select("id, title, mode, context_lecture_id, created_at, last_message_at, deleted_at")
                   .eq("user_id", DEV).order("created_at"))
tids = [t["id"] for t in threads]
msgs = []
for i in range(0, len(tids), 50):
    chunk = tids[i:i + 50]
    msgs += all_rows(lambda: c.table("chat_messages").select("id, thread_id, role, content, status, router, created_at, deleted_at")
                     .in_("thread_id", chunk).order("created_at").order("id"))
atts = all_rows(lambda: c.table("chat_attachments").select("id, thread_id, message_id, status, mime_type").eq("user_id", DEV))

live_threads = [t for t in threads if not t["deleted_at"]]
live = [m for m in msgs if not m["deleted_at"]]
users = [m for m in live if m["role"] == "user"]
asst = [m for m in live if m["role"] == "assistant"]
att_by_msg = Counter(a["message_id"] for a in atts if a.get("message_id"))
lens = [len(m["content"] or "") for m in users]
router_of = {}
# ユーザー発言ごとの intent は、直後の assistant 行の router に入っている
by_thread = {}
for m in live:
    by_thread.setdefault(m["thread_id"], []).append(m)
intent_of_user = {}
for tid, rows in by_thread.items():
    for a, b in zip(rows, rows[1:]):
        if a["role"] == "user" and b["role"] == "assistant" and b.get("router"):
            intent_of_user[a["id"]] = b["router"].get("intent")


def pct(xs, p):
    xs = sorted(xs)
    return xs[min(len(xs) - 1, int(len(xs) * p))] if xs else None


report = {
    "at": datetime.now().isoformat(timespec="seconds"),
    "threads": {"total": len(threads), "live": len(live_threads), "trashed": len(threads) - len(live_threads),
                "with_lecture_context": sum(1 for t in live_threads if t["context_lecture_id"]),
                "modes": dict(Counter(t["mode"] for t in live_threads)),
                "first": min(t["created_at"] for t in threads)[:10] if threads else None,
                "last": max(t["created_at"] for t in threads)[:10] if threads else None},
    "messages": {"live": len(live), "user": len(users), "assistant": len(asst),
                 "assistant_status": dict(Counter(m["status"] for m in asst)),
                 "user_with_attachment": sum(1 for m in users if att_by_msg.get(m["id"]))},
    "user_message_chars": {"median": statistics.median(lens) if lens else None, "p90": pct(lens, 0.9), "p99": pct(lens, 0.99),
                           "max": max(lens) if lens else None,
                           "over_1000": sum(1 for x in lens if x > 1000), "over_3000": sum(1 for x in lens if x > 3000),
                           "under_15": sum(1 for x in lens if x < 15)},
    "intent_of_user_messages": dict(Counter(intent_of_user.get(m["id"], "(no router)") for m in users)),
    "turns_per_thread": {"median": statistics.median(sum(1 for m in r if m["role"] == "user") for r in by_thread.values()) if by_thread else None,
                         "max": max((sum(1 for m in r if m["role"] == "user") for r in by_thread.values()), default=None)},
}
print(json.dumps(report, ensure_ascii=False, indent=1))

# ラベル付けの元(git 管理外)。スレッド順・時間順に通し番号を振る
tmap = {t["id"]: t for t in threads}
out = []
for tid in tids:
    rows = by_thread.get(tid, [])
    n = 0
    for idx, m in enumerate(rows):
        if m["role"] != "user":
            continue
        n += 1
        nxt = rows[idx + 1] if idx + 1 < len(rows) and rows[idx + 1]["role"] == "assistant" else None
        out.append({"message_id": m["id"], "thread_id": tid, "thread_title": tmap[tid]["title"], "round": n,
                    "created_at": m["created_at"], "content": m["content"], "intent": intent_of_user.get(m["id"]),
                    "has_attachment": bool(att_by_msg.get(m["id"])),
                    "assistant_head": (nxt["content"] or "")[:300] if nxt else None})
(HERE / "inputs").mkdir(exist_ok=True)
(HERE / "inputs" / "messages.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
(HERE / "results").mkdir(exist_ok=True)
p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_survey.json"
p.write_text(json.dumps(report, ensure_ascii=False, indent=1))
print("saved", p.relative_to(REPO_ROOT), "and inputs/messages.json:", len(out), "user messages")
