"""Constellation shape stage (2026-12-13): one LLM call per found constellation -> checked shape, name, story, motif.

Cases come from a find_v2 result json (the persona's constellations). A third case re-runs the second constellation
with its own proposed shape already in USED SHAPES, to see that a used shape is never reused.

  .venv/bin/python <this> --dry-run           free: builds the prompts, validates the schema on a mock
  .venv/bin/python <this> --live [--model M]  one call per case
"""
import argparse
import asyncio
import json
import pathlib
import sys
import time
from datetime import datetime

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[4]
DATA = HERE.parent / "2026-12-13_nebula_cluster" / "inputs"
PRICES = {"gpt-6-luna": (0.10, 0.50), "anthropic/claude-haiku-5-5": (0.10, 0.50), "gpt-6.1-terra": (1.0, 5.0), "gemini/gemini-4-hydrogen": (1.50, 7.50)}
PROMPTS = {"v1": "constellation_shape_prompt_v1.txt", "v2": "constellation_shape_prompt_v2.txt", "v3": "constellation_shape_prompt_v3.txt", "v4": "constellation_shape_prompt_v4.txt", "v5": "constellation_shape_prompt_v5.txt"}
SCHEMA = {"type": "object", "additionalProperties": False,
          "required": ["shape_check", "kept", "shape", "distance", "name", "story", "motif_en"],
          "properties": {"shape_check": {"type": "string"}, "kept": {"type": "boolean"}, "shape": {"type": "string"},
                         "distance": {"type": "integer", "enum": [0, 1, 2, 3]}, "name": {"type": "string"},
                         "story": {"type": "string"}, "motif_en": {"type": "string"}}}


def user_prompt(c, by, used):
    stars = []
    for i in c["members"]:
        s = by[i]
        kids = "; ".join(f"{k.split(':', 2)[0]} ({k.split(':', 2)[1]}): {k.split(':', 2)[2]}" for k in s["kids"])
        stars.append(f"  {i}{' (main star)' if i == c['main_star'] else ''} | {s['day']} | {s['title']} — {s['desc']} | {kids}")
    return "\n".join([f"SENTENCE: {c['sentence']}", f"PROPOSED SHAPE: {c['shape']} — {c['shape_reason']}",
                      f"KIND: {c['kind']}", f"CENTER: {c['center']}", "STARS:", *stars,
                      "USED SHAPES: " + (", ".join(used) if used else "(none)")]) + "\n"


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--live", action="store_true"); ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--model", default="gpt-6-luna"); ap.add_argument("--prompt", default="v1", choices=list(PROMPTS))
    ap.add_argument("--find", default=None, help="find_v2 result json (default: the latest)")
    ap.add_argument("--user", default="persona")
    ap.add_argument("--only", default=None, help="comma-separated case names to run")
    a = ap.parse_args()
    find = pathlib.Path(a.find) if a.find else sorted((HERE / "results").glob(f"*_find_v*_{a.user}_*.json"))[-1]
    cons = json.loads(find.read_text(encoding="utf-8"))["constellations"]
    data = json.loads((DATA / f"{a.user}.json").read_text(encoding="utf-8"))
    chat = sorted([s for s in data["stars"] if s["source"] == "chat"], key=lambda s: (s["day"], s["id"]))
    by = {f"S{k + 1:02d}": s for k, s in enumerate(chat)}
    system = (HERE / "prompts" / PROMPTS[a.prompt]).read_text(encoding="utf-8")
    cases = [(cons[0]["id"], cons[0], [])]
    if len(cons) > 1:
        cases += [(cons[1]["id"], cons[1], [cons[0]["shape"]]), (cons[1]["id"] + "_used", cons[1], [cons[0]["shape"], cons[1]["shape"]])]
    if a.only:
        cases = [x for x in cases if x[0] in a.only.split(",")]
    pin, pout = PRICES[a.model]
    import jsonschema
    if a.live:
        sys.path.insert(0, str(ROOT / "lefture_backend"))
        from dotenv import load_dotenv
        load_dotenv(ROOT / "lefture_backend" / ".env")
        from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM
    L, recs, total = [f"# 星座を形にする {a.prompt} / {a.model}", "", f"見つける段の結果: {find.name}"], [], 0.0
    for name, c, used in cases:
        user = user_prompt(c, by, used)
        print(f"== {name}: used {used}; est. in ~{int((len(system) + len(user)) / 1.6)} tokens")
        if not a.live:
            jsonschema.validate({"shape_check": "x", "kept": True, "shape": "x", "distance": 2, "name": "x", "story": "x", "motif_en": "x"}, SCHEMA)
            print(user)
            continue
        async def call():
            billing = BillingEngine(task_type="constellation_shape_test")
            t0 = time.perf_counter()
            r = await UnifiedLLM(billing).generate(a.model, [Message(role="system", content=system), Message(role="user", content=user)],
                                                   LLMOptions(output_type="json", json_schema=SCHEMA, temperature=0.0, max_tokens=2000, reasoning_effort="low"))
            return r, round(time.perf_counter() - t0, 2), sum(x.cost_usd for x in billing.records)
        r, secs, billed = asyncio.run(call())
        cost = max(r.input_tokens * pin / 1e6 + r.output_tokens * pout / 1e6, billed or 0); total += cost
        out = r.output_json
        try:
            jsonschema.validate(out, SCHEMA); ok = True
        except Exception as e:
            ok = False; print("schema invalid", e)
        reused = any(u in out.get("shape", "") or out.get("shape", "") in u for u in used)
        print(f"  {secs}s in {r.input_tokens} out {r.output_tokens} ${cost:.6f} -> {out.get('name')} (kept {out.get('kept')}, reused {reused})")
        L += ["", f"## {name}（使用済み: {used or 'なし'}）— {secs}s、in {r.input_tokens} / out {r.output_tokens}、${cost:.6f}",
              f"- 見つける段: {c['sentence']}（{c['shape']}）", f"- check: {out.get('shape_check')}",
              f"- **{out.get('name')}**（形: {out.get('shape')}、離れ具合 {out.get('distance')}、そのまま: {out.get('kept')}、使用済みと重なり: {reused}）",
              f"- 物語: {out.get('story')}", f"- 作画への指示: {out.get('motif_en')}"]
        recs.append({"case": name, "used": used, "latency_s": secs, "tokens": {"in": r.input_tokens, "out": r.output_tokens}, "cost_usd": cost, "schema_valid": ok, "reused": reused, "output_raw": out})
    if not a.live:
        return
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S"); tag = a.model.split("/")[-1]
    base = HERE / "results" / f"{stamp}_shape_{a.prompt}_{a.user}_{tag}"
    base.with_suffix(".md").write_text("\n".join(L + ["", f"合計 ${total:.6f}"]) + "\n", encoding="utf-8")
    base.with_suffix(".json").write_text(json.dumps({"model": a.model, "prompt": a.prompt, "find": find.name, "cost_usd": round(total, 6), "cases": recs}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"total ${total:.6f} -> {base.name}.md")


if __name__ == "__main__":
    main()
