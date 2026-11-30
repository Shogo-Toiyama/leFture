"""
ステップ4: 本番のスレッド「挨拶」(2026-11-29、開発者)の、星が作られうる3件で、星を作る役のモデルを比べる。
本番の make_chat_stars をモデルだけ差し替えて呼ぶ(プロンプト・検証・embedding は本番のまま)。DB には書かない。
比べるもの: 本番(Haiku 5.5 low、保存済みの星) / Haiku 5.5 none / Gemini 3.1 Flash-Lite(推論なし)。
  .venv/bin/python <this> --dry-run
  .venv/bin/python <this>
"""
import argparse
import asyncio
import json
import os
from datetime import datetime

import star_maker_lib as L  # .env と path
from supabase import create_client

from app.services import chat_stars as CS

HERE, REPO_ROOT = L.HERE, L.REPO_ROOT
DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"
THREAD = "d40dea61-2292-4a6a-94a0-e26113d60e48"
CONFIGS = {"haiku-none": ("anthropic/claude-haiku-5-5", "none"), "flash-lite-none": ("gemini/gemini-3.1-flash-lite", "none")}


def load(c):
    rows = c.table("chat_messages").select("id, role, content, status, created_at").eq("thread_id", THREAD) \
        .is_("deleted_at", "null").order("created_at").order("id").execute().data
    cases = []
    for i, r in enumerate(rows):
        if r["role"] != "user" or i + 1 >= len(rows):
            continue
        router = (c.table("chat_messages").select("router").eq("id", rows[i + 1]["id"]).single().execute().data or {}).get("router") or {}
        if not router.get("generate_star"):
            continue
        prod = c.table("galaxy_stars").select("title, children, source_ref").eq("source", "chat") \
            .eq("source_ref->>message_id", r["id"]).is_("deleted_at", "null").execute().data
        cases.append({"message_id": r["id"], "message": r["content"], "history": rows[:i], "day": r["created_at"][:10],
                      "production": sorted(prod, key=lambda s: int(s["source_ref"]["topic_idx"]))})
    return cases


def show(stars):
    for s in stars:
        print(f"  ★ {s['title']}")
        for ch in s["children"]:
            print(f"      - {ch['kind']:<11}{ch['attributes']['strength']:<7}{ch['title']} | 「{ch['quote']}」")
    if not stars:
        print("  (星なし)")


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    cases = load(c)
    print(f"{len(cases)} cases (router generate_star = true):")
    for k in cases:
        print(f"  {k['message_id'][:8]}  {k['message'][:50]!r}  production stars: {sum(1 + len(s['children']) for s in k['production'])}")
    if a.dry_run:
        print("DRY RUN OK (no API calls)")
        return
    rows = []
    for k in cases:
        print(f"\n######## {k['message'][:60]!r}\n--- production (Haiku low)")
        show(k["production"])
        for name, (model, effort) in CONFIGS.items():
            CS.STAR_MAKER_MODEL, CS.STAR_MAKER_REASONING = model, effort
            d = await CS.make_chat_stars(c, DEV, k["message"], k["history"], "ja", k["day"])
            n = sum(1 + len(s["children"]) for s in d.stars)
            print(f"--- {name}  {d.seconds}s  stars={n}  ${d.billing.total_usd():.5f}  attempts={d.attempts} error={d.error}")
            show(d.stars)
            rows.append({"message_id": k["message_id"], "config": name, "seconds": d.seconds, "stars": n,
                         "cost_usd": d.billing.total_usd(), "error": d.error,
                         "output": [{kk: vv for kk, vv in s.items() if kk != "embedding"} for s in d.stars]})
    p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_step4_live_models.json"
    p.write_text(json.dumps({"thread": THREAD, "configs": CONFIGS, "cases": [{"message_id": k["message_id"], "production": k["production"]} for k in cases],
                             "rows": rows}, ensure_ascii=False, indent=1))
    print("\nsaved", p.relative_to(REPO_ROOT))

asyncio.run(main())
