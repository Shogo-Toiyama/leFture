"""Constellation finding replay (plan 06, phase 9, 2026-12-13): once a week, one LLM call looks for a constellation theme.

The persona's chat stars (../2026-12-13_nebula_cluster/inputs/persona.json) arrive in date order. At the end of every
week, one call gets the existing constellations (theme + stars) and every chat star that is in no constellation yet.
It returns joins and at most one birth (theme, kind, center, scenes, members, main star, turn).
Code checks a birth (5-12 stars, 3+ scenes, 3+ days, span 3+ weeks) and only logs what it rejects. Lecture stars that are
"stuck" (the chat thread started from that lecture) are listed per constellation, capped at a third.
Grade against ground_truth_persona.md by hand.

  .venv/bin/python <this> --dry-run            free: mock answers, prints prompt sizes
  .venv/bin/python <this> --live [--model M]   one call per week
"""
import argparse
import asyncio
import json
import pathlib
import sys
import time
from collections import Counter
from datetime import date, datetime, timedelta

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[4]
DATA = HERE.parent / "2026-12-13_nebula_cluster" / "inputs"
PRICES = {"gpt-6-luna": (0.10, 0.50), "anthropic/claude-haiku-5-5": (0.10, 0.50), "gpt-6.1-terra": (1.0, 5.0), "gemini/gemini-4-hydrogen": (1.50, 7.50)}
PROMPTS = {"v1": "constellation_find_prompt_v1.txt", "v2": "constellation_find_prompt_v2.txt", "v3": "constellation_find_prompt_v3.txt", "v4": "constellation_find_prompt_v4.txt"}
# v2: hand-made answer key for "action stars" (Claude, 2026-12-13; see ground_truth_persona.md). AMBIG is not scored.
ACTION_TRUE = {"S10", "S15", "S25", "S43", "S50", "S62", "S69", "S03", "S08", "S13", "S16", "S17", "S23", "S34", "S40", "S47",
               "S52", "S59", "S71", "S01", "S04", "S24", "S35", "S48", "S60", "S55", "S58", "S70"}
AMBIG = {"S20", "S07", "S30", "S56", "S65", "S29"}
MIN_STARS, MAX_STARS, MIN_SCENES, MIN_DAYS, MIN_SPAN_DAYS, MAX_OUT = 5, 12, 3, 3, 21, 4000
IDS = {"type": "array", "items": {"type": "string"}}
SCHEMA = {"type": "object", "additionalProperties": False, "required": ["notes", "joins", "births"], "properties": {
    "notes": {"type": "string"},
    "joins": {"type": "array", "items": {"type": "object", "additionalProperties": False, "required": ["star", "constellation"],
              "properties": {"star": {"type": "string"}, "constellation": {"type": "string"}}}},
    "births": {"type": "array", "items": {"type": "object", "additionalProperties": False,
               "required": ["theme", "kind", "center", "scenes", "members", "main_star", "turn"],
               "properties": {"theme": {"type": "string"}, "kind": {"type": "string", "enum": ["why", "how"]},
                              "center": {"type": "string", "enum": ["love_of_thing", "function"]},
                              "scenes": {"type": "array", "items": {"type": "string"}}, "members": IDS, "main_star": {"type": "string"}, "turn": IDS}}}}}


SCHEMA_V2 = {"type": "object", "additionalProperties": False, "required": ["notes", "action_stars", "joins", "births"], "properties": {
    "notes": {"type": "string"}, "action_stars": IDS,
    "joins": SCHEMA["properties"]["joins"],
    "births": {"type": "array", "items": {"type": "object", "additionalProperties": False,
               "required": ["sentence", "shape", "shape_reason", "kind", "center", "scenes", "members", "main_star", "turn"],
               "properties": {"sentence": {"type": "string"}, "shape": {"type": "string"}, "shape_reason": {"type": "string"},
                              "kind": {"type": "string", "enum": ["why", "how"]},
                              "center": {"type": "string", "enum": ["love_of_thing", "function"]},
                              "scenes": {"type": "array", "items": {"type": "string"}}, "members": IDS, "main_star": {"type": "string"}, "turn": IDS}}}}}


