"""Nebula forming (2026-12-13): fine groups by embedding, then ONE LLM call joins them into nebulae.

1. Fine groups: chat stars that have an inner child (trait / value / insight / aspiration) are clustered on their
   inner-child vectors (inputs/persona_inner.json, made by inner.py) with a small t. Groups of 2+ become G1..Gn.
2. Every other chat star (singletons and stars without an inner child) is passed as a LOOSE STAR.
3. The LLM (gpt-6-luna by default) reads everything and returns nebulae, waiting patterns and a check.
Machine checks after the call only measure (ids valid, one star one nebula, size, turn inside members, ground-truth
themes); they change nothing.

  .venv/bin/python <this> --dry-run           free: builds the prompt, validates the schema on a mock answer
  .venv/bin/python <this> --live [--model M]  one call. Cost is printed first.
"""
import argparse
import asyncio
import json
import pathlib
import sys
import time
from collections import Counter
from datetime import datetime

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[4]
sys.path.insert(0, str(HERE))
import nebula as N  # noqa: E402

PRICES = {"gpt-6-luna": (0.10, 0.50), "anthropic/claude-haiku-5-5": (0.10, 0.50)}  # $/M (see constellation results md)
MAX_OUT = 6000
PROMPTS = {"v1": "nebula_form_prompt_v1.txt"}
IDS = {"type": "array", "items": {"type": "string"}}
SCHEMA = {"type": "object", "additionalProperties": False, "required": ["reading", "nebulae", "waiting", "check"], "properties": {
    "reading": {"type": "string"},
    "nebulae": {"type": "array", "items": {"type": "object", "additionalProperties": False, "required": ["name", "summary", "turn", "members"],
                "properties": {"name": {"type": "string"}, "summary": {"type": "string"}, "turn": IDS, "members": IDS}}},
    "waiting": {"type": "array", "items": {"type": "object", "additionalProperties": False, "required": ["pattern", "reason", "members"],
                "properties": {"pattern": {"type": "string"}, "reason": {"type": "string", "enum": ["no_turn_yet", "too_small"]}, "members": IDS}}},
    "check": {"type": "string"}}}


def build(user, t):
    data = json.loads((HERE / "inputs" / f"{user}.json").read_text(encoding="utf-8"))
    chat = sorted([s for s in data["stars"] if s["source"] == "chat"], key=lambda s: (s["day"], s["id"]))
    for k, s in enumerate(chat):
        s["h"] = f"S{k + 1:02d}"; s["u"] = N.unit(s["emb"])
    inner = [s for s in chat if s.get("emb_from") == "inner"]
    clusters, _ = N.cluster(inner, t)
    groups = sorted([sorted(c, key=lambda s: s["day"]) for c in clusters if len(c) >= 2], key=lambda c: c[0]["day"])
    grouped = {s["h"] for c in groups for s in c}
    loose = [s for s in chat if s["h"] not in grouped]

    def line(s):
        kids = "\n".join(f"    - {k.split(':', 2)[0]} ({k.split(':', 2)[1]}): {k.split(':', 2)[2]}" for k in s["kids"])
        return f"  {s['h']} | {s['day']} | {s['title']} — {s['desc']}\n{kids}"
    parts = ["GROUPS:"]
    for g, c in enumerate(groups, 1):
        parts += [f"G{g}"] + [line(s) for s in c]
    parts += ["", "LOOSE STARS:"] + [line(s) for s in loose]
    return chat, groups, loose, "\n".join(parts) + "\n"


