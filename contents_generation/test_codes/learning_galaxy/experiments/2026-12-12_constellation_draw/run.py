"""LLM test for constellation drawing (plan 06 section 7-4): motif + star count -> art, numbered points, lines.

Run 4 redesign (2026-12-12): the LLM no longer sees theme, core or star ids/titles; code assigns stars to the numbered points
(core -> the topmost point). Square canvas, free stroke widths / dash / fill, a list of realism elements instead of steps.

One question: can the LLM draw a figure that passes the mechanical checks and looks like the motif?
Case: the developer's own hand-made 傘座 (umbrella) group: 8 member stars, theme and core star decided earlier.

  .venv/bin/python <this> --dry-run     free: builds the prompt, validates the schema, runs the checks and the
                                         renderer on a hand-made mock answer. No API call.
  .venv/bin/python <this> --live        ONE call (Haiku 5.5, reasoning low). Cost is printed first.

The LLM returns, in this order: a drawing plan, a detailed neon illustration (SVG path strokes + dots, like the reference
experiments/2026-11-21_constellation_svg), one point per star placed on the illustration, and the constellation lines.
"""
import argparse
import asyncio
import itertools
import json
import math
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time
from datetime import datetime

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "lefture_backend"))
from dotenv import load_dotenv  # noqa: E402

load_dotenv(ROOT / "lefture_backend" / ".env")
import jsonschema  # noqa: E402

MODEL, EFFORT, MAX_OUT = "anthropic/claude-haiku-5-5", "low", 10000
PRICE_IN, PRICE_OUT = 0.10e-6, 0.50e-6  # gpt-6-luna has the same price (developers.openai.com pricing via search, 2026-12-12); $/token; Haiku 5.5, checked on platform.claude.com/docs/en/about-claude/pricing (2026-12-12)
DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"
CASE = {
    "motif": "an open umbrella",
    "theme": "Taking the burden of the people who use something on oneself, out of their sight, so that they can put their strength into what they really want to focus on.",
    "core_title": "作る意味とTCPの重なり",
    "titles": ["作る意味とTCPの重なり", "ユーザー体験を第一に", "動画検索アプリを作った", "ネットワークへの見方の変化",
               "新しい仕組みの広まり方", "TCPの信頼性・接続管理と高速通信",
               "Network Architecture: Layering, Abstractions, and TCP", "Context, Design, and User-Centered Interaction"],
}
WIDTHS = ["bold", "medium", "thin"]
XY = {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}}, "required": ["x", "y"]}
SCHEMA = {"type": "object", "properties": {
    "drawing_plan": {"type": "string"},
    "art": {"type": "array", "items": {"type": "object", "properties": {"d": {"type": "string"}, "w": {"type": "string", "enum": WIDTHS}, "dash": {"type": "boolean"}, "fill": {"type": "boolean"}}, "required": ["d", "w", "dash", "fill"]}},
    "dots": {"type": "array", "items": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "r": {"type": "number"}}, "required": ["x", "y", "r"]}},
    "points": {"type": "array", "items": {"type": "object", "properties": {"n": {"type": "integer"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["n", "x", "y"]}},
    "lines": {"type": "array", "items": {"type": "object", "properties": {"a": {"type": "integer"}, "b": {"type": "integer"}}, "required": ["a", "b"]}},
}, "required": ["drawing_plan", "art", "dots", "points", "lines"]}
# draw+place v1 (2026-12-15): Terra draws and places in one call with the place v6 guidelines and rules
SCHEMA_DP = {"type": "object", "properties": {**SCHEMA["properties"], "reading": {"type": "string"}, "check": {"type": "string"},
    "points": {"type": "array", "items": {"type": "object", "properties": {"n": {"type": "integer"}, "name": {"type": "string"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["n", "name", "x", "y"]}},
    "lines": {"type": "array", "items": {"type": "object", "properties": {"a": {"type": "integer"}, "b": {"type": "integer"}, "part": {"type": "string"}}, "required": ["a", "b", "part"]}},
}, "required": ["drawing_plan", "art", "dots", "reading", "points", "lines", "check"]}
DRAWPLACE = False
DRAWPLACE_FILE = "constellation_draw_place_prompt_v2.txt"  # v2 (2026-12-15): one star is set aside for the main feature


def load_members() -> list[dict]:
    cache = HERE / "inputs" / "members.json"
    if cache.exists():
        return json.loads(cache.read_text(encoding="utf-8"))
    from supabase import create_client
    c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])  # read-only query, no LLM
    rows = c.table("galaxy_stars").select("id,title,description,source").eq("user_id", DEV).is_("deleted_at", "null").in_("title", CASE["titles"]).execute().data
    by = {}
    for r in rows:
        by.setdefault(r["title"], r)
    members = [{"id": by[t]["id"], "title": t, "description": by[t]["description"], "source": by[t]["source"]} for t in CASE["titles"] if t in by]
    cache.write_text(json.dumps(members, ensure_ascii=False, indent=1), encoding="utf-8")
    return members


