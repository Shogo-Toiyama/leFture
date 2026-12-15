"""Star placement only (2026-12-12): the art is fixed (drawn earlier by gpt-6.1-terra in run 9/10); a cheap model places
the stars and lines on it. Question: can a cheap model + a better prompt place stars as well as gemini-4-hydrogen did?

  .venv/bin/python <this> --dry-run          free: builds every prompt, validates the schema on a mock answer, renders it
  .venv/bin/python <this> --live --model M   one call per drawing (3 drawings). Cost is printed first.

Checks and rendering are imported from run.py, so the pass/fail rules are the same as in the drawing runs.
"""
import argparse
import asyncio
import json
import pathlib
import sys
import time
from datetime import datetime

HERE = pathlib.Path(__file__).resolve().parent
sys.argv_saved = sys.argv; sys.argv = [sys.argv[0]]
import run as R  # noqa: E402  (loads .env, schema helpers, checks, render)
sys.argv = sys.argv_saved
import jsonschema  # noqa: E402

PRICES = {"gpt-6-luna": (0.10, 0.50), "anthropic/claude-haiku-5-5": (0.10, 0.50)}  # $/M, checked 2026-12-12 (see results md)
MAX_OUT = 6000
CASES = [  # (name, motif, star count, art source = the Terra drawing)
    ("bicycle", "a bicycle", 9, "results/20261212_214638_live_bicycle_gpt-6.1-terra.json"),
    ("fox", "a fox", 7, "results/20261212_214945_live_fox_gpt-6.1-terra.json"),
    ("reader", "a person reading a book in an armchair", 10, "results/20261212_215018_live_reader_gpt-6.1-terra.json"),
]
# drawings by gpt-6-luna (run 5 / run 7) whose motifs have nothing to do with the three above: a check that the prompt generalises
EXTRA_CASES = [
    ("umbrella", "an open umbrella", 8, "results/20261212_213105_live_umbrella_gpt-6-luna.json"),
    ("kabuto", "a samurai helmet (kabuto)", 6, "results/20261212_213756_live_kabuto_gpt-6-luna.json"),
]
SCHEMA = {"type": "object", "properties": {
    "landmarks": {"type": "array", "items": {"type": "object", "properties": {"name": {"type": "string"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["name", "x", "y"]}},
    "points": R.SCHEMA["properties"]["points"],
    "lines": R.SCHEMA["properties"]["lines"],
}, "required": ["landmarks", "points", "lines"]}
# v2 (2026-12-13, "real constellation" guideline): each star is named, each line names the part it stands for
SCHEMA_V2 = {"type": "object", "properties": {
    "reading": {"type": "string"},
    "points": {"type": "array", "items": {"type": "object", "properties": {"n": {"type": "integer"}, "name": {"type": "string"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["n", "name", "x", "y"]}},
    "lines": {"type": "array", "items": {"type": "object", "properties": {"a": {"type": "integer"}, "b": {"type": "integer"}, "part": {"type": "string"}}, "required": ["a", "b", "part"]}},
}, "required": ["reading", "points", "lines"]}
# v3 (2026-12-13): frame first, then features; examples unrelated to the test drawings; a self-check without the drawing
SCHEMA_V3 = {**SCHEMA_V2, "properties": {**SCHEMA_V2["properties"], "check": {"type": "string"}}, "required": ["reading", "points", "lines", "check"]}
PROMPTS = {"v1": ("constellation_place_prompt.txt", SCHEMA), "v2": ("constellation_place_prompt_v2.txt", SCHEMA_V2), "v3": ("constellation_place_prompt_v3.txt", SCHEMA_V3), "v4": ("constellation_place_prompt_v4.txt", SCHEMA_V3), "v5": ("constellation_place_prompt_v5.txt", SCHEMA_V3), "v6": ("constellation_place_prompt_v6.txt", SCHEMA_V3), "v7": ("constellation_place_prompt_v7.txt", SCHEMA_V3)}
# v6 (2026-12-14, production rule set, plan 07): the minimum distance shrinks with the star count; crossings, angles,
# "on the art" and "covers the object" are no longer checked. Every rule that is checked is also stated in the prompt.
V6_MUST = ("numbering_ok", "one_point_per_star", "inside_square", "points_far_enough", "lines_valid_ids", "no_duplicate_lines",
           "line_count_ok", "one_connected_figure", "no_line_through_a_point")


def min_distance(count):
    return 100 if count <= 8 else 80 if count <= 12 else 60 if count <= 16 else 50


def violations(ans, count):
    """The rules of V6_MUST broken by a raw answer (the model's own numbers n), as sentences for the repair call."""
    import itertools, math
    md = min_distance(count); pts = {p["n"]: (p["x"], p["y"]) for p in ans["points"]}; L = [(l["a"], l["b"]) for l in ans["lines"]]; v = []
    if sorted(pts) != list(range(count)): v.append(f"The stars must be numbered 0 to {count - 1}, one each; you gave {sorted(pts)}.")
    for n, (x, y) in sorted(pts.items()):
        if not (40 <= x <= 960 and 40 <= y <= 960): v.append(f"Star {n} at ({x},{y}) is outside 40 to 960.")
    for (a, pa), (b, pb) in itertools.combinations(sorted(pts.items()), 2):
        d = math.dist(pa, pb)
        if d < md: v.append(f"Stars {a} and {b} are only {d:.0f} apart; every two stars must be at least {md} apart.")
    seen = set()
    for a, b in L:
        if a not in pts or b not in pts or a == b: v.append(f"Line {a}-{b} does not join two different stars."); continue
        k = frozenset((a, b))
        if k in seen: v.append(f"Line {a}-{b} is drawn twice.")
        seen.add(k)
        for n, p in pts.items():
            if n not in (a, b):
                d = R.dist_pt_seg(p, pts[a], pts[b])
                if d < 30: v.append(f"Line {a}-{b} passes {d:.0f} from star {n}; a line must stay at least 30 from every star it does not end at.")
    if not (count - 1 <= len(L) <= count + 4): v.append(f"There are {len(L)} lines; there must be {count - 1} to {count + 4}.")
    parent = {i: i for i in pts}
    def find(x):
        while parent[x] != x: x = parent[x]
        return x
    for a, b in L:
        if a in pts and b in pts: parent[find(a)] = find(b)
    groups = {}
    for i in pts: groups.setdefault(find(i), []).append(i)
    if len(groups) > 1: v.append("The figure is not one piece; these groups are not joined: " + "; ".join(str(sorted(g)) for g in groups.values()) + ".")
    return v


def checks_v6(out, ids):
    r = R.checks(out, ids, "s1")
    md = min_distance(len(ids)); r["min_distance_rule"] = md; r["points_far_enough"] = r["min_point_distance"] >= md
    r["all_machine_checks_pass"] = all(r[k] for k in V6_MUST)
    return r


def user_prompt(motif, count, raw, prompt="v5"):
    art = "\n".join(f'{k + 1} [{a["w"]}] {a["d"]}' for k, a in enumerate(raw["art"]))
    dots = " ".join(f'({d["x"]},{d["y"]})' for d in raw.get("dots", []))
    extra = f"MIN STAR DISTANCE: {min_distance(count)}\n" if prompt in ("v6", "v7") else ""
    return f"MOTIF: {motif}\nSTAR COUNT: {count}\n{extra}\nART:\n{art}\n\nDOTS: {dots}\n"


async def call(model, system, user, schema):
    from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM
    billing = BillingEngine(task_type="constellation_place_test")
    t0 = time.perf_counter()
    r = await UnifiedLLM(billing).generate(model, [Message(role="system", content=system), Message(role="user", content=user)],
                                           LLMOptions(output_type="json", json_schema=schema, temperature=0.0, max_tokens=MAX_OUT, reasoning_effort="low"))
    return r, round(time.perf_counter() - t0, 2)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--live", action="store_true"); ap.add_argument("--dry-run", action="store_true"); ap.add_argument("--model", default="gpt-6-luna"); ap.add_argument("--prompt", default="v1", choices=list(PROMPTS)); ap.add_argument("--cases", default="main", choices=["main", "extra", "all"]); ap.add_argument("--only", help="run just this case name")
    ap.add_argument("--art", help="custom case: a drawing json (path relative to this folder)"); ap.add_argument("--motif"); ap.add_argument("--count", type=int); ap.add_argument("--name", default="custom"); ap.add_argument("--prev", help="grow: an earlier place json whose stars and lines are kept"); ap.add_argument("--repair", help="v6: an earlier place json; its violations are sent back once")
    a = ap.parse_args()
    pfile, schema = PROMPTS[a.prompt]
    system = (HERE / "prompts" / pfile).read_text(encoding="utf-8")
    if a.repair: system += (HERE / "prompts" / "constellation_place_repair_addon_v1.txt").read_text(encoding="utf-8")
    prev = None
    if a.prev:
        system += (HERE / "prompts" / "constellation_place_grow_addon_v1.txt").read_text(encoding="utf-8")
        prev = json.loads((HERE / a.prev).read_text(encoding="utf-8"))["output_raw"]
    pin, pout = PRICES[a.model]; tag = a.model.split("/")[-1]; stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    total = 0.0
    cases = {"main": CASES, "extra": EXTRA_CASES, "all": CASES + EXTRA_CASES}[a.cases]
    cases = [c for c in cases if not a.only or c[0] == a.only]
    if a.art: cases = [(a.name, a.motif, a.count, a.art)]
    for name, motif, count, src in cases:
        raw_art = json.loads((HERE / src).read_text(encoding="utf-8"))["output_raw"]
        user = user_prompt(motif, count, raw_art, a.prompt)
        if prev:
            user += "\nPREVIOUS (" + str(len(prev["points"])) + " stars):\n" + "\n".join(f'{p["n"]} {p["name"]} ({p["x"]},{p["y"]})' for p in prev["points"]) + "\nPREVIOUS LINES: " + ", ".join(f'{l["a"]}-{l["b"]} {l["part"]}' for l in prev["lines"]) + "\n"
        ids = [f"s{k + 1}" for k in range(count)]
        if a.repair:
            old = json.loads((HERE / a.repair).read_text(encoding="utf-8"))["output_raw"]
            probs = violations(old, count)
            print("  problems:", *probs, sep="\n    ")
            user += ("\nYOUR PREVIOUS ANSWER:\n" + "\n".join(f'{p["n"]} {p["name"]} ({p["x"]},{p["y"]})' for p in old["points"])
                     + "\nLINES: " + ", ".join(f'{l["a"]}-{l["b"]} {l["part"]}' for l in old["lines"])
                     + "\n\nPROBLEMS:\n" + "\n".join(f"- {t}" for t in probs) + "\n")
        est = (len(system) + len(user)) / 2.6
        print(f"== {name}: est. input ~{int(est)} tokens; cost est ${est * pin / 1e6 + 500 * pout / 1e6:.5f} .. ${est * pin / 1e6 + 2500 * pout / 1e6:.5f}")
        if not a.live:
            if a.prompt == "v1":
                mock = {"landmarks": [{"name": "x", "x": p["x"], "y": p["y"]} for p in raw_art["points"]], "points": raw_art["points"], "lines": raw_art["lines"]}
            else:
                mock = {"reading": "x", "check": "x", "points": [{**p, "name": "x"} for p in raw_art["points"]], "lines": [{**l, "part": "x"} for l in raw_art["lines"]]}
            jsonschema.validate(mock, schema)
            out = R.assign({**raw_art, "points": mock["points"], "lines": mock["lines"]}, ids, "s1")
            c = checks_v6(out, ids) if a.prompt in ("v6", "v7") else R.checks(out, ids, "s1"); print("  min dist rule", min_distance(count), "|", user[:120].replace(chr(10), " / ")); print("  dry-run (Terra's own stars) all_machine_checks_pass:", c["all_machine_checks_pass"])
            continue
        r, secs = asyncio.run(call(a.model, system, user, schema))
        cost = round(r.input_tokens * pin / 1e6 + r.output_tokens * pout / 1e6, 6); total += cost
        res, out = {}, None
        try:
            jsonschema.validate(r.output_json, schema)
            out = R.assign({**raw_art, "points": [{k: p[k] for k in ("n", "x", "y")} for p in r.output_json["points"]], "lines": [{k: l[k] for k in ("a", "b")} for l in r.output_json["lines"]]}, ids, "s1")
            res = checks_v6(out, ids) if a.prompt in ("v6", "v7") else R.checks(out, ids, "s1")
            if prev:
                newp = {p["n"]: p for p in r.output_json["points"]}
                res["prev_moved"] = {p["n"]: round(((newp[p["n"]]["x"] - p["x"]) ** 2 + (newp[p["n"]]["y"] - p["y"]) ** 2) ** 0.5, 1) if p["n"] in newp else None for p in prev["points"]}
                kept = {(min(l["a"], l["b"]), max(l["a"], l["b"])) for l in r.output_json["lines"]}
                res["prev_lines_kept"] = sum((min(l["a"], l["b"]), max(l["a"], l["b"])) in kept for l in prev["lines"]); res["prev_lines"] = len(prev["lines"])
        except Exception as e:
            res = {"schema_valid": False, "error": str(e)[:300]}
        rec = {"repair_of": a.repair, "model": a.model, "prompt": a.prompt, "reasoning": "low", "art_from": src, "latency_s": secs, "tokens": {"in": r.input_tokens, "out": r.output_tokens},
               "cost_usd": cost, "finish": r.finish_reason, "checks": res, "output_raw": r.output_json}
        base = HERE / "results" / f"{stamp}_place{'' if a.prompt == 'v1' else '_' + a.prompt}{'_grow' if prev else ''}{'_repair' if a.repair else ''}_{name}_{tag}"
        base.with_suffix(".json").write_text(json.dumps(rec, ensure_ascii=False, indent=1), encoding="utf-8")
        if out:
            R.render(out, ids, "s1", base.with_suffix(".png"))
            R.render({**out, "art": [], "dots": []}, ids, "s1", base.parent / (base.name + "_stars_only.png"))
        fails = [k for k, v in res.items() if v is False]
        print(f"  {secs}s in {r.input_tokens} out {r.output_tokens} ${cost} fails {fails}")
        if prev: print("  prev_moved", res.get("prev_moved"), "lines kept", res.get("prev_lines_kept"), "/", res.get("prev_lines"))
    if a.live: print(f"total ${total:.6f}")


if __name__ == "__main__":
    main()
