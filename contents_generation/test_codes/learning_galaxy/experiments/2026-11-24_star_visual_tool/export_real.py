"""Export real stars for the workshop's "実データ" tab (plan 06, section 5). No API calls.

Reads the star data of the nebula experiment (inputs/persona.json = Mio, fictional; inputs/dev.json = the developer)
and, for Mio, which stars the nebula step (v7) and the constellation find step (v2) put in a nebula or constellation.
Writes data/real_<name>.json (git-ignored: data/ is raw input). Each star:
  id, title, source, day, kids [{kind, strength}], proj [a, b], group {type, name} or null
proj = the embedding projected on this user's own two main axes (principal components), after taking away the mean
of each source (lecture / chat) so that the colour does not split by source. The page turns it into an angle and then
into the star's rank among this user's stars, so the colours always spread evenly and similar stars get similar colours.
(2026-12-14: random fixed axes put one constellation's stars over 38-65% of the colour wheel; these axes, 13-21%.)
In production the axes move as stars are added, so a star's colour should be fixed when the star is born.

  .venv/bin/python <this>
"""
import json
import math
import pathlib
import random

HERE = pathlib.Path(__file__).resolve().parent
EXP = HERE.parent
DATA = EXP / "2026-12-13_nebula_cluster" / "inputs"
NEB = sorted((EXP / "2026-12-13_nebula_cluster" / "results").glob("*_step_v7_persona_gpt-6-luna.json"))[-1]
CON = sorted((EXP / "2026-12-13_constellation_theme" / "results").glob("*_find_v2_persona_gpt-6-luna.json"))[-1]
AXES_SEED = 20261214  # start vector of the power iteration (the result does not depend on it)


def unit(v):
    n = math.sqrt(sum(x * x for x in v)) or 1.0
    return [x / n for x in v]


def main_axes(X, k=2, iters=60):
    """Top-k principal axes of the rows X (already centred), by power iteration (no numpy in this venv)."""
    dim, comps = len(X[0]), []
    for _ in range(k):
        r = random.Random(AXES_SEED); v = unit([r.gauss(0, 1) for _ in range(dim)])
        for _ in range(iters):
            w = [0.0] * dim
            for x in X:
                p = sum(a * b for a, b in zip(x, v))
                for d in range(dim): w[d] += p * x[d]
            for c in comps:
                q = sum(a * b for a, b in zip(w, c)); w = [a - q * b for a, b in zip(w, c)]
            v = unit(w)
        comps.append(v)
    return comps


def export(name, groups_by_handle=None):
    d = json.loads((DATA / f"{name}.json").read_text(encoding="utf-8"))
    stars = d["stars"]
    chat = sorted([s for s in stars if s["source"] == "chat"], key=lambda s: (s["day"], s["id"]))
    handle = {s["id"]: f"S{k + 1:02d}" for k, s in enumerate(chat)}
    E = {s["id"]: unit(s["emb"]) for s in stars}
    centred = {}
    for src in {s["source"] for s in stars}:
        ids = [s["id"] for s in stars if s["source"] == src]
        mu = [sum(E[i][d] for i in ids) / len(ids) for d in range(len(E[ids[0]]))]
        for i in ids: centred[i] = [a - b for a, b in zip(E[i], mu)]
    ax = main_axes([centred[s["id"]] for s in stars])
    out = []
    for s in stars:
        e = centred[s["id"]]
        kids = []
        for k in s["kids"]:
            kind, strength = k.split(":")[:2]
            kids.append({"kind": kind, "strength": None if strength == "None" else strength})
        g = (groups_by_handle or {}).get(handle.get(s["id"]))
        out.append({"id": s["id"], "title": s["title"], "source": s["source"], "day": s["day"], "kids": kids,
                    "proj": [round(sum(a * b for a, b in zip(ax[0], e)), 6), round(sum(a * b for a, b in zip(ax[1], e)), 6)], "group": g})
    (HERE / "data").mkdir(exist_ok=True)
    path = HERE / "data" / f"real_{name}.json"
    path.write_text(json.dumps({"name": name, "stars": out}, ensure_ascii=False), encoding="utf-8")
    n_g = sum(1 for x in out if x["group"])
    print(f"{path.relative_to(HERE)}: {len(out)} stars, {sum(len(x['kids']) for x in out)} children, {n_g} in a nebula or constellation")


def persona_groups():
    g = {}
    for n in json.loads(NEB.read_text(encoding="utf-8"))["nebulae"]:
        for h in n["members"]:
            g[h] = {"type": "nebula", "name": n["name"]}
    for c in json.loads(CON.read_text(encoding="utf-8"))["constellations"]:
        for h in c["members"]:
            g[h] = {"type": "constellation", "name": c["shape"] + "座"}  # a constellation wins over a nebula (shines more)
    return g


if __name__ == "__main__":
    print("nebulae from", NEB.name, "| constellations from", CON.name)
    export("persona", persona_groups())
    export("dev")