def build_prompts(members):
    example = (HERE / "prompts" / ("example_format_v2.json" if DRAWPLACE else "example_format.json")).read_text(encoding="utf-8").strip()
    system = (HERE / "prompts" / (DRAWPLACE_FILE if DRAWPLACE else "constellation_draw_prompt.txt")).read_text(encoding="utf-8").replace("${EXAMPLE}", example)
    core = next(m for m in members if m["title"] == CASE["core_title"])
    user = (HERE / "prompts" / "constellation_draw_input.txt").read_text(encoding="utf-8")
    for k, v in {"MOTIF": CASE["motif"], "COUNT": str(len(members))}.items():
        user = user.replace("${" + k + "}", v)
    if DRAWPLACE:
        from place import min_distance
        user += f"MIN STAR DISTANCE: {min_distance(len(members))}\n"
    return system, user, core["id"]


def seg_cross(p1, p2, p3, p4):
    def o(a, b, c): return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    return o(p1, p2, p3) * o(p1, p2, p4) < 0 and o(p3, p4, p1) * o(p3, p4, p2) < 0




def arc_points(p0, rx, ry, phi, fa, fs, p1, n=16):
    """SVG elliptical arc (endpoint form) sampled into points (W3C implementation notes, F.6.5)."""
    rx, ry = abs(rx), abs(ry)
    if rx == 0 or ry == 0 or p0 == p1: return [p1]
    ph = math.radians(phi); c, s = math.cos(ph), math.sin(ph)
    dx, dy = (p0[0] - p1[0]) / 2, (p0[1] - p1[1]) / 2
    x1, y1 = c * dx + s * dy, -s * dx + c * dy
    lam = x1 * x1 / (rx * rx) + y1 * y1 / (ry * ry)
    if lam > 1: rx *= math.sqrt(lam); ry *= math.sqrt(lam)
    num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
    den = rx * rx * y1 * y1 + ry * ry * x1 * x1
    co = math.sqrt(max(0, num / den)) * (-1 if fa == fs else 1)
    cxp, cyp = co * rx * y1 / ry, -co * ry * x1 / rx
    cx = c * cxp - s * cyp + (p0[0] + p1[0]) / 2; cy = s * cxp + c * cyp + (p0[1] + p1[1]) / 2
    ang = lambda ux, uy, vx, vy: math.atan2(ux * vy - uy * vx, ux * vx + uy * vy)
    th1 = ang(1, 0, (x1 - cxp) / rx, (y1 - cyp) / ry)
    dth = ang((x1 - cxp) / rx, (y1 - cyp) / ry, (-x1 - cxp) / rx, (-y1 - cyp) / ry)
    if not fs and dth > 0: dth -= 2 * math.pi
    if fs and dth < 0: dth += 2 * math.pi
    pts = []
    for k in range(1, n + 1):
        a = th1 + dth * k / n
        pts.append((c * rx * math.cos(a) - s * ry * math.sin(a) + cx, s * rx * math.cos(a) + c * ry * math.sin(a) + cy))
    return pts

