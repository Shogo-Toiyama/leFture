import json, sys, pathlib
HERE = pathlib.Path.cwd(); sys.path.insert(0, str(HERE))
sv = list(sys.argv); sys.argv = [sv[0]]; import run as R; sys.argv = sv
raw = json.loads((HERE/"results/20261212_214945_live_fox_gpt-6.1-terra.json").read_text())["output_raw"]
STYLE = sys.argv[1] if len(sys.argv) > 1 else "stroke"
VARIANTS = {  # name: (stars, lines) -- see results/2026-12-13_place_by_hand_fox.md
    "stroke": ([(70,390),(300,500),(680,450),(750,260),(920,460),(680,850),(335,839)], [(0,1),(1,2),(2,3),(3,4),(4,2),(2,5),(1,6)]),
    "stick":  ([(70,390),(284,540),(754,540),(750,260),(920,460),(680,850),(335,839)], [(0,1),(1,2),(2,4),(4,3),(3,1),(2,5),(1,6)]),
    # leo: head sickle + body trapezoid, no lower legs (Leo)
    "leo":    ([(920,460),(750,260),(680,450),(658,620),(330,470),(318,640),(70,390)], [(0,1),(1,2),(2,3),(3,5),(5,4),(4,2),(4,6)]),
    # scorpius: one open chain, front paw -> chest -> nose -> ear -> back -> rump -> tail tip
    "scorpius": ([(680,850),(754,540),(920,460),(750,260),(500,400),(300,500),(70,390)], [(0,1),(1,2),(2,3),(3,4),(4,5),(5,6)]),
    # cygnus: a cross; long axis nose..tail tip, short axis ear..front paw, crossing at the withers
    "cygnus": ([(920,460),(680,450),(490,470),(300,500),(70,390),(750,260),(680,850)], [(0,1),(1,2),(2,3),(3,4),(5,1),(1,6)]),
    # taurus: a bright eye star with a V face, the front half in detail, the rest in two long strokes
    "taurus": ([(807,434),(750,260),(920,460),(754,540),(680,850),(284,540),(70,390)], [(1,0),(0,2),(0,3),(3,4),(3,5),(5,6)]),
    # real: stars sit at named body points INSIDE the figure (heart, hip, eye...), the art is drawn around them;
    # lines are a stick figure through the body: tail - hip - heart (spine), head as a small triangle, legs down to paws
    "real":   ([(90,400),(390,540),(710,520),(760,300),(900,465),(675,835),(350,825)], [(0,1),(1,2),(2,3),(3,4),(4,2),(2,5),(1,6)]),
}
pts, pairs = VARIANTS[STYLE]
points = [{"n":i,"x":x,"y":y} for i,(x,y) in enumerate(pts)]
lines = [{"a":a,"b":b} for a,b in pairs]
ids = [f"s{k+1}" for k in range(7)]
out = R.assign({**raw,"points":points,"lines":lines}, ids, "s1")
c = R.checks(out, ids, "s1")
print(STYLE, {k: c[k] for k in ["all_machine_checks_pass","min_point_distance","line_count","line_crossings","points_near_other_lines","narrow_angle_pairs","max_star_to_art_distance","stars_cover_object"]})
suffix = "" if STYLE == "stroke" else "_v2" if STYLE == "stick" else "_" + STYLE
R.render(out, ids, "s1", HERE/("results/20261213_place_fox_claude-by-hand" + suffix + ".png"))
R.render({**out, "art": [], "dots": []}, ids, "s1", HERE/("results/20261213_place_fox_claude-by-hand" + suffix + "_stars_only.png"))  # does the constellation alone read as a fox?
