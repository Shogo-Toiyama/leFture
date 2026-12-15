"""Offline checks for app/services/galaxy_groups.py (no LLM, no DB).

Run: .venv/bin/python -m pytest lefture_backend/tests/test_galaxy_groups.py -q
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.services import galaxy_groups as G  # noqa: E402


def _pts(*xy):
    return [{"n": k, "name": f"p{k}", "x": x, "y": y} for k, (x, y) in enumerate(xy)]


def _lines(*ab):
    return [{"a": a, "b": b, "part": ""} for a, b in ab]


def test_min_distance_shrinks_with_count():
    assert [G.min_distance(n) for n in (5, 8, 9, 12, 13, 16, 17, 30)] == [100, 100, 80, 80, 60, 60, 50, 50]


def test_layout_ok():
    pts = _pts((100, 100), (400, 100), (400, 400), (100, 400), (700, 700))
    assert G.layout_problems(pts, _lines((0, 1), (1, 2), (2, 3), (2, 4)), 5) == []


def test_layout_too_close_and_line_near_star():
    # the bridge case of 2026-12-14 (place v6): stars 1 and 4 are 71 apart
    pts = _pts((500, 390), (190, 600), (810, 600), (500, 465), (240, 650))
    probs = G.layout_problems(pts, _lines((1, 0), (0, 2), (1, 4), (4, 3)), 5)
    assert any("Stars 1 and 4 are only 71 apart" in p for p in probs)
    assert any("Stars 0 and 3 are only 75 apart" in p for p in probs)
    # a line through a star
    pts = _pts((100, 100), (500, 500), (900, 900), (100, 900), (900, 100))
    probs = G.layout_problems(pts, _lines((0, 2), (2, 3), (3, 4), (4, 1)), 5)
    assert any("Line 0-2 passes 0 from star 1" in p for p in probs)


def test_layout_not_connected_count_and_numbering():
    pts = _pts((100, 100), (400, 100), (700, 100), (100, 700), (700, 700))
    probs = G.layout_problems(pts, _lines((0, 1), (3, 4), (1, 2), (0, 1)), 5)
    assert any("not one piece" in p for p in probs)
    assert any("drawn twice" in p for p in probs)
    assert any("numbered 0 to 4" in p for p in G.layout_problems(pts[:4], _lines((0, 1), (1, 2), (2, 3), (3, 0)), 5))
    assert any("outside 40 to 960" in p for p in G.layout_problems(_pts((10, 10), (500, 500)), _lines((0, 1)), 2))


def test_crossing_is_allowed():
    pts = _pts((100, 100), (900, 900), (900, 100), (100, 900))
    assert G.layout_problems(pts, _lines((0, 1), (2, 3), (1, 2)), 4) == []


def test_art_problems():
    good = [{"d": "M100,100 L200,200", "w": "bold", "dash": False, "fill": False}] * 30
    assert G.art_problems(good, []) == []
    assert G.art_problems(good[:10], []) == ["10 strokes (25 to 70 allowed)"]
    assert G.art_problems(good, [{"x": 1, "y": 1, "r": 1}] * 17) == ["17 dots (16 allowed)"]
    assert "invalid path" in G.art_problems(good + [{"d": "<script>", "w": "bold"}], [])[0]
    assert "outside the canvas" in G.art_problems(good + [{"d": "M5000,0 L0,0", "w": "bold"}], [])[0]


def test_assign_points_core_on_top():
    pts = _pts((500, 800), (500, 100), (200, 500))
    m = G.assign_points(pts, ["a", "b", "core"], "core")
    assert m == {1: "core", 2: "a", 0: "b"}


def _state(days):
    chat = [{"id": f"id{k}", "h": f"S{k + 1:02d}", "day": d, "title": f"t{k}", "desc": "", "kids": [], "meta": {}}
            for k, d in enumerate(days)]
    return {"chat": chat, "by_id": {s["id"]: s for s in chat}, "by_h": {s["h"]: s for s in chat}}


def test_nebula_birth_gate_and_verdicts():
    st = _state(["2026-12-01", "2026-12-01", "2026-12-02", "2026-12-03", "2026-12-03", "2026-12-04", "2026-12-05"])
    new = st["chat"]
    log = []
    out = {"joins": [], "births": [{"name": "n", "summary": "s", "turn": ["S02"], "members": ["S01", "S02", "S03", "S04", "S05"]}],
           "not_inner": ["S06"], "waiting": []}
    plan = G.apply_nebula(out, st, [], [], new, log)
    assert len(plan["births"]) == 1 and plan["births"][0]["members"][1] == {"star_id": "id1", "role": "turn"}
    assert plan["verdicts"]["id5"] == "not_inner" and plan["verdicts"]["id6"] == "waiting"  # S07 not listed -> waiting
    assert plan["waiting_after"] == 1 and any("not listed" in x for x in log)
    # 4 stars, or 5 stars on 2 days: rejected, they keep waiting
    out2 = {"joins": [], "births": [{"name": "n", "summary": "s", "turn": [], "members": ["S01", "S02", "S03"]}],
            "not_inner": [], "waiting": []}
    plan2 = G.apply_nebula(out2, st, [], [], new, [])
    assert plan2["births"] == [] and set(plan2["verdicts"].values()) == {"waiting"}


def test_find_verdicts():
    st = _state(["2026-12-01", "2026-12-02", "2026-12-03"])
    v = G.find_verdicts({"action_stars": ["S02", "S99"]}, st["chat"])
    assert v == {"id0": "not_action", "id1": "action", "id2": "not_action"}


def test_find_birth_gate():
    st = _state(["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-08", "2026-12-08", "2026-12-09"])
    free = {s["h"] for s in st["chat"]}
    b = {"sentence": "x", "shape": "ladder", "members": ["S01", "S02", "S03", "S04", "S05"], "main_star": "S02"}
    ok, why = G.check_find_birth(b, free, st)
    assert ok and why == ""
    short = {**b, "members": ["S04", "S05", "S06", "S02", "S03"]}  # 12-02..12-09 = span 7: ok
    assert G.check_find_birth(short, free, st)[0]
    tight = {**b, "members": ["S02", "S03", "S04", "S05", "S06"], "main_star": "S02"}
    assert G.check_find_birth(tight, free, st)[0]  # 12-02..12-09
    bad = {**b, "members": ["S03", "S04", "S05", "S06"], "main_star": "S03"}
    assert "4 stars" in G.check_find_birth(bad, free, st)[1]
    nomain = {**b, "main_star": "S06"}
    assert "main star" in G.check_find_birth(nomain, free, st)[1]