def art_polylines(art):
    """Approximate each stroke as a polyline (curves and arcs sampled) to measure how far a star is from the drawing."""
    polys = []
    for a in art:
        toks = re.findall(r"[MLHVCQAZ]|-?\d+\.?\d*(?:[eE][-+]?\d+)?", a["d"])
        i, cur, start, pl, cmd = 0, (0.0, 0.0), (0.0, 0.0), [], None
        def nums(n):
            nonlocal i
            v = [float(x) for x in toks[i:i + n]]; i += n; return v
        while i < len(toks):
            if toks[i] in "MLHVCQAZ": cmd = toks[i]; i += 1
            if cmd == "Z": pl.append(start); cur = start; continue
            try:
                if cmd in "ML": x, y = nums(2); cur = (x, y); start = cur if cmd == "M" else start; pl.append(cur)
                elif cmd == "H": (x,) = nums(1); cur = (x, cur[1]); pl.append(cur)
                elif cmd == "V": (y,) = nums(1); cur = (cur[0], y); pl.append(cur)
                elif cmd == "C":
                    x1, y1, x2, y2, x, y = nums(6)
                    for k in range(1, 13):
                        u = k / 12; b = ((1 - u) ** 3, 3 * u * (1 - u) ** 2, 3 * u * u * (1 - u), u ** 3)
                        pl.append((b[0] * cur[0] + b[1] * x1 + b[2] * x2 + b[3] * x, b[0] * cur[1] + b[1] * y1 + b[2] * y2 + b[3] * y))
                    cur = (x, y)
                elif cmd == "Q":
                    x1, y1, x, y = nums(4)
                    for k in range(1, 9):
                        u = k / 8; b = ((1 - u) ** 2, 2 * u * (1 - u), u * u)
                        pl.append((b[0] * cur[0] + b[1] * x1 + b[2] * x, b[0] * cur[1] + b[1] * y1 + b[2] * y))
                    cur = (x, y)
                elif cmd == "A":
                    v = nums(7); pl.extend(arc_points(cur, v[0], v[1], v[2], int(v[3]), int(v[4]), (v[5], v[6]))); cur = (v[5], v[6])
                else: break
            except ValueError:
                break
            if cmd == "M": cmd = "L"
        if pl: polys.append(pl)
    return polys


def dist_pt_seg(p, a, b):
    ax, ay = a; bx, by = b; dx, dy = bx - ax, by - ay
    L = dx * dx + dy * dy
    u = 0 if L == 0 else max(0, min(1, ((p[0] - ax) * dx + (p[1] - ay) * dy) / L))
    return math.dist(p, (ax + u * dx, ay + u * dy))


def angle_between(o, a, b):
    v1 = (a[0] - o[0], a[1] - o[1]); v2 = (b[0] - o[0], b[1] - o[1])
    n = math.hypot(*v1) * math.hypot(*v2)
    return 180.0 if n == 0 else math.degrees(math.acos(max(-1, min(1, (v1[0] * v2[0] + v1[1] * v2[1]) / n))))

PATH_OK = re.compile(r"^[MLHVCQAZmlhvcqaz0-9eE+\-., ]+$")


def assign(raw, ids, core_id):
    """Numbered LLM answer -> id-based figure. Core star -> topmost point; the others in member order. Bad numbers stay visible as '?n'."""
    pts = sorted(raw["points"], key=lambda p: (p["y"], p["x"]))
    others = iter([i for i in ids if i != core_id])
    m = {}
    for k, p in enumerate(pts):
        m[p["n"]] = core_id if k == 0 else next(others, f"?{p['n']}")
    out = {**raw, "points": [{"id": m[p["n"]], "x": p["x"], "y": p["y"]} for p in raw["points"]],
           "lines": [{"a": m.get(l["a"], f"?{l['a']}"), "b": m.get(l["b"], f"?{l['b']}")} for l in raw["lines"]]}
    out["numbering_ok"] = sorted(p["n"] for p in raw["points"]) == list(range(len(ids)))
    return out


