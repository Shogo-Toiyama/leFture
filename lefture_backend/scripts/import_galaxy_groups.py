#!/usr/bin/env python3
"""
Learning Galaxy: 実験で作った星雲・星座を galaxy_groups / galaxy_group_members に取り込む(一度きりのローカル実行)。

設計: contents_generation/test_codes/learning_galaxy/07_groups_storage_display_plan.md の 3。
本番の処理(フェーズ11・12)ができるまでの、開発者のアカウントの例外。

実験の星の番号(S01, S02, …)は、実験の入力(inputs/<user>.json)のチャットの星を(日付, id)で並べた順。
ここで本物の galaxy_stars.id に戻す。星座の配置の点は、実験の描画と同じ規則で星に割り当てる
(主星 = いちばん上の点、残りの星は見つける段の順に、上から順の点へ)。

使い方 (リポジトリのルートから):
    .venv/bin/python lefture_backend/scripts/import_galaxy_groups.py
        dry-run(既定)。DB を読むだけ。書く内容を表示する。
    .venv/bin/python lefture_backend/scripts/import_galaxy_groups.py --write
        書く。同じ人に同じ種類・同じ名前のまとまりがあれば、それは飛ばす(二度書かない)。
"""
import argparse
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

_BACKEND_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if _BACKEND_ROOT not in sys.path:
    sys.path.insert(0, _BACKEND_ROOT)

from dotenv import load_dotenv  # noqa: E402

load_dotenv(os.path.join(_BACKEND_ROOT, ".env"))

from app.core.supabase import get_supabase_client  # noqa: E402

REPO = Path(_BACKEND_ROOT).parent
EXP = REPO / "contents_generation/test_codes/learning_galaxy/experiments"
DEV_USER = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"  # the developer (tools/experiment_privacy/allowlist.json)

# 2026-12-14 の結果(07 の設計の 3)
INPUT = EXP / "2026-12-13_nebula_cluster/inputs/dev.json"
NEBULA = EXP / "2026-12-13_nebula_cluster/results/20261214_050056_step_v9_dev_gpt-6-luna.json"
FIND = EXP / "2026-12-13_constellation_theme/results/20261214_051000_find_byhand_dev.json"
SHAPE = EXP / "2026-12-13_constellation_theme/results/20261214_050448_shape_v5_dev_gpt-6-luna.json"
DRAW = EXP / "2026-12-12_constellation_draw/results/20261214_050455_live_dev_bridge_gpt-6.1-terra.json"
PLACE = EXP / "2026-12-12_constellation_draw/results/20261214_050523_place_v5_dev_bridge_gpt-6-luna.json"


def load(p: Path) -> dict:
    return json.loads(p.read_text(encoding="utf-8"))


def handles() -> dict[str, str]:
    """S01… -> galaxy_stars.id(実験と同じ並べ方)。"""
    chat = sorted([s for s in load(INPUT)["stars"] if s["source"] == "chat"], key=lambda s: (s["day"], s["id"]))
    return {f"S{k + 1:02d}": s["id"] for k, s in enumerate(chat)}


def born(day: str) -> str:
    return datetime.fromisoformat(day).replace(hour=12, tzinfo=timezone.utc).isoformat()


