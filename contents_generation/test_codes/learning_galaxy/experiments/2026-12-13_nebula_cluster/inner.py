"""Option 1 (nebula experiment): cluster chat stars by their INNER children instead of the parent's event text.

Hypothesis: the parent text ("...と話した") carries the topic or scene, while the inner theme lives in children of the
inner kinds (trait / value / insight / aspiration). Each inner child is embedded on its own with the production
_embed; a chat star's vector = strength-weighted mean of its inner children's vectors. A chat star with no inner child
keeps its parent vector (counted in the output). Lecture stars keep their parent vectors.

  .venv/bin/python <this> --dry-run     count texts and cost, no API call
  .venv/bin/python <this> --live        embed -> inputs/persona_inner.json, then: nebula.py run --user persona_inner
"""
import argparse
import asyncio
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[4]
INNER = {"trait", "value", "insight", "aspiration"}
W = {"strong": 1.0, "medium": 0.8, "weak": 0.5}


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--dry-run", action="store_true"); ap.add_argument("--live", action="store_true")
    a = ap.parse_args()
    data = json.loads((HERE / "inputs" / "persona.json").read_text(encoding="utf-8"))
    chat = [s for s in data["stars"] if s["source"] == "chat"]
    kids = []  # (star index in chat, weight, text)
    for i, s in enumerate(chat):
        for k in s["kids"]:
            kind, strength, title = k.split(":", 2)
            if kind in INNER:
                # the child title alone: a kind label ("| text: trait") dominated short texts in the first try
                kids.append((i, W[strength], title))
    has = {i for i, _, _ in kids}
    fallback = [s for i, s in enumerate(chat) if i not in has]
    from collections import Counter
    print(f"inner children: {len(kids)}; chat stars with >=1 inner child: {len(has)}/{len(chat)}")
    print("fallback to parent vector, by theme:", Counter(s["theme"] for s in fallback))
    chars = sum(len(t) for _, _, t in kids)
    print(f"~{chars} chars -> upper-bound ${chars * 0.20 / 1e6:.6f} at $0.20/M; sample: {kids[0][2]} | {kids[-1][2]}")
    if not a.live:
        return
    sys.path.insert(0, str(ROOT / "lefture_backend"))
    from dotenv import load_dotenv
    load_dotenv(ROOT / "lefture_backend" / ".env")
    from app.services.knowledge_index import _embed
    texts = [t for _, _, t in kids]
    async def embed_all():
        vecs, tokens = [], 0
        for j in range(0, len(texts), 50):
            v, t = await _embed(texts[j:j + 50]); vecs += v; tokens += t
        return vecs, tokens
    vecs, tokens = asyncio.run(embed_all())
    assert len(vecs) == len(kids)
    acc = {}
    for (i, w, _), v in zip(kids, vecs):
        n = sum(x * x for x in v) ** 0.5
        cur = acc.setdefault(i, [0.0] * len(v))
        for d, x in enumerate(v):
            cur[d] += w * x / n
    for i, v in acc.items():
        chat[i]["emb"] = v
        chat[i]["emb_from"] = "inner"
    data["user"] = "persona_inner"
    out = HERE / "inputs" / "persona_inner.json"
    out.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    print(f"wrote {out.name}: {tokens} tokens, cost ${tokens * 0.20 / 1e6:.6f}")


if __name__ == "__main__":
    main()