def checks(out, ids, core_id) -> dict:
    """Mechanical pass/fail. Written before the call (PLAN.md)."""
    r = {}
    r["schema_valid"] = True  # the raw answer is validated against SCHEMA before assign()
    # --- art
    art = out["art"]
    r["art_strokes"] = len(art); r["art_stroke_count_ok"] = 25 <= len(art) <= 70
    r["art_widths_used"] = {w: sum(a["w"] == w for a in art) for w in WIDTHS}; r["art_dashed"] = sum(a["dash"] for a in art); r["art_filled"] = sum(a["fill"] for a in art)
    r["dots"] = len(out["dots"]); r["dots_ok"] = len(out["dots"]) <= 16
    nums = []
    syntax = True
    for a in art:
        d = a["d"]
        syntax &= bool(PATH_OK.match(d)) and d.strip()[:1] in "Mm"
        nums += [float(t) for t in re.findall(r"-?\d+\.?\d*(?:[eE][-+]?\d+)?", d)]
    r["art_path_syntax_ok"] = bool(syntax)
    r["art_inside_canvas"] = all(-100 <= n <= 1100 for n in nums)
    r["numbering_ok"] = out.get("numbering_ok", True)
    r["art_commands_total"] = sum(len(re.findall(r"[MLHVCQAZ]", a["d"])) for a in art)
    # --- stars
    pts = {p["id"]: (p["x"], p["y"]) for p in out["points"]}
    got = [p["id"] for p in out["points"]]
    r["one_point_per_star"] = sorted(got) == sorted(ids)
    r["inside_square"] = all(40 <= x <= 960 and 40 <= y <= 960 for x, y in pts.values())
    md = min((math.dist(a, b) for a, b in itertools.combinations(pts.values(), 2)), default=9999)
    r["min_point_distance"] = round(md, 1); r["points_far_enough"] = md >= 100
    L = [(l["a"], l["b"]) for l in out["lines"]]
    r["lines_valid_ids"] = all(a in pts and b in pts and a != b for a, b in L)
    r["no_duplicate_lines"] = len({frozenset(l) for l in L}) == len(L)
    r["line_count"] = len(L); r["line_count_ok"] = len(ids) - 1 <= len(L) <= len(ids) + 4
    parent = {i: i for i in pts}
    def find(x):
        while parent[x] != x: parent[x] = parent[parent[x]]; x = parent[x]
        return x
    for a, b in L:
        if a in pts and b in pts: parent[find(a)] = find(b)
    r["one_connected_figure"] = len({find(i) for i in pts}) == 1
    crossings = 0
    for (a, b), (c, d) in itertools.combinations(L, 2):
        if len({a, b, c, d}) == 4 and all(k in pts for k in (a, b, c, d)) and seg_cross(pts[a], pts[b], pts[c], pts[d]): crossings += 1
    r["line_crossings"] = crossings; r["no_crossings"] = crossings == 0
    # lines must trace paths, not fan out (run 2: star 4 sat 12 units from the way 1 -> 2, and both 1-4 and 1-2 were drawn)
    thru = 0
    for a, b in L:
        if a in pts and b in pts:
            thru += sum(1 for k, p in pts.items() if k not in (a, b) and dist_pt_seg(p, pts[a], pts[b]) < 30)
    r["points_near_other_lines"] = thru; r["no_line_through_a_point"] = thru == 0
    narrow = 0
    for (a, b), (c, d) in itertools.combinations(L, 2):
        sh = {a, b} & {c, d}
        if len(sh) == 1 and all(k in pts for k in (a, b, c, d)):
            o = next(iter(sh)); u = (b if a == o else a); v = (d if c == o else c)
            if angle_between(pts[o], pts[u], pts[v]) < 30: narrow += 1
    r["narrow_angle_pairs"] = narrow; r["no_narrow_angles"] = narrow == 0
    # each star on the drawing (informational distance + check at 10 units)
    polys = art_polylines(art)
    far = {}
    for k, p in pts.items():
        dmin = min((dist_pt_seg(p, pl[j], pl[j + 1]) for pl in polys for j in range(len(pl) - 1)), default=9999)
        far[k[:8]] = round(dmin, 1)
    xs = [q[0] for pl in polys for q in pl]; ys = [q[1] for pl in polys for q in pl]
    if xs and pts:
        px = [q[0] for q in pts.values()]; py = [q[1] for q in pts.values()]
        cw = (max(px) - min(px)) / max(1, max(xs) - min(xs)); ch = (max(py) - min(py)) / max(1, max(ys) - min(ys))
        r["star_cover_w_h"] = [round(cw, 2), round(ch, 2)]; r["stars_cover_object"] = cw >= 0.6 and ch >= 0.6
    else:
        r["stars_cover_object"] = False
    r["star_to_art_distance"] = far; r["max_star_to_art_distance"] = max(far.values(), default=9999); r["stars_on_art"] = r["max_star_to_art_distance"] <= 10
    r["looks_like_the_motif_and_as_rich_as_the_reference"] = "human (look at the picture)"
    must = ("numbering_ok", "art_stroke_count_ok", "art_path_syntax_ok", "art_inside_canvas", "dots_ok", "one_point_per_star", "inside_square", "points_far_enough",
            "lines_valid_ids", "no_duplicate_lines", "line_count_ok", "one_connected_figure", "no_crossings", "no_line_through_a_point", "no_narrow_angles", "stars_on_art", "stars_cover_object")
    r["all_machine_checks_pass"] = all(r[k] for k in must)
    return r


