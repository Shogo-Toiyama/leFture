"""
ステップ2a: 星を作る役のモデル選び。3ケース × 3モデル(各1設定)= 9回。PLAN.md。
ケース: 225(実データ、要素が多い)/ t10(合成、2つの話題＋健康)/ 78(実データ、弱い B。星0個か弱い1つ)。
  .venv/bin/python <this> --dry-run
  .venv/bin/python <this>
"""
import argparse
import asyncio
import json
from datetime import datetime

import star_maker_lib as L
from app.services.helpers.llm_unified import BillingEngine, UnifiedLLM

HERE, REPO_ROOT = L.HERE, L.REPO_ROOT
RATE = {"flash-lite": (0.25e-6, 1.5e-6), "haiku-5.5": (0.10e-6, 0.50e-6), "luna": (0.10e-6, 0.50e-6), "haiku-5.5-none": (0.10e-6, 0.50e-6)}  # 見積もり用(第三者サイト経由。luna は haiku と同額と仮定=未確認)


def cases():
    msgs = json.load(open(HERE / "inputs" / "messages.json"))
    tricky = {c["id"]: c for c in json.load(open(HERE / "tricky_cases.json"))["cases"]}
    out = []
    for key in (225, "t10", 78):
        if key == "t10":
            out.append(("t10", tricky["t10"]["message"], "(none)", "2026-11-29"))
        else:
            m = msgs[key]
            out.append((f"#{key}", m["content"], L.earlier_rounds_text(msgs, key), m["created_at"][:10]))
    return out


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--prompt", default="star_maker_prompt.txt")
    ap.add_argument("--only", default="", help="comma separated MODELS keys (default: all)")
    a = ap.parse_args()
    models = [m for m in (a.only.split(",") if a.only else list(L.MODELS)) if m]
    system = L.system_prompt("ja", a.prompt)
    cs = cases()
    est = 0
    for name, msg, earlier, day in cs:
        u = L.user_input(msg, earlier, day)
        tin = L.estimate_tokens(system) + L.estimate_tokens(u)
        for mn in models:
            est += tin * RATE[mn][0] + 500 * RATE[mn][1]
        print(f"  {name}: 入力≈{tin:,}トークン(system {L.estimate_tokens(system):,})  新しい発言 {len(msg)}字  直前の往復 {len(earlier)}字")
    print(f"モデル: { {k: L.MODELS[k] for k in models} }\n見積もり合計(出力500トークンとして)≈${est:.4f}")
    if a.dry_run:
        print("DRY RUN OK (no API calls)")
        return
    billing = BillingEngine(task_type="chat_star_step2a")
    llm = UnifiedLLM(billing)
    rows = []
    for name, msg, earlier, day in cs:
        u = L.user_input(msg, earlier, day)
        for mn in models:
            row = {"case": name, **await L.run_one(llm, billing, mn, system, u, msg)}
            rows.append(row)
            c = row["checks"]
            print(f"\n=== {name} / {mn}  {row['latency_s']}s  in={row['tokens']['in']} out={row['tokens']['out']}  ${row['cost_usd']:.5f}  finish={row['finish']}  {c}")
            for s in (row["output"] or {}).get("stars", []):
                print(f"  ★ {s['title']}  [{s['sensitive']}]  {s['description']}")
                for ch in s["children"]:
                    print(f"      - {ch['kind']:<10}{ch['strength']:<7}{ch['title']} | {ch['description']} | 「{ch['quote']}」")
            if not (row["output"] or {}).get("stars"):
                print("  (星なし)", row["json_error"] or "")
    print(f"\nTOTAL ${billing.total_usd():.5f}")
    tag = ("-".join(models) if a.only else "all") + ("" if a.prompt == "star_maker_prompt.txt" else "_" + a.prompt.removesuffix(".txt"))
    p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_step2a_models_{tag}.json"
    p.write_text(json.dumps({"cases": [c[0] for c in cs], "prompt": a.prompt, "models": {k: L.MODELS[k] for k in models}, "total_cost_usd": billing.total_usd(), "rows": rows}, ensure_ascii=False, indent=1))
    print("saved", p.relative_to(REPO_ROOT))

asyncio.run(main())
