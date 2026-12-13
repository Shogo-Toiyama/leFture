"""Export the developer's own stars (allowlisted user) to data_dev.js for the prototype.
data_dev.js is git-ignored (it holds personal chat content).

The nebulae and the constellation below are HAND-MADE by Claude (2026-12-12) from reading the
developer's stars, only to see how groups look in the prototype. They are not the output of the
grouping mechanism (that is phase 8-9). Painful inner states are left out of groups on purpose
(decision 2026-12-12).

Run from the repo root:  .venv/bin/python contents_generation/test_codes/learning_galaxy/experiments/2026-12-12_space_view/export_dev.py
"""
import json, os, pathlib
from dotenv import load_dotenv

ROOT = pathlib.Path(__file__).resolve().parents[5]
load_dotenv(ROOT / "lefture_backend" / ".env")
load_dotenv("lefture_backend/.env")  # run from a checkout that has the .env (worktrees do not)
from supabase import create_client

DEV = "5be0566d-9b7a-499f-b7d2-f1c736fd5082"
NEBULAE = [
    {"id": "neb-make", "name": "つくる手の星雲", "desc": "思いついたことを、素材を問わず形にしてきた手。",
     "palette": ["#ff9a5c", "#ffd27a", "#ff6f91"],
     "titles": ["ものづくりの歩み", "アナロジーで作る", "自分のアプリ開発", "コンペへの挑戦", "動画検索アプリを作った",
                "Context, Design, and User-Centered Interaction"]},
    {"id": "neb-inside", "name": "仕組みの裏側をのぞく星雲", "desc": "動いているものの、見えない側が気になる。",
     "palette": ["#5cc8ff", "#7b8cff", "#9bf0e1"],
     "titles": ["字幕の仕組みへの好奇心", "すべての入力を検査する発想", "ネットワークへの見方の変化", "新しい仕組みの広まり方",
                "前提を問い直すネットワーク設計", "ネットワークの抽象化と仕組み", "P2Pと動画配信を支えるネットワーク設計"]},
]
CONSTELLATIONS = [
    {"id": "con-umbrella", "name": "傘座", "motif": "umbrella",
     "theme": "使う人の負担を見えない側で引き受け、その人が本当に集中したいことに力を注げるようにする",
     "story": "雨は、傘がひとりで引き受ける。その下の人は濡れることを考えずに、行きたい場所へ歩いていける。",
     "core": "作る意味とTCPの重なり",
     "titles": ["作る意味とTCPの重なり", "ユーザー体験を第一に", "動画検索アプリを作った", "ネットワークへの見方の変化",
                "新しい仕組みの広まり方", "TCPの信頼性・接続管理と高速通信",
                "Network Architecture: Layering, Abstractions, and TCP", "Context, Design, and User-Centered Interaction"]},
]

def main():
    c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    rows = (c.table("galaxy_stars").select("id,source,title,description,children,occurred_at")
            .eq("user_id", DEV).is_("deleted_at", "null").order("occurred_at").execute().data)
    stars = [{
        "id": r["id"], "title": r["title"], "desc": r["description"], "source": r["source"],
        "date": r["occurred_at"][:10],
        "children": [{"kind": ch.get("kind"), "strength": (ch.get("attributes") or {}).get("strength"),
                      "title": ch.get("title", ""), "quote": ch.get("quote", "")} for ch in (r["children"] or [])],
    } for r in rows]
    by_title = {}
    for s in stars:
        by_title.setdefault(s["title"], s["id"])
    def ids(titles):
        missing = [t for t in titles if t not in by_title]
        if missing:
            print("missing titles:", missing)
        return [by_title[t] for t in titles if t in by_title]
    nebulae = [{k: v for k, v in n.items() if k != "titles"} | {"members": ids(n["titles"])} for n in NEBULAE]
    cons = [{k: v for k, v in x.items() if k not in ("titles", "core")} | {"members": ids(x["titles"]), "core": by_title.get(x["core"])}
            for x in CONSTELLATIONS]
    data = {"label": "本人（直近のデータ）", "stars": stars, "nebulae": nebulae, "constellations": cons}
    out = pathlib.Path(__file__).parent / "data_dev.js"
    out.write_text("window.GALAXY_DATA = window.GALAXY_DATA || {};\nwindow.GALAXY_DATA.dev = "
                   + json.dumps(data, ensure_ascii=False) + ";\n", encoding="utf-8")
    print(f"wrote {out.name}: {len(stars)} stars, {len(nebulae)} nebulae, {len(cons)} constellations")

if __name__ == "__main__":
    main()