HTML = """<!doctype html><meta charset=utf-8><body style="margin:0;background:#070a14">
<svg viewBox="0 0 1000 1000" width="1000" height="1000" style="background:radial-gradient(circle at 50% 50%,rgba(14,165,233,.12),transparent 65%)">
<style>path{fill:none}.g{stroke:#38bdf8;filter:blur(6px);opacity:.5;stroke-width:4.5}.bold{stroke:#f0f9ff;stroke-width:1.8;opacity:.92}
.medium{stroke:#bae6fd;stroke-width:1.2;opacity:.75}.thin{stroke:#7dd3fc;stroke-width:.8;opacity:.65}.dash{stroke-dasharray:6 5}.fill{fill:rgba(56,189,248,.10)}
.eg{stroke:#0284c7;stroke-width:6;opacity:.45;filter:blur(4px)}.ec{stroke:#7dd3fc;stroke-width:2.2;stroke-linecap:round}
text{font:700 13px sans-serif;fill:#e0f2fe}</style>
<defs><radialGradient id=h><stop offset=0 stop-color=#fff /><stop offset=.35 stop-color=#38bdf8 stop-opacity=.85 /><stop offset=1 stop-color=#0284c7 stop-opacity=0 /></radialGradient>
<radialGradient id=hg><stop offset=0 stop-color=#fff /><stop offset=.4 stop-color=#fbbf24 stop-opacity=.85 /><stop offset=1 stop-color=#d97706 stop-opacity=0 /></radialGradient></defs>
%BODY%</svg>"""


def render(out, ids, core_id, path):
    """The reference look (2026-11-21_constellation_svg): neon art, glowing lines, haloed stars numbered in member order (no personal text)."""
    body = []
    for a in out.get("art", []):
        if a["w"] == "bold": body.append(f'<path d="{a["d"]}" class="g"/>')
        body.append(f'<path d="{a["d"]}" class="{a["w"]}{" dash" if a["dash"] else ""}{" fill" if a["fill"] else ""}"/>')
    for d in out.get("dots", []): body.append(f'<circle cx="{d["x"]}" cy="{d["y"]}" r="{d["r"]}" fill="#38bdf8" opacity=".8"/>')
    pts = {p["id"]: (p["x"], p["y"]) for p in out.get("points", [])}
    for l in out.get("lines", []):
        if l["a"] in pts and l["b"] in pts:
            (x1, y1), (x2, y2) = pts[l["a"]], pts[l["b"]]
            body.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" class="eg"/><line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" class="ec"/>')
    for i, (x, y) in pts.items():
        core = i == core_id; n = (ids.index(i) + 1) if i in ids else "?"
        body.append(f'<circle cx="{x}" cy="{y}" r="{22 if core else 16}" fill="url(#{"hg" if core else "h"})"/><circle cx="{x}" cy="{y}" r="{8 if core else 6}" fill="#fff"/>'
                    f'<text x="{x + 12}" y="{y - 10}">{n}{"*" if core else ""}</text>')
    html = path.with_suffix(".html"); html.write_text(HTML.replace("%BODY%", "\n".join(body)), encoding="utf-8")
    prof = tempfile.mkdtemp(prefix="constellation_render_")
    try:  # one-shot headless screenshot; the process ends by itself
        subprocess.run(["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "--headless=new", "--disable-gpu", "--window-size=1000,1000",
                        f"--screenshot={path}", f"--user-data-dir={prof}", f"file://{html}"], timeout=60, capture_output=True)
    finally:
        shutil.rmtree(prof, ignore_errors=True)
    html.unlink(missing_ok=True)


