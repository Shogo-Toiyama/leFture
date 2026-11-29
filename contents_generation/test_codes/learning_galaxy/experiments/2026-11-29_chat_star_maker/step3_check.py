"""
ステップ3の確認: 本番の app/services/chat_stars.make_chat_stars を、実データ1件(#225)と合成1件(t10)で呼ぶ。
DB への書き込みはしない(ブロックした分野を読むだけ)。プロンプトは本番の chat_star_maker_prompt.txt
(v5 から保存しない sensitive の出力項目を外したもの)。
  .venv/bin/python <this> --dry-run
  .venv/bin/python <this>
"""
import argparse
import asyncio
import json
from datetime import datetime

import star_maker_lib as L  # .env と lefture_backend の path
from supabase import create_client
import os

from app.services import chat_stars as CS
from app.services.helpers.helpers import _load_prompt

HERE, REPO_ROOT = L.HERE, L.REPO_ROOT
DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"


def history_rows_for(msgs, idx, k=2):
    """messages.json から、本番の history_rows と同じ形(古い順の user / assistant 行)を作る。AI の返答は先頭300字しか無い。"""
    rows, j = [], idx - 1
    picked = []
    while j >= 0 and msgs[j]["thread_id"] == msgs[idx]["thread_id"] and len(picked) < k:
        picked.append(msgs[j]); j -= 1
    for m in reversed(picked):
        rows += [{"role": "user", "content": m["content"]}, {"role": "assistant", "content": m["assistant_head"] or ""}]
    return rows


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    msgs = json.load(open(HERE / "inputs" / "messages.json"))
    t10 = next(c for c in json.load(open(HERE / "tricky_cases.json"))["cases"] if c["id"] == "t10")
    cases = [("#225", msgs[225]["content"], history_rows_for(msgs, 225), msgs[225]["created_at"][:10]),
             ("t10", t10["message"], [], "2026-11-29")]
    system = _load_prompt("chat_star_maker_prompt.txt")
    has_sensitive_field = '"sensitive"' in system
    print(f"model={CS.STAR_MAKER_MODEL} reasoning={CS.STAR_MAKER_REASONING} system chars={len(system)} sensitive field in output spec: {has_sensitive_field}")
    for name, msg, hist, _ in cases:
        print(f"  {name}: message {len(msg)} chars, earlier rounds:\n    " + CS.earlier_rounds_text(hist)[:160].replace("\n", " / "))
    if a.dry_run:
        print("DRY RUN OK (no API calls)")
        return
    c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    rows = []
    for name, msg, hist, day in cases:
        d = await CS.make_chat_stars(c, DEV, msg, hist, "ja", day)
        rows.append({"case": name, "attempts": d.attempts, "seconds": d.seconds, "cost_usd": d.billing.total_usd(), "error": d.error,
                     "stars": [{k: v for k, v in s.items() if k != "embedding"} | {"embedding_dims": len(s.get("embedding") or [])} for s in d.stars]})
        print(f"\n=== {name}  {d.seconds}s  attempts={d.attempts}  ${d.billing.total_usd():.5f}  error={d.error}")
        for s in d.stars:
            print(f"  ★ {s['title']}  {s['description']}  (embedding {len(s.get('embedding') or [])} dims)")
            for ch in s["children"]:
                print(f"      - {ch['idx']} {ch['kind']:<11}{ch['attributes']['strength']:<7}{ch['title']} | 「{ch['quote']}」")
    p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_step3_check.json"
    p.write_text(json.dumps({"model": CS.STAR_MAKER_MODEL, "rows": rows}, ensure_ascii=False, indent=1))
    print("saved", p.relative_to(REPO_ROOT))

asyncio.run(main())
