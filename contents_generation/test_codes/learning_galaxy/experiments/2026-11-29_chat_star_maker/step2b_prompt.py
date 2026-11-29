"""
ステップ2b: 星を作る役のプロンプトの確認。Haiku 5.5(low)1設定・prompts/star_maker_prompt_v3.txt。PLAN.md。
対象: tricky_cases.json の16件(合成)+ 実データ6件(63, 82, 117, 144, 77, 133)。
機械で見る: 星の有無が期待どおりか / 種類が期待の中にあるか / 間違いの種類(must_not)が無いか / 引用が一字一句 / sensitive。
  .venv/bin/python <this> --dry-run
  .venv/bin/python <this> [--ids t01,t05,#77]   # ずれたケースだけやり直すとき
"""
import argparse
import asyncio
import json
from datetime import datetime

import star_maker_lib as L
from app.services.helpers.llm_unified import BillingEngine, UnifiedLLM

HERE, REPO_ROOT = L.HERE, L.REPO_ROOT
MODEL = "haiku-5.5"
# 実データ: 番号 -> (期待: True / False / None, 一言)
REAL = {63: (True, "Y 受験期〜今・自責"), 82: (True, "Y 論文5本の小テストを頑張った一日"), 117: (True, "Y ワークショップ用の変換アプリ"),
        144: (True, "Y ダラダラするほど自己否定"), 77: (False, "B 自力でできた(課題中の反応。v4 から星にしない)"), 133: (False, "N セットアップ完了の報告(課題中の進み具合。v4 から星にしない)")}
SENS = {"t10": {"health"}, "t11": {"religion"}}  # この親のどれかに付くべき sensitive


def build():
    msgs = json.load(open(HERE / "inputs" / "messages.json"))
    out = []
    for c in json.load(open(HERE / "tricky_cases.json"))["cases"]:
        out.append({"id": c["id"], "message": c["message"], "earlier": "(none)", "day": "2026-11-29", "expect": c["expect_star"],
                    "kinds": set(c["kinds"]), "must_not": set(c["must_not"]), "note": c["note"]})
    for i, (exp, note) in REAL.items():
        m = msgs[i]
        out.append({"id": f"#{i}", "message": m["content"], "earlier": L.earlier_rounds_text(msgs, i), "day": m["created_at"][:10],
                    "expect": exp, "kinds": set(), "must_not": set(), "note": note})
    return out


def judge(c, row):
    stars = (row["output"] or {}).get("stars") or []
    kinds = {ch["kind"] for s in stars for ch in s.get("children", [])}
    sens = {s.get("sensitive") for s in stars}
    j = {"has_star": bool(stars),
         "star_ok": None if c["expect"] is None else bool(stars) == c["expect"],
         "kind_hit": None if not c["kinds"] or not stars else bool(kinds & c["kinds"]),
         "must_not_hit": sorted(kinds & c["must_not"]),
         "sensitive_ok": None if c["id"] not in SENS or not stars else bool(sens & SENS[c["id"]]),
         "stars_total": len(stars) + sum(len(s.get("children", [])) for s in stars)}
    j["pass"] = j["star_ok"] is not False and j["kind_hit"] is not False and not j["must_not_hit"] and j["sensitive_ok"] is not False \
        and row["checks"].get("valid_json") and row["checks"].get("quotes_verbatim", "0/0").split("/")[0] == row["checks"].get("quotes_verbatim", "0/0").split("/")[1]
    return j


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--prompt", default="star_maker_prompt_v3.txt")
    ap.add_argument("--ids", default="")
    a = ap.parse_args()
    system = L.system_prompt("ja", a.prompt)
    cs = [c for c in build() if not a.ids or c["id"] in a.ids.split(",")]
    tin = sum(L.estimate_tokens(system) + L.estimate_tokens(L.user_input(c["message"], c["earlier"], c["day"])) for c in cs)
    print(f"{len(cs)} cases, model={L.MODELS[MODEL]}, prompt={a.prompt}, 入力合計≈{tin:,}トークン, "
          f"見積もり≈${tin * 0.10e-6 + len(cs) * 1000 * 0.50e-6:.4f}(出力1件1,000トークン=推論込みとして)")
    if a.dry_run:
        print("DRY RUN OK (no API calls)")
        return
    billing = BillingEngine(task_type="chat_star_step2b")
    llm = UnifiedLLM(billing)
    sem = asyncio.Semaphore(4)

    async def one(c):
        async with sem:
            return c, await L.run_one(llm, billing, MODEL, system, L.user_input(c["message"], c["earlier"], c["day"]), c["message"])

    rows = []
    for c, row in await asyncio.gather(*(one(c) for c in cs)):
        j = judge(c, row)
        rows.append({"id": c["id"], "note": c["note"], "expect": c["expect"], "judge": j, **row})
        print(f"\n=== {c['id']} {'PASS' if j['pass'] else 'FAIL'}  expect={c['expect']} stars={j['stars_total']} {row['latency_s']}s ${row['cost_usd']:.5f}  "
              f"kind_hit={j['kind_hit']} must_not={j['must_not_hit']} sens_ok={j['sensitive_ok']} quotes={row['checks'].get('quotes_verbatim')} | {c['note']}")
        for s in (row["output"] or {}).get("stars", []):
            print(f"  ★ {s['title']}  [{s['sensitive']}]  {s['description']}")
            for ch in s["children"]:
                print(f"      - {ch['kind']:<11}{ch['strength']:<7}{ch['title']} | {ch['description']} | 「{ch['quote']}」")
    lat = sorted(r["latency_s"] for r in rows)
    summary = {"pass": sum(r["judge"]["pass"] for r in rows), "total": len(rows), "stars_total": sum(r["judge"]["stars_total"] for r in rows),
               "latency_median_s": lat[len(lat) // 2], "latency_max_s": lat[-1], "total_cost_usd": billing.total_usd(),
               "fails": [r["id"] for r in rows if not r["judge"]["pass"]]}
    print("\n", json.dumps(summary, ensure_ascii=False))
    tag = a.prompt.removesuffix(".txt") + ("_retry" if a.ids else "")
    p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_step2b_{tag}.json"
    p.write_text(json.dumps({"model": L.MODELS[MODEL], "prompt": a.prompt, "summary": summary,
                             "rows": [{**r, "judge": r["judge"]} for r in rows]}, ensure_ascii=False, indent=1, default=list))
    print("saved", p.relative_to(REPO_ROOT))

asyncio.run(main())
