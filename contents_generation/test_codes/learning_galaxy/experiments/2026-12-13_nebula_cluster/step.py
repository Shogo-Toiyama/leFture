"""Nebula growth replay (2026-12-13): nebulae are born and fed step by step, as in production.

The persona's chat stars arrive in date order. Every STEP_EVERY new chat stars (production idea: "every 10 new chat stars
or once a day"), one LLM call gets: the existing nebulae (name, summary, up to SHOW stars), ALL waiting stars (decision
2026-12-13: no trimming), and the new stars. It returns joins, births, not_inner and waiting.
Births are strict (large and clear): the prompt states MIN_STARS / MIN_WEEKS and the code enforces them too (a birth that
fails goes back to waiting and is logged). Nebulae never lose stars and keep their names. No embeddings are used.

  .venv/bin/python <this> --dry-run            free: replays with a mock answer (everything waits), prints prompt sizes
  .venv/bin/python <this> --live [--model M]   one call per step. Cost is printed first.
"""
import argparse
import asyncio
import json
import pathlib
import sys
import time
from collections import Counter
from datetime import date, datetime

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[4]
PRICES = {"gpt-6-luna": (0.10, 0.50), "anthropic/claude-haiku-5-5": (0.10, 0.50), "gpt-6.1-terra": (1.0, 5.0), "gemini/gemini-4-hydrogen": (1.50, 7.50)}  # $/M (see constellation results md)
PROMPTS = {"v2": "nebula_step_prompt_v2.txt", "v3": "nebula_step_prompt_v3.txt", "v4": "nebula_step_prompt_v4.txt", "v5": "nebula_step_prompt_v5.txt", "v6": "nebula_step_prompt_v6.txt", "v7": "nebula_step_prompt_v7.txt", "v8": "nebula_step_prompt_v8.txt", "v9": "nebula_step_prompt_v9.txt"}
STEP_EVERY, SHOW, MIN_STARS, MIN_WEEKS, MAX_OUT = 10, 6, 8, 3, 4000
MIN_DAYS = 0  # v8: 5 stars on 3+ days replaces 8 stars over 3+ weeks (2026-12-14)
MAX_BIRTHS = 1  # v3: at most one birth per call (0 = no limit)
IDS = {"type": "array", "items": {"type": "string"}}
SCHEMA = {"type": "object", "additionalProperties": False, "required": ["notes", "candidates", "joins", "births", "not_inner", "waiting"], "properties": {
    "notes": {"type": "string"},
    "candidates": {"type": "array", "items": {"type": "object", "additionalProperties": False, "required": ["root", "members", "weeks", "ready"],
                   "properties": {"root": {"type": "string"}, "members": IDS, "weeks": {"type": "integer"}, "ready": {"type": "boolean"}}}},
    "joins": {"type": "array", "items": {"type": "object", "additionalProperties": False, "required": ["star", "nebula"],
              "properties": {"star": {"type": "string"}, "nebula": {"type": "string"}}}},
    "births": {"type": "array", "items": {"type": "object", "additionalProperties": False, "required": ["name", "summary", "turn", "members"],
               "properties": {"name": {"type": "string"}, "summary": {"type": "string"}, "turn": IDS, "members": IDS}}},
    "not_inner": IDS, "waiting": IDS}}


def week(s):
    return date.fromisoformat(s["day"]).isocalendar()[:2]


def line(s):
    kids = "\n".join(f"    - {k.split(':', 2)[0]} ({k.split(':', 2)[1]}): {k.split(':', 2)[2]}" for k in s["kids"])
    return f"  {s['h']} | {s['day']} | {s['title']} — {s['desc']}\n{kids}"


def user_prompt(nebulae, waiting, new, by):
    p = ["NEBULAE:" + ("" if nebulae else " (none yet)")]
    for n in nebulae:
        show = [i for i in n["turn"] if i in n["members"]][:SHOW]
        show += [i for i in reversed(n["members"]) if i not in show][:SHOW - len(show)]
        p += [f"{n['id']} | {n['name']} | {n['summary']} | {len(n['members'])} stars, for example:"] + [line(by[i]) for i in sorted(show)]
    p += ["", "WAITING STARS:" + ("" if waiting else " (none)")] + [line(by[i]) for i in waiting]
    p += ["", "NEW STARS:"] + [line(s) for s in new]
    return "\n".join(p) + "\n"


