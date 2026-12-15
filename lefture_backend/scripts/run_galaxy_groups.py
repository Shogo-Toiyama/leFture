"""Run the Learning Galaxy nebula/constellation processing for ONE user, by hand (app/services/galaxy_groups.py).

  .venv/bin/python lefture_backend/scripts/run_galaxy_groups.py --user <uuid>          dry run: reads the DB only, builds the
                                                                                     real prompts, prints their sizes and the
                                                                                     start condition. No LLM, no writes.
  .venv/bin/python lefture_backend/scripts/run_galaxy_groups.py --user <uuid> --live  the real processing (LLM calls, writes to
                                                                                     galaxy_groups / members / runs / stars).
"""
import argparse
import asyncio
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "lefture_backend"))
from dotenv import load_dotenv  # noqa: E402

load_dotenv(ROOT / "lefture_backend" / ".env")

from app.core.supabase import get_supabase_client  # noqa: E402
from app.services import galaxy_groups as G  # noqa: E402
from app.services.helpers.helpers import _load_prompt  # noqa: E402


def dry(user_id: str) -> None:
    sb = get_supabase_client()
    st = G.load_state(sb, user_id)
    chat = st["chat"]
    inner = [s for s in chat if any(k in G.INNER_KINDS for k, _, _ in s["kids"])]
    print(f"chat stars {len(chat)}; with an inner child {len(inner)} on {len({s['day'] for s in inner})} days "
          f"(start: {G.START_MIN_STARS} stars, {G.START_MIN_DAYS} days)")
    print(f"nebulae {len(st['nebulae'])}, constellations {len(st['constellations'])}, next slots {st['next_slot']}")
    print("star verdicts:", Counter((s["meta"].get("nebula") or {}).get("verdict", "-") for s in chat))
    nebulae = st["nebulae"]
    for k, n in enumerate(nebulae, 1):
        n["h"] = f"N{k}"
    in_neb = {m["star_id"] for n in nebulae for m in n["members"]}
    free = [s for s in chat if s["id"] not in in_neb]
    new = [s for s in free if not s["meta"].get("nebula")]
    waiting = [s for s in free if (s["meta"].get("nebula") or {}).get("verdict") == "waiting"]
    nsys = _load_prompt("galaxy_nebula_step_prompt.txt").replace("{MIN_STARS}", str(G.NEBULA_MIN_STARS)).replace("{MIN_DAYS}", str(G.NEBULA_MIN_DAYS))
    nuser = G.nebula_user_prompt(st, nebulae, waiting, new)
    print(f"\nNEBULA: new {len(new)}, waiting {len(waiting)}; prompt chars system {len(nsys)} user {len(nuser)}")
    print(nuser[:1500])
    cons = st["constellations"]
    for k, c in enumerate(cons, 1):
        c["h"] = f"K{k}"
    in_con = {m["star_id"] for c in cons for m in c["members"]}
    cfree = [s for s in chat if s["id"] not in in_con and (s["meta"].get("constellation") or {}).get("verdict") != "not_action"]
    fuser = G.find_user_prompt(st, [f"- {n['name']}: {n['summary']}" for n in nebulae], cons, cfree)
    fsys = _load_prompt("galaxy_constellation_find_prompt.txt")
    print(f"\nFIND: free {len(cfree)}; prompt chars system {len(fsys)} user {len(fuser)}")
    print(fuser[:1200])
    # luna $0.10 / $0.50 per 1M; ~2.6 chars per token is a rough upper bound for mixed Japanese/English text
    est = lambda chars, out: chars / 2.6 * 0.10e-6 + out * 0.50e-6  # noqa: E731
    print(f"\ncost estimate: nebula ~${est(len(nsys) + len(nuser), 2500):.5f}, find ~${est(len(fsys) + len(fuser), 2500):.5f} "
          f"(+ about $0.012 if a constellation is born: shape luna, draw Terra, repairs luna)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--user", required=True)
    ap.add_argument("--live", action="store_true")
    a = ap.parse_args()
    if not a.live:
        dry(a.user)
        return
    print(asyncio.run(G.run_user(a.user)))


if __name__ == "__main__":
    main()