def mock_answer(ids, core_id):
    """Dry-run only: the hand-drawn umbrella sample (results/hand_sample_umbrella.json) converted to the numbered format."""
    h = json.loads((HERE / "results" / "hand_sample_umbrella.json").read_text(encoding="utf-8"))
    num = {p["id"]: k for k, p in enumerate(h["points"])}
    wmap = {"main": ("bold", False), "sub": ("medium", False), "dashed": ("thin", True)}
    return {"drawing_plan": h["drawing_plan"], "dots": h["dots"],
            "art": [{"d": a["d"], "w": wmap[a["style"]][0], "dash": wmap[a["style"]][1], "fill": False} for a in h["art"]],
            "points": [{"n": num[p["id"]], "x": p["x"], "y": p["y"]} for p in h["points"]],
            "lines": [{"a": num[l["a"]], "b": num[l["b"]]} for l in h["lines"]]}


async def live(system, user):
    from app.services.helpers import llm_unified
    from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM
    # experiment-only: let reasoning_effort through for gpt-6.1-terra like gpt-6-luna (production code untouched)
    llm_unified._REASONING_EFFORT_PASSTHROUGH_MODELS = llm_unified._REASONING_EFFORT_PASSTHROUGH_MODELS | {"gpt-6.1-terra"}
    temp = 1.0 if MODEL.startswith("gpt-6") else 0.0  # OpenAI reasoning models reject temperature 0
    billing = BillingEngine(task_type="constellation_draw_test")
    t0 = time.perf_counter()
    r = await UnifiedLLM(billing).generate(MODEL, [Message(role="system", content=system), Message(role="user", content=user)],
                                           LLMOptions(output_type="json", json_schema=SCHEMA, temperature=temp, max_tokens=MAX_OUT, reasoning_effort=EFFORT))
    return r, round(time.perf_counter() - t0, 2), round(sum(x.cost_usd for x in billing.records), 6)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--live", action="store_true"); ap.add_argument("--dry-run", action="store_true"); ap.add_argument("--model"); ap.add_argument("--motif"); ap.add_argument("--count", type=int); ap.add_argument("--name", default="umbrella"); ap.add_argument("--drawplace", action="store_true", help="draw+place v1 prompt (place v6 rules)"); a = ap.parse_args()
    global DRAWPLACE, SCHEMA
    if a.drawplace: DRAWPLACE = True; SCHEMA = SCHEMA_DP
    global MODEL
    MODEL = a.model or MODEL
    global PRICE_IN, PRICE_OUT
    # $/token, checked by web search 2026-12-12 (aggregators agreeing with the vendors' pages)
    for key, (pi, po) in {"gemini-3.1-flash-lite": (0.25, 1.50), "gemini-4-hydrogen": (1.50, 7.50), "claude-sonnet-5-5": (2.0, 10.0), "gpt-6.1-terra": (1.0, 5.0)}.items():
        if key in MODEL: PRICE_IN, PRICE_OUT = pi * 1e-6, po * 1e-6
    tag = MODEL.split("/")[-1]
    members = load_members() if not a.motif else [{"id": f"s{k + 1}", "title": f"s{k + 1}"} for k in range(a.count)]
    if a.motif: CASE["motif"] = a.motif; CASE["core_title"] = "s1"
    ids = [m["id"] for m in members]
    system, user, core_id = build_prompts(members)
    est_in = (len(system) + len(user)) / 2.6  # rough; the real count is printed after the call
    lo, hi = est_in * PRICE_IN + 3000 * PRICE_OUT, est_in * PRICE_IN + 7000 * PRICE_OUT
    print(f"members {len(members)} | prompt chars system {len(system)} user {len(user)} | est. input ~{int(est_in)} tokens; output cap {MAX_OUT}")
    print(f"cost estimate: input ~{int(est_in)} x ${PRICE_IN*1e6:.2f}/M + output ~3,000-7,000 x ${PRICE_OUT*1e6:.2f}/M = ${lo:.5f} .. ${hi:.5f}; worst case (cap {MAX_OUT}): ${est_in * PRICE_IN + MAX_OUT * PRICE_OUT:.5f}")
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    RES = HERE / "results"
    if not a.live:
        raw = mock_answer(ids, core_id)
        if DRAWPLACE: raw = {**raw, "reading": "x", "check": "x", "points": [{**q, "name": "x"} for q in raw["points"]], "lines": [{**l, "part": "x"} for l in raw["lines"]]}; print("SYSTEM tail:", system[-300:].replace(chr(10), " / ")); print("USER:", user)
        jsonschema.validate(raw, SCHEMA); out = assign(raw, ids, core_id)
        print("DRY-RUN mock (hand-drawn umbrella sample, numbered format) checks:", json.dumps(checks(out, ids, core_id), ensure_ascii=False))
        render(out, ids, core_id, RES / f"{stamp}_dryrun_mock.png"); print("rendered dry-run picture:", (RES / f"{stamp}_dryrun_mock.png").exists())
        bad = {**out, "lines": out["lines"] + [{"a": out["points"][3]["id"], "b": out["points"][4]["id"]}]}
        c = checks(bad, ids, core_id); print("DRY-RUN negative test (crossing lines added) ->", json.dumps({k: c[k] for k in ("no_crossings", "line_crossings", "all_machine_checks_pass")}))
        bad2 = assign({**raw, "points": raw["points"] + [{"n": 8, "x": 100, "y": 100}]}, ids, core_id)
        c = checks(bad2, ids, core_id); print("DRY-RUN negative test (made-up point) ->", json.dumps({k: c[k] for k in ("one_point_per_star", "one_connected_figure", "all_machine_checks_pass")}))
        return
    r, secs, cost = asyncio.run(live(system, user))
    raw = r.output_json; out = None
    try:
        jsonschema.validate(raw, SCHEMA); out = assign(raw, ids, core_id); res = checks(out, ids, core_id)
        if DRAWPLACE:
            import place as P
            v6 = P.checks_v6(out, ids); art_ok = all(res[k] for k in ("art_stroke_count_ok", "art_path_syntax_ok", "art_inside_canvas", "dots_ok"))
            res["v6_min_distance_rule"] = v6["min_distance_rule"]; res["v6_place_pass"] = v6["all_machine_checks_pass"]; res["v6_art_pass"] = art_ok
            res["v6_violations"] = P.violations(raw, len(ids)); res["all_machine_checks_pass"] = v6["all_machine_checks_pass"] and art_ok
    except Exception as e:
        res = {"schema_valid": False, "error": str(e)[:300], "json_error": r.json_parse_error}
    record = {"model": MODEL, "reasoning": EFFORT, "latency_s": secs, "tokens": {"in": r.input_tokens, "out": r.output_tokens}, "cost_usd": round(r.input_tokens * PRICE_IN + r.output_tokens * PRICE_OUT, 6), "cost_usd_billing_engine": cost, "cost_source": "tokens x web price",
              "finish": r.finish_reason, "checks": res, "output_raw": raw, "output_assigned": out}
    (RES / f"{stamp}_live{'_drawplace' if DRAWPLACE else ''}_{a.name}_{tag}.json").write_text(json.dumps(record, ensure_ascii=False, indent=1), encoding="utf-8")
    if out and res.get("schema_valid"): render(out, ids, core_id, RES / f"{stamp}_live{'_drawplace' if DRAWPLACE else ''}_{a.name}_{tag}.png"); render({**out, "art": [], "dots": []}, ids, core_id, RES / f"{stamp}_live{'_drawplace' if DRAWPLACE else ''}_{a.name}_{tag}_stars_only.png")
    print(json.dumps({k: record[k] for k in ("latency_s", "tokens", "cost_usd", "finish", "checks")}, ensure_ascii=False, indent=1))
    if isinstance(raw, dict): print("drawing_plan:", raw.get("drawing_plan"))


if __name__ == "__main__":
    main()
