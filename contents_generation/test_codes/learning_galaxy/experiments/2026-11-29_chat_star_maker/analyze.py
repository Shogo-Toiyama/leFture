"""
ステップ0の集計(LLM は呼ばない)。
  1. ラベル(Y/B/N)と、ルーターの今の intent の関係
  2. True の割合の目安(= 星を作る役が呼ばれる割合)
  3. 星を作る役に渡す入力の大きさ(本人のメッセージ + 直近 N 往復、AI の返答は 400 字まで)
  4. 全ユーザーの intent の分布(件数だけ。本文は読まない・保存しない)
"""
import json
import os
import statistics
import sys
from collections import Counter, defaultdict
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[4]
sys.path.insert(0, str(REPO_ROOT / "lefture_backend"))
from dotenv import load_dotenv  # noqa: E402

load_dotenv(REPO_ROOT / "lefture_backend" / ".env")
from supabase import create_client  # noqa: E402

msgs = json.load(open(HERE / "inputs" / "messages.json"))
labels = {l["message_id"]: l["label"] for l in json.load(open(HERE / "labels.json"))}
N = len(msgs)

cross = defaultdict(Counter)
for m in msgs:
    cross[m["intent"] or "(none)"][labels[m["message_id"]]] += 1

# 入力の大きさ: 直近 K 往復(同じスレッドの前の往復)の本人の発言(全文) + AI の返答(先頭 400 字、データには300字までしか持たないので 300 で近似)
by_thread = defaultdict(list)
for m in msgs:
    by_thread[m["thread_id"]].append(m)
SNIP = 300  # messages.json の assistant_head は 300 字。観察役は 400 字なので少し小さめの見積もり
ctx = {}
for K in (0, 2, 4):
    sizes = []
    for tid, rows in by_thread.items():
        for i, m in enumerate(rows):
            prev = rows[max(0, i - K):i]
            chars = len(m["content"] or "") + sum(len(p["content"] or "") + len(p["assistant_head"] or "") for p in prev)
            sizes.append(chars)
    sizes.sort()
    ctx[f"prev_rounds_{K}"] = {"mean_chars": round(statistics.mean(sizes)), "median": sizes[len(sizes) // 2],
                               "p90": sizes[int(len(sizes) * .9)], "max": sizes[-1], "total_chars": sum(sizes)}

lab_counts = Counter(labels.values())
out = {
    "at": datetime.now().isoformat(timespec="seconds"),
    "labels": dict(lab_counts),
    "share": {"Y": round(lab_counts["Y"] / N, 4), "Y+B": round((lab_counts["Y"] + lab_counts["B"]) / N, 4)},
    "intent_x_label": {k: dict(v) for k, v in cross.items()},
    "star_maker_input_chars": ctx,
    "note": "chars を 1 トークン前後として概算(日本語は 1文字 ≈ 1トークン弱〜1以上)。実測は実験のステップ 2 で行う",
}

# 全ユーザーの intent 分布(件数だけ)
c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
cnt, users, s = Counter(), set(), 0
while True:
    b = (c.table("chat_messages").select("router, user_id:thread_id").eq("role", "assistant").is_("deleted_at", "null")
         .eq("status", "complete").range(s, s + 999).execute().data or [])
    for r in b:
        if r.get("router"):
            cnt[r["router"].get("intent")] += 1
    if len(b) < 1000:
        break
    s += 1000
out["all_users_assistant_intent_counts"] = dict(cnt)
total = sum(cnt.values())
out["all_users_intent_share"] = {k: round(v / total, 3) for k, v in cnt.items()} if total else {}
print(json.dumps(out, ensure_ascii=False, indent=1))
p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_analysis.json"
p.write_text(json.dumps(out, ensure_ascii=False, indent=1))
print("saved", p.relative_to(REPO_ROOT))