def build(h: dict[str, str]) -> list[dict]:
    """書く内容: [{group, members, run}]。"""
    out = []
    # --- 星雲(処理がそのまま産んだもの)
    neb_res = load(NEBULA)
    for n in neb_res["nebulae"]:
        turn = set(n["turn"])
        out.append({
            "group": {"kind": "nebula", "name": n["name"], "summary": n["summary"], "origin": "pipeline", "born_at": born(n["born"]),
                      "attrs": {}},
            "members": [{"star_id": h[i], "role": "turn" if i in turn else "member"} for i in n["members"]],
            "run": {"kind": "manual_import", "model": neb_res["model"], "prompt_version": f"nebula_step_{neb_res['prompt']}",
                    "cost_usd": neb_res["cost_usd"], "result": {"source": NEBULA.name, "nebula": n}},
        })
    # --- 星座(見つける段は手で作った。形・作画・配置は本番と同じ処理)
    find = load(FIND)["constellations"][0]
    shape_res = load(SHAPE)
    shape = shape_res["cases"][0]["output_raw"]
    draw_res = load(DRAW)
    place_res = load(PLACE)
    art = {"art": draw_res["output_raw"]["art"], "dots": draw_res["output_raw"]["dots"]}
    pts = place_res["output_raw"]["points"]
    lines = place_res["output_raw"]["lines"]
    # 点 -> 星: 主星はいちばん上の点(同じ高さなら左)、残りは見つける段の順に、上から順の点へ
    order = sorted(pts, key=lambda p: (p["y"], p["x"]))
    stars = [find["main_star"]] + [i for i in find["members"] if i != find["main_star"]]
    if len(order) != len(stars):
        raise SystemExit(f"points {len(order)} != stars {len(stars)}")
    n2star = {p["n"]: h[s] for p, s in zip(order, stars)}
    layout = {"points": [{"star_id": n2star[p["n"]], "name": p["name"], "x": p["x"], "y": p["y"]} for p in pts],
              "lines": [{"a": n2star[l["a"]], "b": n2star[l["b"]], "part": l.get("part", "")} for l in lines]}
    turn = set(find.get("turn", []))
    out.append({
        "group": {"kind": "constellation", "name": shape["name"], "summary": find["sentence"], "story": shape["story"],
                  "shape": shape["shape"], "motif_en": shape["motif_en"], "art": art, "layout": layout, "origin": "manual",
                  "born_at": born(find["born"]),
                  "attrs": {"kind": find["kind"], "center": find["center"], "distance": shape["distance"], "scenes": find["scenes"]}},
        "members": [{"star_id": h[i], "role": "core" if i == find["main_star"] else ("turn" if i in turn else "member")}
                    for i in stars],
        "run": {"kind": "manual_import", "model": f"{shape_res['model']} / {draw_res['model']} / {place_res['model']}",
                "prompt_version": f"find_byhand / shape_{shape_res['prompt']} / place_{place_res['prompt']}",
                "cost_usd": round(shape_res["cost_usd"] + draw_res["cost_usd"] + place_res["cost_usd"], 6),
                "result": {"sources": [FIND.name, SHAPE.name, DRAW.name, PLACE.name], "find": find}},
    })
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", action="store_true", help="DB に書く(既定は dry-run)")
    a = ap.parse_args()
    sb = get_supabase_client()
    items = build(handles())

    # 星が本人のもので、生きているか確かめる
    ids = sorted({m["star_id"] for it in items for m in it["members"]})
    rows = sb.table("galaxy_stars").select("id,user_id,title,deleted_at").in_("id", ids).execute().data or []
    by = {r["id"]: r for r in rows}
    bad = [i for i in ids if i not in by or by[i]["user_id"] != DEV_USER or by[i]["deleted_at"]]
    if bad:
        raise SystemExit(f"stars missing, deleted or not the developer's: {bad}")

    try:
        existing = sb.table("galaxy_groups").select("kind,name,slot").eq("user_id", DEV_USER).execute().data or []
    except Exception as e:  # before the migration is applied
        if a.write:
            raise
        print(f"(galaxy_groups not readable yet: {str(e)[:120]})")
        existing = []
    have = {(r["kind"], r["name"]) for r in existing}
    next_slot = {k: 1 + max([r["slot"] for r in existing if r["kind"] == k], default=-1) for k in ("nebula", "constellation")}

    for it in items:
        g = it["group"]
        print(f"\n== {g['kind']} 「{g['name']}」 origin={g['origin']} born_at={g['born_at']}")
        print(f"   summary: {g['summary']}")
        if g.get("story"):
            print(f"   story: {g['story'][:80]}…  shape: {g['shape']}  attrs: {g['attrs']}")
            print(f"   art strokes: {len(g['art']['art'])}, points: {len(g['layout']['points'])}, lines: {len(g['layout']['lines'])}")
        for m in it["members"]:
            print(f"   - {m['role']:6} {by[m['star_id']]['title']}")
        if (g["kind"], g["name"]) in have:
            print("   -> already in DB, skipped")
            continue
        if not a.write:
            print(f"   -> dry-run (would write with slot {next_slot[g['kind']]})")
            continue
        row = sb.table("galaxy_groups").insert({**g, "user_id": DEV_USER, "slot": next_slot[g["kind"]]}).execute().data[0]
        next_slot[g["kind"]] += 1
        sb.table("galaxy_group_members").insert(
            [{**m, "group_id": row["id"], "kind": g["kind"], "user_id": DEV_USER} for m in it["members"]]).execute()
        sb.table("galaxy_group_runs").insert({**it["run"], "user_id": DEV_USER, "group_id": row["id"]}).execute()
        print(f"   -> written: {row['id']} (slot {row['slot']})")


if __name__ == "__main__":
    main()