def apply(out, nebulae, waiting, new, by, log):
    """Apply one answer; return the new waiting list. Invalid parts are logged and ignored (the stars keep waiting)."""
    new_ids = [s["h"] for s in new]
    pool = set(waiting) | set(new_ids)
    placed, ids = set(), {n["id"]: n for n in nebulae}
    for j in out["joins"]:
        if j["star"] in pool and j["star"] not in placed and j["nebula"] in ids:
            ids[j["nebula"]]["members"].append(j["star"]); placed.add(j["star"])
        else:
            log.append(f"join ignored: {j}")
    start = len(nebulae)
    for b in out["births"]:
        m = [i for i in b["members"] if i in pool and i not in placed]
        weeks = {week(by[i]) for i in m}
        if MAX_BIRTHS and len(nebulae) - start >= MAX_BIRTHS:
            log.append(f"birth rejected (max {MAX_BIRTHS} per call): {b['name']}")
        elif len(m) >= MIN_STARS and len(weeks) >= MIN_WEEKS and len({by[i]["day"] for i in m}) >= MIN_DAYS:
            nid = f"N{len(nebulae) + 1}"
            nebulae.append({"id": nid, "name": b["name"], "summary": b["summary"], "turn": b["turn"], "members": m, "born": max(by[i]["day"] for i in m), "born_step_end": new[-1]["day"]})
            ids[nid] = nebulae[-1]; placed |= set(m)
        else:
            log.append(f"birth rejected by gate ({len(m)} stars, {len(weeks)} weeks, {len({by[i]['day'] for i in m})} days): {b['name']}")
    not_inner = set(out["not_inner"]) & set(new_ids) - placed
    listed = placed | not_inner | set(out["waiting"])
    missing = [i for i in new_ids if i not in listed]
    if missing:
        log.append(f"new stars not listed anywhere (kept waiting): {missing}")
    return [i for i in sorted(pool) if i not in placed and i not in not_inner], sorted(not_inner)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--live", action="store_true"); ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--model", default="gpt-6-luna"); ap.add_argument("--prompt", default="v7", choices=list(PROMPTS))
    ap.add_argument("--user", default="persona")
    ap.add_argument("--tag", default="", help="suffix for the result file name (e.g. run1)")
    ap.add_argument("--preview", action="store_true", help="append prompts/nebula_preview_addon_v1.txt and send all stars in one call")
    ap.add_argument("--min-stars", type=int, default=None, help="preview only: relax the birth gate on stars (production: 8)")
    ap.add_argument("--min-weeks", type=int, default=None, help="preview only: relax the birth gate on weeks (production: 3)")
    a = ap.parse_args()
    global MAX_BIRTHS, SCHEMA, MIN_WEEKS, MIN_STARS, STEP_EVERY
    global MIN_DAYS
    if a.prompt in ("v8", "v9"):
        MIN_STARS, MIN_WEEKS, MIN_DAYS = 5, 1, 3
    MIN_STARS = MIN_STARS if a.min_stars is None else a.min_stars
    MIN_WEEKS = MIN_WEEKS if a.min_weeks is None else a.min_weeks
    if a.prompt in ("v2", "v5", "v6", "v7", "v8", "v9"):  # v2/v5: no per-call birth limit, no candidates list (as first run)
        MAX_BIRTHS = 0
        SCHEMA = {**SCHEMA, "required": [k for k in SCHEMA["required"] if k != "candidates"],
                  "properties": {k: v for k, v in SCHEMA["properties"].items() if k != "candidates"}}
    system = (HERE / "prompts" / PROMPTS[a.prompt]).read_text(encoding="utf-8").replace("{MIN_STARS}", str(MIN_STARS)).replace("{MIN_WEEKS}", str(MIN_WEEKS)).replace("{MIN_DAYS}", str(MIN_DAYS))
    if a.preview:
        system += (HERE / "prompts" / "nebula_preview_addon_v1.txt").read_text(encoding="utf-8").replace("{MIN_STARS}", str(MIN_STARS))
    data = json.loads((HERE / "inputs" / f"{a.user}.json").read_text(encoding="utf-8"))
    chat = sorted([s for s in data["stars"] if s["source"] == "chat"], key=lambda s: (s["day"], s["id"]))
    for k, s in enumerate(chat):
        s["h"] = f"S{k + 1:02d}"
    by = {s["h"]: s for s in chat}
    if a.preview:
        STEP_EVERY = len(chat)
    steps = [chat[i:i + STEP_EVERY] for i in range(0, len(chat), STEP_EVERY)]
    pin, pout = PRICES[a.model]
    if a.live:
        sys.path.insert(0, str(ROOT / "lefture_backend"))
        from dotenv import load_dotenv
        load_dotenv(ROOT / "lefture_backend" / ".env")
        from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM
    import jsonschema

    nebulae, waiting, dropped, total, L, recs = [], [], [], 0.0, [], []
    for k, new in enumerate(steps, 1):
        user = user_prompt(nebulae, waiting, new, by)
        est = (len(system) + len(user)) / 1.6
        head = f"step {k}: {new[0]['day']}..{new[-1]['day']}, new {len(new)}, waiting {len(waiting)}, nebulae {len(nebulae)}, est. in ~{int(est)} tokens"
        print(head)
        log = []
        if not a.live:
            out = {"notes": "x", "joins": [], "births": [], "not_inner": [], "waiting": [s["h"] for s in new]}
            if "candidates" in SCHEMA["required"]:
                out["candidates"] = []
            jsonschema.validate(out, SCHEMA); r = None; secs = 0
        else:
            async def call():
                from app.services.helpers import llm_unified
                # experiment-only (as in the constellation runs): let reasoning_effort through for gpt-6.1-terra
                llm_unified._REASONING_EFFORT_PASSTHROUGH_MODELS = llm_unified._REASONING_EFFORT_PASSTHROUGH_MODELS | {"gpt-6.1-terra"}
                temp = 1.0 if a.model == "gpt-6.1-terra" else 0.0  # as in the constellation runs
                billing = BillingEngine(task_type="nebula_step_test")
                t0 = time.perf_counter()
                r = await UnifiedLLM(billing).generate(
                    a.model, [Message(role="system", content=system), Message(role="user", content=user)],
                    LLMOptions(output_type="json", json_schema=SCHEMA, temperature=temp, max_tokens=MAX_OUT, reasoning_effort="low"))
                return r, round(time.perf_counter() - t0, 2), sum(x.cost_usd for x in billing.records)
            r, secs, billed = asyncio.run(call())
            out = r.output_json
            cost = r.input_tokens * pin / 1e6 + r.output_tokens * pout / 1e6
            if billed and billed > cost:  # billing engine counts thinking tokens when the provider reports them separately
                cost = billed
            total += cost
            try:
                jsonschema.validate(out, SCHEMA)
            except Exception as e:
                log.append(f"schema invalid: {str(e)[:200]}"); out = {"notes": "", "candidates": [], "joins": [], "births": [], "not_inner": [], "waiting": []}
            print(f"  {secs}s in {r.input_tokens} out {r.output_tokens} ${cost:.6f}")
        before = {n["id"]: len(n["members"]) for n in nebulae}
        waiting, ni = apply(out, nebulae, waiting, new, by, log)
        dropped += ni
        L += ["", f"## {head}" + (f" — {secs}s, in {r.input_tokens} / out {r.output_tokens}" if r else ""), f"notes: {out['notes']}"]
        for c in out.get("candidates", []):
            m = [i for i in c["members"] if i in by]
            L.append(f"- 候補{'（準備OK）' if c['ready'] else ''}: {c['root']} — LLM {len(c['members'])}個・{c['weeks']}週 / コード {len(m)}個・{len({week(by[i]) for i in m})}週 — " + "、".join(f"{i}[{by[i]['theme'] or '-'}]" for i in m))
        for n in nebulae:
            added = n["members"][before.get(n["id"], 0):]
            if added:
                tag = "誕生" if n["id"] not in before else "追加"
                L.append(f"- {tag} {n['id']}「{n['name']}」+{len(added)}: " + "、".join(f"{i}[{by[i]['theme'] or '-'}]{by[i]['title']}" for i in added))
        L.append(f"- not_inner: " + "、".join(f"{i}[{by[i]['theme'] or '-'}]{by[i]['title']}" for i in ni))
        L.append(f"- 待ち（{len(waiting)}）: " + "、".join(f"{i}[{by[i]['theme'] or '-'}]" for i in waiting))
        L += [f"- log: {x}" for x in log]
        recs.append({"step": k, "user_prompt_chars": len(user), "tokens": {"in": r.input_tokens, "out": r.output_tokens} if r else None, "log": log, "output_raw": out})
        if not a.live:
            print("  waiting now", len(waiting))
    themes = Counter(s["theme"] or "-" for s in chat)
    summary = ["", "## 最後の状態"]
    for n in nebulae:
        summary += [f"### {n['id']} {n['name']}（誕生 {n['born']}、{len(n['members'])}個、テーマ {dict(Counter(by[i]['theme'] or '-' for i in n['members']))}）", n["summary"], f"turn: {n['turn']}"]
    summary += [f"待ちのまま {len(waiting)}: " + "、".join(f"{i}[{by[i]['theme'] or '-'}]{by[i]['title']}" for i in waiting),
                f"not_inner {len(dropped)}: テーマ {dict(Counter(by[i]['theme'] or '-' for i in dropped))}", f"全体のテーマ: {dict(themes)}"]
    print("\n".join(summary))
    if not a.live:
        return
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S"); tag = a.model.split("/")[-1]
    base = HERE / "results" / f"{stamp}_step_{a.prompt}_{a.user}_{tag}{'_' + a.tag if a.tag else ''}"
    head = [f"# 星雲の育ち方 {a.prompt} / {a.model} / {a.user}", "", f"{STEP_EVERY}個ごとに1回、{len(steps)}回、合計 ${total:.6f}。産む条件 {MIN_STARS}個・{MIN_WEEKS}週。"]
    base.with_suffix(".md").write_text("\n".join(head + L + summary) + "\n", encoding="utf-8")
    base.with_suffix(".json").write_text(json.dumps({"model": a.model, "prompt": a.prompt, "cost_usd": round(total, 6), "steps": recs, "nebulae": nebulae}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"total ${total:.6f} -> {base.name}.md")


if __name__ == "__main__":
    main()