def measure(out, chat):
    by = {s["h"]: s for s in chat}
    res, seen, notes = {}, Counter(), []
    unknown = [i for n in out["nebulae"] + out["waiting"] for i in n["members"] if i not in by]
    res["ids_valid"] = not unknown
    for n in out["nebulae"]:
        seen.update(i for i in n["members"] if i in by)
    res["one_star_one_nebula"] = all(v == 1 for v in seen.values())
    res["size_ok"] = all(len(n["members"]) >= N.MIN_CHAT and len({by[i]["day"] for i in n["members"] if i in by}) >= N.MIN_DAYS for n in out["nebulae"])
    res["turn_inside"] = all(set(n["turn"]) <= set(n["members"]) for n in out["nebulae"])
    theme_total = Counter(s["theme"] for s in chat)
    for n in out["nebulae"]:
        notes.append((n["name"], dict(Counter(by[i]["theme"] or "-" for i in n["members"] if i in by))))
    covered = Counter(by[i]["theme"] or "-" for i in seen)
    res["coverage"] = {th or "-": f"{covered.get(th or '-', 0)}/{c}" for th, c in theme_total.items()}
    return res, notes, unknown


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--live", action="store_true"); ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--model", default="gpt-6-luna"); ap.add_argument("--prompt", default="v1", choices=list(PROMPTS))
    ap.add_argument("--user", default="persona_inner"); ap.add_argument("--t", type=float, default=0.30)
    a = ap.parse_args()
    system = (HERE / "prompts" / PROMPTS[a.prompt]).read_text(encoding="utf-8")
    chat, groups, loose, user = build(a.user, a.t)
    pin, pout = PRICES[a.model]
    est = (len(system) + len(user)) / 1.6  # mixed EN/JP text: about 1.6 chars per token (rough)
    print(f"chat stars {len(chat)}; groups {len(groups)} (sizes {[len(c) for c in groups]}); loose {len(loose)}")
    print(f"est. input ~{int(est)} tokens; cost est ${est * pin / 1e6 + 1500 * pout / 1e6:.5f} .. ${est * pin / 1e6 + MAX_OUT * pout / 1e6:.5f}")
    import jsonschema
    if not a.live:
        mock = {"reading": "x", "nebulae": [{"name": "x", "summary": "x", "turn": [], "members": [s["h"] for s in groups[0]]}],
                "waiting": [{"pattern": "x", "reason": "too_small", "members": [loose[0]["h"]]}], "check": "x"}
        jsonschema.validate(mock, SCHEMA)
        print("dry-run measure:", measure(mock, chat)[0])
        (HERE / "results" / "_dryrun_user_prompt.txt").write_text(user, encoding="utf-8")
        print("user prompt written to results/_dryrun_user_prompt.txt (delete after reading)")
        return
    sys.path.insert(0, str(ROOT / "lefture_backend"))
    from dotenv import load_dotenv
    load_dotenv(ROOT / "lefture_backend" / ".env")
    from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM

    async def call():
        t0 = time.perf_counter()
        r = await UnifiedLLM(BillingEngine(task_type="nebula_form_test")).generate(
            a.model, [Message(role="system", content=system), Message(role="user", content=user)],
            LLMOptions(output_type="json", json_schema=SCHEMA, temperature=0.0, max_tokens=MAX_OUT, reasoning_effort="low"))
        return r, round(time.perf_counter() - t0, 2)
    r, secs = asyncio.run(call())
    cost = round(r.input_tokens * pin / 1e6 + r.output_tokens * pout / 1e6, 6)
    out = r.output_json
    try:
        jsonschema.validate(out, SCHEMA); res, notes, unknown = measure(out, chat)
    except Exception as e:
        res, notes, unknown = {"schema_valid": False, "error": str(e)[:300]}, [], []
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S"); tag = a.model.split("/")[-1]
    base = HERE / "results" / f"{stamp}_form_{a.prompt}_{a.user}_{tag}"
    rec = {"model": a.model, "prompt": a.prompt, "user": a.user, "t": a.t, "reasoning": "low", "latency_s": secs,
           "tokens": {"in": r.input_tokens, "out": r.output_tokens}, "cost_usd": cost, "finish": r.finish_reason,
           "groups": [[s["h"] for s in c] for c in groups], "measure": res, "theme_mix": notes, "unknown_ids": unknown, "output_raw": out}
    base.with_suffix(".json").write_text(json.dumps(rec, ensure_ascii=False, indent=1), encoding="utf-8")
    by = {s["h"]: s for s in chat}
    L = [f"# 星雲づくり {a.prompt} / {a.model} / {a.user} / t={a.t}", "",
         f"{secs}s、in {r.input_tokens} / out {r.output_tokens} tokens、${cost}、finish {r.finish_reason}", "",
         f"機械の計測: {json.dumps(res, ensure_ascii=False)}", "", "## reading", out.get("reading", ""), "", "## 星雲"]
    for n in out.get("nebulae", []):
        L += ["", f"### {n['name']}", n["summary"], f"turn: {n['turn']}"]
        L += [f"- {i} {by[i]['day']} [{by[i]['theme'] or '-'}] {by[i]['title']} — {', '.join(by[i]['kids'])}" if i in by else f"- {i} (unknown)" for i in n["members"]]
    L += ["", "## waiting"]
    for w in out.get("waiting", []):
        L += [f"- {w['reason']}: {w['pattern']} — " + "、".join(f"{i}[{by[i]['theme'] or '-'}]{by[i]['title']}" if i in by else i for i in w["members"])]
    used = {i for n in out.get("nebulae", []) for i in n["members"]} | {i for w in out.get("waiting", []) for i in w["members"]}
    L += ["", "## どこにも入らなかった星", "、".join(f"{s['h']}[{s['theme'] or '-'}]{s['title']}" for s in chat if s["h"] not in used), "", "## check", out.get("check", "")]
    base.with_suffix(".md").write_text("\n".join(L) + "\n", encoding="utf-8")
    print("\n".join(L))


if __name__ == "__main__":
    main()