def line(s):
    kids = "\n".join(f"    - {k.split(':', 2)[0]} ({k.split(':', 2)[1]}): {k.split(':', 2)[2]}" for k in s["kids"])
    return f"  {s['h']} | {s['day']} | {s['title']} — {s['desc']}\n{kids}"


def label(s):
    return f"{s['h']}[{s['theme'] or '-'}]{s['title']}"


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--live", action="store_true"); ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--model", default="gpt-6-luna"); ap.add_argument("--prompt", default="v1", choices=list(PROMPTS))
    ap.add_argument("--user", default="persona"); ap.add_argument("--tag", default="")
    ap.add_argument("--nebulae", help="a step_*.json from ../2026-12-13_nebula_cluster/results to pass as NEBULAE (v2)")
    ap.add_argument("--preview", action="store_true", help="append prompts/constellation_find_preview_addon_v1.txt, one call with all stars, up to 2 births")
    ap.add_argument("--min-span-days", type=int, default=None, help="preview only: relax the birth gate on span (production: 21)")
    a = ap.parse_args()
    global SCHEMA, MIN_SPAN_DAYS, MIN_SCENES
    MIN_SPAN_DAYS = MIN_SPAN_DAYS if a.min_span_days is None else a.min_span_days
    if a.prompt in ("v2", "v3", "v4"):
        SCHEMA = SCHEMA_V2
    if a.prompt in ("v3", "v4") and a.min_span_days is None:
        MIN_SPAN_DAYS = 7  # v3 (2026-12-14): 7 days instead of 21
    if a.prompt == "v4":
        MIN_SCENES = 1  # v4 (2026-12-14): one thing that is part of who they are may fill a constellation
    neb = json.loads(pathlib.Path(a.nebulae).read_text(encoding="utf-8"))["nebulae"] if a.nebulae else []
    action_seen = {}
    system = (HERE / "prompts" / PROMPTS[a.prompt]).read_text(encoding="utf-8")
    if a.preview:
        system += (HERE / "prompts" / "constellation_find_preview_addon_v1.txt").read_text(encoding="utf-8")
    if a.prompt == "v2" and MIN_SPAN_DAYS < 21:  # preview: drop the span rule from the prompt too
        assert "on at least 3 different days spanning at least 3 weeks" in system
        system = system.replace("on at least 3 different days spanning at least 3 weeks", "on at least 3 different days")
    data = json.loads((DATA / f"{a.user}.json").read_text(encoding="utf-8"))
    chat = sorted([s for s in data["stars"] if s["source"] == "chat"], key=lambda s: (s["day"], s["id"]))
    lectures = {s["lecture"]: s for s in data["stars"] if s["source"] == "lecture"}
    for k, s in enumerate(chat):
        s["h"] = f"S{k + 1:02d}"
    by = {s["h"]: s for s in chat}
    first = date.fromisoformat(chat[0]["day"]); last = date.fromisoformat(chat[-1]["day"])
    ends, d = [], first + timedelta(days=6 - first.weekday())  # Sundays
    while d < last:
        ends.append(d); d += timedelta(days=7)
    ends.append(last)
    if a.preview:
        ends = [last]
    pin, pout = PRICES[a.model]
    if a.live:
        sys.path.insert(0, str(ROOT / "lefture_backend"))
        from dotenv import load_dotenv
        load_dotenv(ROOT / "lefture_backend" / ".env")
        from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM
    import jsonschema

    cons, total, L, recs = [], 0.0, [], []
    for k, end in enumerate(ends, 1):
        placed = {i for c in cons for i in c["members"]}
        free = [s for s in chat if date.fromisoformat(s["day"]) <= end and s["h"] not in placed]
        p = []
        if a.prompt in ("v2", "v3", "v4"):
            nv = [n for n in neb if n.get("born_step_end", n["born"]) <= str(end)]
            p += ["NEBULAE:" + ("" if nv else " (none yet)")] + [f"- {n['name']}: {n['summary']}" for n in nv] + [""]
        p += ["CONSTELLATIONS:" + ("" if cons else " (none yet)")]
        for c in cons:
            p += [f"{c['id']} | {c.get('sentence', c.get('theme'))}" + (f" | shape: {c['shape']}" if "shape" in c else "") + " | stars:"] + [line(by[i]) for i in c["members"]]
        p += ["", "STARS:"] + [line(s) for s in free]
        user = "\n".join(p) + "\n"
        head = f"week {k} (to {end}): free stars {len(free)}, constellations {len(cons)}, est. in ~{int((len(system) + len(user)) / 1.6)} tokens"
        print(head)
        log, r, secs = [], None, 0
        if not a.live:
            out = {"notes": "x", "joins": [], "births": []}
            if a.prompt in ("v2", "v3", "v4"):
                out["action_stars"] = []
            jsonschema.validate(out, SCHEMA)
        else:
            async def call():
                billing = BillingEngine(task_type="constellation_find_test")
                t0 = time.perf_counter()
                r = await UnifiedLLM(billing).generate(
                    a.model, [Message(role="system", content=system), Message(role="user", content=user)],
                    LLMOptions(output_type="json", json_schema=SCHEMA, temperature=0.0, max_tokens=MAX_OUT, reasoning_effort="low"))
                return r, round(time.perf_counter() - t0, 2), sum(x.cost_usd for x in billing.records)
            r, secs, billed = asyncio.run(call())
            out = r.output_json
            cost = max(r.input_tokens * pin / 1e6 + r.output_tokens * pout / 1e6, billed or 0); total += cost
            try:
                jsonschema.validate(out, SCHEMA)
            except Exception as e:
                log.append(f"schema invalid: {str(e)[:200]}"); out = {"notes": "", "action_stars": [], "joins": [], "births": []}
            print(f"  {secs}s in {r.input_tokens} out {r.output_tokens} ${cost:.6f}")
        free_ids = {s["h"] for s in free}
        for s in free:  # the latest judgement of each star wins
            action_seen[s["h"]] = s["h"] in set(out.get("action_stars", []))
        ids = {c["id"]: c for c in cons}
        added = Counter()
        for j in out["joins"]:
            if j["star"] in free_ids and j["constellation"] in ids:
                ids[j["constellation"]]["members"].append(j["star"]); free_ids.discard(j["star"]); added[j["constellation"]] += 1
            else:
                log.append(f"join ignored: {j}")
        for n, b in enumerate(out["births"]):
            m = [i for i in dict.fromkeys(b["members"]) if i in free_ids]
            days = sorted({by[i]["day"] for i in m})
            span = (date.fromisoformat(days[-1]) - date.fromisoformat(days[0])).days if days else 0
            why = []
            if n > (1 if a.preview else 0): why.append("too many births")
            if not MIN_STARS <= len(m) <= MAX_STARS: why.append(f"{len(m)} stars")
            if len(set(b["scenes"])) < MIN_SCENES: why.append(f"{len(set(b['scenes']))} scenes")
            if len(days) < MIN_DAYS or span < MIN_SPAN_DAYS: why.append(f"{len(days)} days, span {span}")
            if b["main_star"] not in m: why.append("main star not a member")
            if why:
                log.append(f"birth rejected ({', '.join(why)}): {b.get('sentence', b.get('theme'))}"); continue
            c = {"id": f"K{len(cons) + 1}", "born": str(end), **b, "members": m}
            cons.append(c); ids[c["id"]] = c; free_ids -= set(m)
        L += ["", f"## {head}" + (f" — {secs}s, in {r.input_tokens} / out {r.output_tokens}" if r else ""), f"notes: {out['notes']}"]
        for c in cons:
            if c["born"] == str(end):
                L += [f"- **誕生 {c['id']}**（{c['kind']}・{c['center']}）: {c.get('sentence', c.get('theme'))}"] + ([f"  - 形: {c['shape']}座 — {c['shape_reason']}"] if "shape" in c else []) + [f"  - 場面: {c['scenes']}", f"  - 主星: {label(by[c['main_star']])}、turn: {c['turn']}",
                      "  - 星: " + "、".join(label(by[i]) for i in c["members"])]
            elif added[c["id"]]:
                L.append(f"- 追加 {c['id']} +{added[c['id']]}: " + "、".join(label(by[i]) for i in c["members"][-added[c['id']]:]))
        L += [f"- log: {x}" for x in log]
        recs.append({"week": k, "end": str(end), "tokens": {"in": r.input_tokens, "out": r.output_tokens} if r else None, "log": log, "output_raw": out})
    summary = ["", "## 最後の状態"]
    for c in cons:
        stuck = []
        for i in c["members"]:
            lk = by[i].get("context_lecture")
            if lk and lk in lectures and lectures[lk]["title"] not in stuck:
                stuck.append(lectures[lk]["title"])
        cap = len(c["members"]) // 2  # lecture stars <= 1/3 of the whole  ->  <= half of the chat stars
        summary += [f"### {c['id']}（誕生 {c['born']}、{c['kind']}・{c['center']}、星 {len(c['members'])}、テーマ {dict(Counter(by[i]['theme'] or '-' for i in c['members']))}）",
                    c.get("sentence", c.get("theme")) + (f"（{c['shape']}座: {c['shape_reason']}）" if "shape" in c else ""), f"主星: {label(by[c['main_star']])}", f"刺さった講義（上限 {cap}）: {stuck[:cap]}"]
    if a.prompt in ("v2", "v3", "v4") and a.live and a.user == "persona":  # the answer key is for the persona only
        scored = [i for i in by if i not in AMBIG]
        pred = {i for i in scored if action_seen.get(i)}
        tp = len(pred & ACTION_TRUE); fp = sorted(pred - ACTION_TRUE); fn = sorted(ACTION_TRUE - pred)
        summary += ["", f"## 行動の星の判定（各星の最後の判定、あいまい {len(AMBIG)}個は除く）",
                    f"正解 {len(ACTION_TRUE)}、判定 {len(pred)}、一致 {tp}（適合率 {tp / max(len(pred), 1):.2f}、再現率 {tp / len(ACTION_TRUE):.2f}）",
                    "行動と判定したが正解では違う: " + "、".join(label(by[i]) for i in fp),
                    "行動なのに判定しなかった（星座に入った星は、入った後は判定されない）: " + "、".join(label(by[i]) for i in fn)]
    print("\n".join(summary))
    if not a.live:
        return
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S"); tag = a.model.split("/")[-1]
    base = HERE / "results" / f"{stamp}_find_{a.prompt}_{a.user}_{tag}{'_' + a.tag if a.tag else ''}"
    base.parent.mkdir(exist_ok=True)
    head = [f"# 星座を見つける {a.prompt} / {a.model} / {a.user}", "", f"1週間ごとに1回、{len(ends)}回、合計 ${total:.6f}。正解は ground_truth_persona.md。"]
    base.with_suffix(".md").write_text("\n".join(head + L + summary) + "\n", encoding="utf-8")
    base.with_suffix(".json").write_text(json.dumps({"model": a.model, "prompt": a.prompt, "cost_usd": round(total, 6), "weeks": recs, "constellations": cons, "action_seen": action_seen}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"total ${total:.6f} -> {base.name}.md")


if __name__ == "__main__":
    main()
