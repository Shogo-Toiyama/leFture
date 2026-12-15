# app/services/galaxy_groups.py
#
# Learning Galaxy の星雲・星座を自動で作る処理(フェーズ11・12)。
# 設計: contents_generation/test_codes/learning_galaxy/07_groups_storage_display_plan.md の 8 章(2026-12-14〜15)、
#       中身(プロンプト・条件)は 06_space_view_plan.md の 6・7 章。
# 実験: contents_generation/test_codes/learning_galaxy/experiments/
#       2026-12-13_nebula_cluster(星雲 v9)、2026-12-13_constellation_theme(見つける v4・形 v5)、
#       2026-12-12_constellation_draw(作画＋配置 v2・配置 v7・やり直し)
#
# ・1人1週間に1回(GALAXY_GROUPS_INTERVAL_DAYS)。patrol が list_users_due_galaxy_groups で選び、1人1件のタスクを積む。
#   まだ星雲の処理を通っていないチャットの星が1個も無ければ回さない。作り始める条件(内面の子を持つチャットの星
#   15個・3日)も SQL 側で見る。
# ・1件のタスクで 星雲 → 星座 の順に回す。最初の版はチャットの星だけ(講義の星・自分像のヒントは入れない)。
# ・星雲: luna 1回。待ちの星は全部渡す。判定は星ごとに galaxy_stars.metadata.galaxy_groups.nebula に書く。
# ・星座: 見つける(luna)→ 生まれるとき 形(luna)→ 作画と配置を1回で(Terra)→ 決まりに落ちたら違反を書いて
#   luna にやり直させる(最大2回)。育つとき(星が加わる)は絵はそのままで luna が置き直す。
#   通らなければ、その週は書かない(星は自由なままなので、次の週にまた提案される)。
# ・費用は開発者持ち。ユーザーのクレジットからは引かない。LLM を呼ぶたびに galaxy_group_runs に1行残し、
#   usage_records には原価だけ(charged: False)。
# ・星座の点と星の対応はコードが決める(主星 = いちばん上の点、残りは見つける段の順に上から。仮ルール)。

import asyncio
import html as html_lib
import itertools
import json
import math
import os
import re
import time
from collections import defaultdict
from datetime import date, datetime, timezone
from typing import Any, Optional

from app.core.supabase import get_supabase_client
from app.services.helpers.helpers import _load_prompt
from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM

# ------------------------------------------------------------------ 設定
NEBULA_MODEL = "gpt-6-luna"
FIND_MODEL = "gpt-6-luna"
SHAPE_MODEL = "gpt-6-luna"
DRAW_MODEL = "gpt-6.1-terra"
PLACE_MODEL = "gpt-6-luna"
REASONING = "low"

V_NEBULA = "nebula_step_v9"
V_FIND = "constellation_find_v4"
V_SHAPE = "constellation_shape_v5"
V_DRAW = "constellation_draw_place_v2"
V_PLACE = "constellation_place_v7"


def _env_int(name: str, default: int) -> int:
    try:
        return int(os.getenv(name, str(default)))
    except ValueError:
        return default


def galaxy_groups_enabled() -> bool:
    """止めるスイッチ。既定は止まっている(migration を当ててから Cloud Run の環境変数で GALAXY_GROUPS_ENABLED=true)。"""
    return os.getenv("GALAXY_GROUPS_ENABLED", "false").strip().lower() in ("true", "1", "yes", "on")


INTERVAL_DAYS = _env_int("GALAXY_GROUPS_INTERVAL_DAYS", 7)
START_MIN_STARS = _env_int("GALAXY_GROUPS_START_MIN_STARS", 15)
START_MIN_DAYS = _env_int("GALAXY_GROUPS_START_MIN_DAYS", 3)
PATROL_MAX_USERS = _env_int("GALAXY_GROUPS_PATROL_MAX_USERS", 50)
WAITING_ALERT = _env_int("GALAXY_GROUPS_WAITING_ALERT", 100)
ALERT_EMAIL = os.getenv("ABUSE_ALERT_EMAIL", "lefture.app@gmail.com")  # main.py の管理者向けメールと同じ宛先

INNER_KINDS = ("trait", "value", "insight", "aspiration")  # 作り始める条件の「内面の子」(SQL 側と同じ)

# 星雲(v9 の条件。プロンプトにも同じ数字を入れる)
NEBULA_MIN_STARS = 5
NEBULA_MIN_DAYS = 3
NEBULA_SHOW = 6  # 今ある星雲ごとに見せる星の数
NEBULA_MAX_OUT = 6000

# 星座(見つける v4 の条件。プロンプトに書いてある数字と同じ)
CON_MIN_STARS = 5
CON_MAX_STARS = 12
CON_MIN_DAYS = 3
CON_MIN_SPAN_DAYS = 7
FIND_MAX_OUT = 6000
SHAPE_MAX_OUT = 2000
DRAW_MAX_OUT = 10000
PLACE_MAX_OUT = 6000
PLACE_REPAIRS = 2  # 決まりに落ちたときのやり直しの上限

# ------------------------------------------------------------------ 出力の形
_IDS = {"type": "array", "items": {"type": "string"}}
NEBULA_SCHEMA: dict[str, Any] = {
    "type": "object", "additionalProperties": False,
    "required": ["notes", "joins", "births", "not_inner", "waiting"],
    "properties": {
        "notes": {"type": "string"},
        "joins": {"type": "array", "items": {"type": "object", "additionalProperties": False, "required": ["star", "nebula"],
                                             "properties": {"star": {"type": "string"}, "nebula": {"type": "string"}}}},
        "births": {"type": "array", "items": {"type": "object", "additionalProperties": False,
                                              "required": ["name", "summary", "turn", "members"],
                                              "properties": {"name": {"type": "string"}, "summary": {"type": "string"},
                                                             "turn": _IDS, "members": _IDS}}},
        "not_inner": _IDS, "waiting": _IDS,
    },
}
FIND_SCHEMA: dict[str, Any] = {
    "type": "object", "additionalProperties": False, "required": ["notes", "action_stars", "joins", "births"],
    "properties": {
        "notes": {"type": "string"}, "action_stars": _IDS,
        "joins": {"type": "array", "items": {"type": "object", "additionalProperties": False, "required": ["star", "constellation"],
                                             "properties": {"star": {"type": "string"}, "constellation": {"type": "string"}}}},
        "births": {"type": "array", "items": {"type": "object", "additionalProperties": False,
                                              "required": ["sentence", "shape", "shape_reason", "kind", "center", "scenes", "members", "main_star", "turn"],
                                              "properties": {"sentence": {"type": "string"}, "shape": {"type": "string"},
                                                             "shape_reason": {"type": "string"},
                                                             "kind": {"type": "string", "enum": ["why", "how"]},
                                                             "center": {"type": "string", "enum": ["love_of_thing", "function"]},
                                                             "scenes": {"type": "array", "items": {"type": "string"}},
                                                             "members": _IDS, "main_star": {"type": "string"}, "turn": _IDS}}},
    },
}
SHAPE_SCHEMA: dict[str, Any] = {
    "type": "object", "additionalProperties": False,
    "required": ["shape_check", "kept", "shape", "distance", "name", "story", "motif_en"],
    "properties": {"shape_check": {"type": "string"}, "kept": {"type": "boolean"}, "shape": {"type": "string"},
                   "distance": {"type": "integer", "enum": [0, 1, 2, 3]}, "name": {"type": "string"},
                   "story": {"type": "string"}, "motif_en": {"type": "string"}},
}
_POINTS = {"type": "array", "items": {"type": "object", "properties": {"n": {"type": "integer"}, "name": {"type": "string"},
                                                                       "x": {"type": "number"}, "y": {"type": "number"}},
                                      "required": ["n", "name", "x", "y"]}}
_LINES = {"type": "array", "items": {"type": "object", "properties": {"a": {"type": "integer"}, "b": {"type": "integer"},
                                                                      "part": {"type": "string"}},
                                     "required": ["a", "b", "part"]}}
WIDTHS = ["bold", "medium", "thin"]
DRAW_SCHEMA: dict[str, Any] = {
    "type": "object",
    "required": ["drawing_plan", "art", "dots", "reading", "points", "lines", "check"],
    "properties": {
        "drawing_plan": {"type": "string"},
        "art": {"type": "array", "items": {"type": "object", "properties": {
            "d": {"type": "string"}, "w": {"type": "string", "enum": WIDTHS}, "dash": {"type": "boolean"}, "fill": {"type": "boolean"}},
            "required": ["d", "w", "dash", "fill"]}},
        "dots": {"type": "array", "items": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"},
                                                                             "r": {"type": "number"}}, "required": ["x", "y", "r"]}},
        "reading": {"type": "string"}, "points": _POINTS, "lines": _LINES, "check": {"type": "string"},
    },
}
PLACE_SCHEMA: dict[str, Any] = {
    "type": "object", "required": ["reading", "points", "lines", "check"],
    "properties": {"reading": {"type": "string"}, "points": _POINTS, "lines": _LINES, "check": {"type": "string"}},
}


# ------------------------------------------------------------------ 配置の決まり(計画 07 の 8-5。全部プロンプトにも書いてある)
def min_distance(count: int) -> int:
    """星どうしの距離の下限。星が多いほど小さい。"""
    return 100 if count <= 8 else 80 if count <= 12 else 60 if count <= 16 else 50


_PATH_OK = re.compile(r"^[MLHVCQAZmlhvcqaz0-9eE+\-., ]+$")
_NUM = re.compile(r"-?\d+\.?\d*(?:[eE][-+]?\d+)?")


def art_problems(art: list, dots: list) -> list[str]:
    """作画が壊れていないか(線25〜70本・SVG の書式・はみ出し・点16個以下)。壊れた理由の一覧(空なら合格)。"""
    probs = []
    if not 25 <= len(art) <= 70:
        probs.append(f"{len(art)} strokes (25 to 70 allowed)")
    nums = []
    for a in art:
        d = a.get("d") if isinstance(a, dict) else None
        if not isinstance(d, str) or not _PATH_OK.match(d) or d.strip()[:1] not in "Mm":
            probs.append("a stroke has invalid path data")
            break
        nums += [float(t) for t in _NUM.findall(d)]
    if any(not -100 <= n <= 1100 for n in nums):
        probs.append("a stroke goes far outside the canvas")
    if len(dots) > 16:
        probs.append(f"{len(dots)} dots (16 allowed)")
    return probs


def _dist_pt_seg(p, a, b) -> float:
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    length = dx * dx + dy * dy
    u = 0 if length == 0 else max(0, min(1, ((p[0] - ax) * dx + (p[1] - ay) * dy) / length))
    return math.dist(p, (ax + u * dx, ay + u * dy))


def layout_problems(points: list, lines: list, count: int) -> list[str]:
    """
    配置が決まりを破っている所を、モデル自身の番号で文にする(やり直しの依頼にそのまま入れる)。空なら合格。
    番号・全部の星に点・40〜960 の内側・星どうしの距離・線の端・線の重複・線がほかの星の30以内を通らない・
    線の本数・1つにつながっている。
    """
    md = min_distance(count)
    pts = {}
    for p in points:
        try:
            pts[int(p["n"])] = (float(p["x"]), float(p["y"]))
        except (KeyError, TypeError, ValueError):
            return ["Every star needs a number n and coordinates x, y."]
    probs = []
    if sorted(pts) != list(range(count)) or len(points) != count:
        probs.append(f"The stars must be numbered 0 to {count - 1}, one each; you gave {sorted(int(p['n']) for p in points)}.")
    for n, (x, y) in sorted(pts.items()):
        if not (40 <= x <= 960 and 40 <= y <= 960):
            probs.append(f"Star {n} at ({x:g},{y:g}) is outside 40 to 960.")
    for (a, pa), (b, pb) in itertools.combinations(sorted(pts.items()), 2):
        d = math.dist(pa, pb)
        if d < md:
            probs.append(f"Stars {a} and {b} are only {d:.0f} apart; every two stars must be at least {md} apart.")
    seen = set()
    edges = []
    for line in lines:
        try:
            a, b = int(line["a"]), int(line["b"])
        except (KeyError, TypeError, ValueError):
            probs.append("Every line needs two star numbers a and b.")
            continue
        if a not in pts or b not in pts or a == b:
            probs.append(f"Line {a}-{b} does not join two different stars.")
            continue
        key = frozenset((a, b))
        if key in seen:
            probs.append(f"Line {a}-{b} is drawn twice.")
        seen.add(key)
        edges.append((a, b))
        for n, p in pts.items():
            if n not in (a, b):
                d = _dist_pt_seg(p, pts[a], pts[b])
                if d < 30:
                    probs.append(f"Line {a}-{b} passes {d:.0f} from star {n}; a line must stay at least 30 from every star it does not end at.")
    if not count - 1 <= len(lines) <= count + 4:
        probs.append(f"There are {len(lines)} lines; there must be {count - 1} to {count + 4}.")
    parent = {i: i for i in pts}

    def find(x):
        while parent[x] != x:
            x = parent[x]
        return x

    for a, b in edges:
        parent[find(a)] = find(b)
    groups: dict[int, list[int]] = {}
    for i in pts:
        groups.setdefault(find(i), []).append(i)
    if len(groups) > 1:
        probs.append("The figure is not one piece; these groups are not joined: "
                     + "; ".join(str(sorted(g)) for g in groups.values()) + ".")
    return probs


def assign_points(points: list, star_ids: list[str], core_id: str) -> dict[int, str]:
    """生まれるとき: 点の番号 -> 星。主星はいちばん上の点(同じ高さなら左)、残りは見つける段の順に上から順の点へ。"""
    order = sorted(points, key=lambda p: (float(p["y"]), float(p["x"])))
    rest = iter([i for i in star_ids if i != core_id])
    return {int(p["n"]): (core_id if k == 0 else next(rest)) for k, p in enumerate(order)}


def to_layout(points: list, lines: list, n2star: dict[int, str]) -> dict:
    """保存する形(番号の順に並べる。育つとき、この並び順が前の番号になる)。"""
    pts = sorted(points, key=lambda p: int(p["n"]))
    return {"points": [{"star_id": n2star[int(p["n"])], "name": p.get("name", ""), "x": p["x"], "y": p["y"]} for p in pts],
            "lines": [{"a": n2star[int(l["a"])], "b": n2star[int(l["b"])], "part": l.get("part", "")} for l in lines]}


# ------------------------------------------------------------------ 星の読み方・書き方
def _kids(star: dict) -> list[tuple[str, str, str]]:
    out = []
    for c in star.get("children") or []:
        if isinstance(c, dict):
            out.append((c.get("kind") or "", (c.get("attributes") or {}).get("strength") or "", c.get("title") or ""))
    return out


def star_line(s: dict) -> str:
    """実験と同じ1つの星の書き方(handle | 日付 | 名前 — 説明、子は 種類 (強さ): 名前)。"""
    kids = "\n".join(f"    - {k} ({st}): {t}" for k, st, t in s["kids"])
    return f"  {s['h']} | {s['day']} | {s['title']} — {s['desc']}" + (f"\n{kids}" if kids else "")


def _fetch_all(build, page: int = 1000) -> list[dict]:
    rows, start = [], 0
    while True:
        chunk = build().range(start, start + page - 1).execute().data or []
        rows += chunk
        if len(chunk) < page:
            return rows
        start += page


def load_state(sb, user_id: str) -> dict:
    """本人のチャットの星(生きているもの)、星雲・星座、メンバーを読む。"""
    stars = _fetch_all(lambda: sb.table("galaxy_stars").select("id,title,description,occurred_at,children,metadata")
                       .eq("user_id", user_id).eq("source", "chat").is_("deleted_at", "null").order("occurred_at").order("id"))
    chat = []
    for r in sorted(stars, key=lambda r: (r["occurred_at"][:10], r["id"])):
        meta = (r.get("metadata") or {}).get("galaxy_groups") or {}
        chat.append({"id": r["id"], "title": r["title"], "desc": r.get("description") or "", "day": r["occurred_at"][:10],
                     "kids": _kids(r), "meta": meta if isinstance(meta, dict) else {}})
    for k, s in enumerate(chat):
        s["h"] = f"S{k + 1:02d}"
    groups = sb.table("galaxy_groups").select("id,kind,slot,name,summary,shape,motif_en,art,layout,layout_version") \
        .eq("user_id", user_id).is_("deleted_at", "null").order("slot").execute().data or []
    members = []
    if groups:
        members = _fetch_all(lambda: sb.table("galaxy_group_members").select("group_id,star_id,role,joined_at")
                             .in_("group_id", [g["id"] for g in groups]).order("joined_at"))
    by_group = defaultdict(list)
    for m in members:
        by_group[m["group_id"]].append(m)
    for g in groups:
        g["members"] = by_group[g["id"]]
    all_slots = sb.table("galaxy_groups").select("kind,slot").eq("user_id", user_id).execute().data or []
    return {"chat": chat, "by_id": {s["id"]: s for s in chat}, "by_h": {s["h"]: s for s in chat},
            "nebulae": [g for g in groups if g["kind"] == "nebula"],
            "constellations": [g for g in groups if g["kind"] == "constellation"],
            "next_slot": {k: 1 + max([r["slot"] for r in all_slots if r["kind"] == k], default=-1) for k in ("nebula", "constellation")}}


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


# ------------------------------------------------------------------ LLM と記録
class Run:
    """1つの処理(1人の1回)の記録。LLM を呼ぶたびに galaxy_group_runs に1行。"""

    def __init__(self, sb, user_id: str):
        self.sb, self.user_id = sb, user_id
        self.total_cost = 0.0
        self.records: list = []
        self.log: list[str] = []

    async def call(self, kind: str, model: str, prompt_version: str, system: str, user: str, schema: dict,
                   max_tokens: int, group_id: Optional[str] = None, run_id: Optional[str] = None) -> dict:
        billing = BillingEngine(task_type="GALAXY_GROUPS")
        t0 = time.perf_counter()
        error, out, r = None, None, None
        try:
            r = await UnifiedLLM(billing).generate(model, [Message(role="system", content=system), Message(role="user", content=user)],
                                                   LLMOptions(output_type="json", json_schema=schema, temperature=0.0,
                                                              max_tokens=max_tokens, reasoning_effort=REASONING))
            out = r.output_json if isinstance(r.output_json, dict) else None
            if out is None:
                error = f"no JSON object ({getattr(r, 'finish_reason', '')})"
        except asyncio.CancelledError:
            raise
        except Exception as e:
            error = str(e)[:300]
        cost = round(sum(x.cost_usd for x in billing.records), 6)
        self.total_cost += cost
        self.records += billing.records
        result = {"seconds": round(time.perf_counter() - t0, 2), "output": out, **({"error": error} if error else {}),
                  "tokens": {"in": getattr(r, "input_tokens", None), "out": getattr(r, "output_tokens", None)}}
        row = {"user_id": self.user_id, "kind": kind, "group_id": group_id, "model": model,
               "prompt_version": prompt_version, "cost_usd": cost, "result": result}
        if run_id:
            await asyncio.to_thread(lambda: self.sb.table("galaxy_group_runs").update(row).eq("id", run_id).execute())
        else:
            await asyncio.to_thread(lambda: self.sb.table("galaxy_group_runs").insert(row).execute())
        if error:
            raise RuntimeError(f"{kind}: {error}")
        return out


def _strs(v) -> list[str]:
    return [x for x in v if isinstance(x, str)] if isinstance(v, list) else []


async def _mark(sb, user_id: str, key: str, verdicts: dict[str, str], prompt_version: str) -> None:
    if not verdicts:
        return
    at = _now()
    marks = [{"star_id": sid, "key": key, "value": {"verdict": v, "at": at, "prompt": prompt_version}} for sid, v in verdicts.items()]
    await asyncio.to_thread(lambda: sb.rpc("galaxy_mark_stars", {"p_user_id": user_id, "p_marks": marks}).execute())


async def _insert_group(sb, user_id: str, kind: str, slot: int, fields: dict, members: list[dict]) -> str:
    row = {"user_id": user_id, "kind": kind, "slot": slot, "origin": "pipeline", "born_at": _now(), **fields}
    g = await asyncio.to_thread(lambda: sb.table("galaxy_groups").insert(row).execute().data[0])
    if members:
        await asyncio.to_thread(lambda: sb.table("galaxy_group_members").insert(
            [{"group_id": g["id"], "kind": kind, "user_id": user_id, **m} for m in members]).execute())
    return g["id"]


async def _add_members(sb, user_id: str, kind: str, group_id: str, members: list[dict]) -> None:
    if members:
        await asyncio.to_thread(lambda: sb.table("galaxy_group_members").insert(
            [{"group_id": group_id, "kind": kind, "user_id": user_id, **m} for m in members]).execute())


# ------------------------------------------------------------------ 星雲
def nebula_user_prompt(st: dict, nebulae: list[dict], waiting: list[dict], new: list[dict]) -> str:
    p = ["NEBULAE:" + ("" if nebulae else " (none yet)")]
    for n in nebulae:
        mem = [m["star_id"] for m in n["members"] if m["star_id"] in st["by_id"]]
        turn = [m["star_id"] for m in n["members"] if m["role"] == "turn" and m["star_id"] in st["by_id"]]
        show = turn[:NEBULA_SHOW]
        show += [i for i in reversed(mem) if i not in show][:NEBULA_SHOW - len(show)]
        p += [f"{n['h']} | {n['name']} | {n['summary']} | {len(mem)} stars, for example:"] \
            + [star_line(st["by_id"][i]) for i in sorted(show, key=lambda i: st["by_id"][i]["h"])]
    p += ["", "WAITING STARS:" + ("" if waiting else " (none)")] + [star_line(s) for s in waiting]
    p += ["", "NEW STARS:"] + [star_line(s) for s in new]
    return "\n".join(p) + "\n"


def apply_nebula(out: dict, st: dict, nebulae: list[dict], waiting: list[dict], new: list[dict], log: list[str]) -> dict:
    """答えを確かめて、書く内容にする。おかしな部分は記録して捨てる(その星は待ちのまま)。"""
    by_h = st["by_h"]
    new_h = [s["h"] for s in new]
    pool = {s["h"] for s in waiting} | set(new_h)
    neb_by_h = {n["h"]: n for n in nebulae}
    placed: set[str] = set()
    joins: dict[str, list[str]] = defaultdict(list)
    for j in out.get("joins") or []:
        if not isinstance(j, dict):
            continue
        s, n = j.get("star"), j.get("nebula")
        if s in pool and s not in placed and n in neb_by_h:
            joins[neb_by_h[n]["id"]].append(by_h[s]["id"])
            placed.add(s)
        else:
            log.append(f"nebula join ignored: {j}")
    births = []
    for b in out.get("births") or []:
        if not isinstance(b, dict):
            continue
        m = [i for i in dict.fromkeys(_strs(b.get("members"))) if i in pool and i not in placed]
        days = {by_h[i]["day"] for i in m}
        name = (b.get("name") or "").strip() if isinstance(b.get("name"), str) else ""
        if len(m) >= NEBULA_MIN_STARS and len(days) >= NEBULA_MIN_DAYS and name:
            turn = set(_strs(b.get("turn")))
            births.append({"name": name, "summary": (b.get("summary") or "").strip() if isinstance(b.get("summary"), str) else "",
                           "members": [{"star_id": by_h[i]["id"], "role": "turn" if i in turn else "member"} for i in m]})
            placed |= set(m)
        else:
            log.append(f"nebula birth rejected by gate ({len(m)} stars, {len(days)} days): {name}")
    not_inner = (set(_strs(out.get("not_inner"))) & set(new_h)) - placed
    listed = placed | not_inner | set(_strs(out.get("waiting")))
    missing = [i for i in new_h if i not in listed]
    if missing:
        log.append(f"new stars not listed anywhere (kept waiting): {missing}")
    verdicts = {}
    for h in pool:
        sid = by_h[h]["id"]
        if h in placed:
            verdicts[sid] = "member"
        elif h in not_inner:
            verdicts[sid] = "not_inner"
        elif h in new_h:
            verdicts[sid] = "waiting"
    waiting_after = len([h for h in pool if h not in placed and h not in not_inner])
    return {"joins": dict(joins), "births": births, "verdicts": verdicts, "waiting_after": waiting_after}


async def run_nebula(run: Run, st: dict, marker_id: str) -> dict:
    sb, user_id = run.sb, run.user_id
    nebulae = st["nebulae"]
    for k, n in enumerate(nebulae, 1):
        n["h"] = f"N{k}"
    in_nebula = {m["star_id"] for n in nebulae for m in n["members"]}
    free = [s for s in st["chat"] if s["id"] not in in_nebula]
    new = [s for s in free if not s["meta"].get("nebula")]
    waiting = [s for s in free if (s["meta"].get("nebula") or {}).get("verdict") == "waiting"]
    if not new:
        return {"skipped": "no new stars"}
    system = _load_prompt("galaxy_nebula_step_prompt.txt") \
        .replace("{MIN_STARS}", str(NEBULA_MIN_STARS)).replace("{MIN_DAYS}", str(NEBULA_MIN_DAYS))
    user = nebula_user_prompt(st, nebulae, waiting, new)
    out = await run.call("nebula_step", NEBULA_MODEL, V_NEBULA, system, user, NEBULA_SCHEMA, NEBULA_MAX_OUT, run_id=marker_id)
    plan = apply_nebula(out, st, nebulae, waiting, new, run.log)
    for gid, sids in plan["joins"].items():
        await _add_members(sb, user_id, "nebula", gid, [{"star_id": s, "role": "member"} for s in sids])
    born = []
    for b in plan["births"]:
        gid = await _insert_group(sb, user_id, "nebula", st["next_slot"]["nebula"], {"name": b["name"], "summary": b["summary"]}, b["members"])
        st["next_slot"]["nebula"] += 1
        born.append({"id": gid, "name": b["name"], "summary": b["summary"], "stars": len(b["members"])})
    # 手で入れた星雲などで、判定の印が無いまま星雲に入っている星にも印を付ける
    for n in nebulae:
        for m in n["members"]:
            s = st["by_id"].get(m["star_id"])
            if s and not s["meta"].get("nebula"):
                plan["verdicts"].setdefault(s["id"], "member")
    await _mark(sb, user_id, "nebula", plan["verdicts"], V_NEBULA)
    return {"new": len(new), "waiting_before": len(waiting), "waiting_after": plan["waiting_after"],
            "joined": sum(len(v) for v in plan["joins"].values()), "born": born}


# ------------------------------------------------------------------ 星座
def _con_members_in_order(con: dict, st: dict) -> list[str]:
    return [m["star_id"] for m in con["members"] if m["star_id"] in st["by_id"]]


def find_user_prompt(st: dict, nebula_lines: list[str], cons: list[dict], free: list[dict]) -> str:
    p = ["NEBULAE:" + ("" if nebula_lines else " (none yet)")] + nebula_lines + [""]
    p += ["CONSTELLATIONS:" + ("" if cons else " (none yet)")]
    for c in cons:
        p += [f"{c['h']} | {c['summary']}" + (f" | shape: {c['shape']}" if c.get("shape") else "") + " | stars:"] \
            + [star_line(st["by_id"][i]) for i in _con_members_in_order(c, st)]
    p += ["", "STARS:"] + [star_line(s) for s in free]
    return "\n".join(p) + "\n"


def find_verdicts(out: dict, free: list[dict]) -> dict[str, str]:
    """見つける段に渡した星ごとの判定: action_stars に入っていれば action、入っていなければ not_action(次から渡さない)。"""
    action = set(_strs(out.get("action_stars")))
    return {s["id"]: ("action" if s["h"] in action else "not_action") for s in free}


def check_find_birth(b: dict, free_h: set[str], st: dict) -> tuple[Optional[dict], str]:
    """見つける段の誕生を、コードでも条件(5〜12個・3日以上・7日以上にまたがる・主星が仲間)で確かめる。"""
    m = [i for i in dict.fromkeys(_strs(b.get("members"))) if i in free_h]
    days = sorted({st["by_h"][i]["day"] for i in m})
    span = (date.fromisoformat(days[-1]) - date.fromisoformat(days[0])).days if days else 0
    why = []
    if not CON_MIN_STARS <= len(m) <= CON_MAX_STARS:
        why.append(f"{len(m)} stars")
    if len(days) < CON_MIN_DAYS or span < CON_MIN_SPAN_DAYS:
        why.append(f"{len(days)} days, span {span}")
    if b.get("main_star") not in m:
        why.append("main star not a member")
    for k in ("sentence", "shape"):
        if not isinstance(b.get(k), str) or not b[k].strip():
            why.append(f"no {k}")
    if why:
        return None, ", ".join(why)
    return {**b, "members": m}, ""


def shape_user_prompt(b: dict, st: dict, used: list[str]) -> str:
    stars = []
    for i in b["members"]:
        s = st["by_h"][i]
        kids = "; ".join(f"{k} ({stg}): {t}" for k, stg, t in s["kids"])
        stars.append(f"  {i}{' (main star)' if i == b['main_star'] else ''} | {s['day']} | {s['title']} — {s['desc']} | {kids}")
    return "\n".join([f"SENTENCE: {b['sentence']}", f"PROPOSED SHAPE: {b['shape']} — {b.get('shape_reason', '')}",
                      f"KIND: {b.get('kind', '')}", f"CENTER: {b.get('center', '')}", "STARS:", *stars,
                      "USED SHAPES: " + (", ".join(used) if used else "(none)")]) + "\n"


def place_user_prompt(motif: str, count: int, art: list, dots: list) -> str:
    strokes = "\n".join(f'{k + 1} [{a.get("w", "medium")}] {a.get("d", "")}' for k, a in enumerate(art))
    dts = " ".join(f'({d.get("x")},{d.get("y")})' for d in dots)
    return f"MOTIF: {motif}\nSTAR COUNT: {count}\nMIN STAR DISTANCE: {min_distance(count)}\n\nART:\n{strokes}\n\nDOTS: {dts}\n"


def _answer_text(ans: dict) -> str:
    return ("\n".join(f'{p.get("n")} {p.get("name", "")} ({p.get("x")},{p.get("y")})' for p in ans.get("points") or [])
            + "\nLINES: " + ", ".join(f'{l.get("a")}-{l.get("b")} {l.get("part", "")}' for l in ans.get("lines") or []))


async def repair_layout(run: Run, ans: dict, base_system: str, base_user: str, count: int,
                        group_id: Optional[str]) -> Optional[dict]:
    """決まりに落ちた配置を、違反を書いて luna に直させる(最大 PLACE_REPAIRS 回、毎回コードで測り直す)。"""
    system = base_system + _load_prompt("galaxy_constellation_place_repair_addon.txt")
    for k in range(PLACE_REPAIRS + 1):
        probs = layout_problems(ans.get("points") or [], ans.get("lines") or [], count)
        if not probs:
            return ans
        if k == PLACE_REPAIRS:
            run.log.append(f"layout still breaks the rules after {PLACE_REPAIRS} repairs: {probs}")
            return None
        user = base_user + "\nYOUR PREVIOUS ANSWER:\n" + _answer_text(ans) + "\n\nPROBLEMS:\n" + "\n".join(f"- {t}" for t in probs) + "\n"
        try:
            ans = await run.call("constellation_place", PLACE_MODEL, V_PLACE + "+repair", system, user, PLACE_SCHEMA,
                                 PLACE_MAX_OUT, group_id=group_id)
        except RuntimeError as e:
            run.log.append(f"repair failed: {e}")
            return None
    return None


async def birth_constellation(run: Run, st: dict, b: dict) -> Optional[dict]:
    """形 → 作画と配置(Terra)→ 必要ならやり直し → 書く。どこかで止まれば何も書かない。"""
    used = [c["shape"] for c in st["constellations"] if c.get("shape")]
    try:
        shape = await run.call("constellation_shape", SHAPE_MODEL, V_SHAPE, _load_prompt("galaxy_constellation_shape_prompt.txt"),
                               shape_user_prompt(b, st, used), SHAPE_SCHEMA, SHAPE_MAX_OUT)
    except RuntimeError as e:
        run.log.append(str(e))
        return None
    name, motif = shape.get("name"), shape.get("motif_en")
    if not (isinstance(name, str) and name.strip() and isinstance(motif, str) and motif.strip()):
        run.log.append(f"shape has no name or motif: {shape}")
        return None
    count = len(b["members"])
    user = f"MOTIF: {motif}\nSTAR COUNT: {count}\nMIN STAR DISTANCE: {min_distance(count)}\n"
    try:
        drawn = await run.call("constellation_draw", DRAW_MODEL, V_DRAW, _load_prompt("galaxy_constellation_draw_place_prompt.txt"),
                               user, DRAW_SCHEMA, DRAW_MAX_OUT)
    except RuntimeError as e:
        run.log.append(str(e))
        return None
    art, dots = drawn.get("art") or [], drawn.get("dots") or []
    bad_art = art_problems(art, dots)
    if bad_art:
        run.log.append(f"drawing rejected: {bad_art}")
        return None
    ans = await repair_layout(run, drawn, _load_prompt("galaxy_constellation_place_prompt.txt"),
                              place_user_prompt(motif, count, art, dots), count, None)
    if ans is None:
        return None
    ids = [st["by_h"][i]["id"] for i in b["members"]]
    core = st["by_h"][b["main_star"]]["id"]
    n2star = assign_points(ans["points"], ids, core)
    turn = {st["by_h"][i]["id"] for i in _strs(b.get("turn")) if i in st["by_h"]}
    fields = {"name": name.strip(), "summary": b["sentence"].strip(), "story": shape.get("story") or "",
              "shape": shape.get("shape") or b["shape"], "motif_en": motif,
              "art": {"art": art, "dots": dots}, "layout": to_layout(ans["points"], ans["lines"], n2star),
              "attrs": {"kind": b.get("kind"), "center": b.get("center"), "distance": shape.get("distance"),
                        "scenes": _strs(b.get("scenes"))}}
    members = [{"star_id": i, "role": "core" if i == core else ("turn" if i in turn else "member")} for i in ids]
    gid = await _insert_group(run.sb, run.user_id, "constellation", st["next_slot"]["constellation"], fields, members)
    st["next_slot"]["constellation"] += 1
    return {"id": gid, "name": fields["name"], "stars": count}


async def grow_constellation(run: Run, st: dict, con: dict, new_ids: list[str]) -> bool:
    """星が加わった星座を、絵はそのままで置き直す(luna)。通れば仲間と配置を書く。"""
    layout, art = con.get("layout") or {}, con.get("art") or {}
    old = [p for p in layout.get("points") or [] if p.get("star_id")]
    if not old or not art.get("art"):
        run.log.append(f"constellation {con['id']} has no layout or art to grow from")
        return False
    count = len(old) + len(new_ids)
    n2star = {k: p["star_id"] for k, p in enumerate(old)}
    star2n = {v: k for k, v in n2star.items()}
    for k, sid in enumerate(new_ids, len(old)):
        n2star[k] = sid
    prev = "\nPREVIOUS (" + str(len(old)) + " stars):\n" + "\n".join(
        f'{k} {p.get("name", "")} ({p["x"]},{p["y"]})' for k, p in enumerate(old)) + "\nPREVIOUS LINES: " + ", ".join(
        f'{star2n[l["a"]]}-{star2n[l["b"]]} {l.get("part", "")}' for l in layout.get("lines") or [] if l["a"] in star2n and l["b"] in star2n) + "\n"
    system = _load_prompt("galaxy_constellation_place_prompt.txt") + _load_prompt("galaxy_constellation_place_grow_addon.txt")
    user = place_user_prompt(con.get("motif_en") or con.get("shape") or "", count, art["art"], art.get("dots") or []) + prev
    try:
        ans = await run.call("constellation_place", PLACE_MODEL, V_PLACE + "+grow", system, user, PLACE_SCHEMA, PLACE_MAX_OUT, group_id=con["id"])
    except RuntimeError as e:
        run.log.append(str(e))
        return False
    ans = await repair_layout(run, ans, system, user, count, con["id"])
    if ans is None:
        return False
    await _add_members(run.sb, run.user_id, "constellation", con["id"], [{"star_id": s, "role": "member"} for s in new_ids])
    new_layout = to_layout(ans["points"], ans["lines"], n2star)
    await asyncio.to_thread(lambda: run.sb.table("galaxy_groups").update(
        {"layout": new_layout, "layout_version": (con.get("layout_version") or 1) + 1}).eq("id", con["id"]).execute())
    return True


async def run_constellations(run: Run, st: dict) -> dict:
    cons = st["constellations"]
    for k, c in enumerate(cons, 1):
        c["h"] = f"K{k}"
    in_con = {m["star_id"] for c in cons for m in c["members"]}
    # 前の回で「行動の星ではない」と判定した星は、もう渡さない
    free = [s for s in st["chat"] if s["id"] not in in_con
            and (s["meta"].get("constellation") or {}).get("verdict") != "not_action"]
    if not cons and len(free) < CON_MIN_STARS:
        return {"skipped": f"{len(free)} free stars"}
    neb_lines = [f"- {n['name']}: {n['summary']}" for n in st["nebulae"]]
    out = await run.call("constellation_find", FIND_MODEL, V_FIND, _load_prompt("galaxy_constellation_find_prompt.txt"),
                         find_user_prompt(st, neb_lines, cons, free), FIND_SCHEMA, FIND_MAX_OUT)
    await _mark(run.sb, run.user_id, "constellation", find_verdicts(out, free), V_FIND)
    free_h = {s["h"] for s in free}
    con_by_h = {c["h"]: c for c in cons}
    joins: dict[str, list[str]] = defaultdict(list)
    for j in out.get("joins") or []:
        if isinstance(j, dict) and j.get("star") in free_h and j.get("constellation") in con_by_h:
            joins[j["constellation"]].append(st["by_h"][j["star"]]["id"])
            free_h.discard(j["star"])
        else:
            run.log.append(f"constellation join ignored: {j}")
    grown = []
    for h, sids in joins.items():
        if await grow_constellation(run, st, con_by_h[h], sids):
            grown.append({"id": con_by_h[h]["id"], "added": len(sids)})
    born = None
    births = [b for b in out.get("births") or [] if isinstance(b, dict)]
    if len(births) > 1:
        run.log.append(f"{len(births)} births proposed; only the first is used")
    if births:
        b, why = check_find_birth(births[0], free_h, st)
        if b is None:
            run.log.append(f"constellation birth rejected ({why}): {births[0].get('sentence')}")
        else:
            born = await birth_constellation(run, st, b)
    return {"free": len(free), "action_stars": len(_strs(out.get("action_stars"))), "grown": grown, "born": born}


# ------------------------------------------------------------------ 1人分のタスク
async def _alert_waiting(user_id: str, waiting: int) -> None:
    from app.services.email_service import send_important_notification
    subject = f"[Learning Galaxy] {waiting} waiting stars for one user"
    body = (f"<p>The nebula step left <b>{waiting}</b> stars waiting (alert at {WAITING_ALERT}).</p>"
            f"<p>user: <code>{html_lib.escape(user_id)}</code></p>"
            "<p>See galaxy_group_runs (kind = nebula_step) for this user. Decision 2026-12-13: all waiting stars are sent "
            "to the LLM for now; how to trim them is decided after looking at the cause (TODO 19).</p>")
    await send_important_notification(ALERT_EMAIL, subject, body)


async def run_user(user_id: str) -> dict:
    """1人分: 星雲 → 星座。最初に nebula_step の行を作る(実行中の二重起動と、失敗が続いたときの連打を防ぐ印)。"""
    sb = get_supabase_client()
    marker = await asyncio.to_thread(lambda: sb.table("galaxy_group_runs").insert({
        "user_id": user_id, "kind": "nebula_step", "model": NEBULA_MODEL, "prompt_version": V_NEBULA,
        "cost_usd": 0, "result": {"status": "started"}}).execute().data[0])
    run = Run(sb, user_id)
    summary: dict[str, Any] = {"user_id": user_id}
    t0 = time.perf_counter()
    st = await asyncio.to_thread(load_state, sb, user_id)
    try:
        summary["nebula"] = await run_nebula(run, st, marker["id"])
    except Exception as e:
        summary["nebula"] = {"error": str(e)[:300]}
        print(f"⚠️ [galaxy-groups] nebula step failed for {user_id}: {e}")
    if summary["nebula"].get("skipped"):
        await asyncio.to_thread(lambda: sb.table("galaxy_group_runs").update(
            {"result": {"status": "skipped", **summary["nebula"]}}).eq("id", marker["id"]).execute())
    try:
        st = await asyncio.to_thread(load_state, sb, user_id)  # 星雲が生まれた後の状態で
        summary["constellation"] = await run_constellations(run, st)
    except Exception as e:
        summary["constellation"] = {"error": str(e)[:300]}
        print(f"⚠️ [galaxy-groups] constellation step failed for {user_id}: {e}")
    summary["log"] = run.log
    summary["cost_usd"] = round(run.total_cost, 6)
    summary["seconds"] = round(time.perf_counter() - t0, 2)
    try:
        if run.total_cost > 0:
            await asyncio.to_thread(lambda: sb.table("usage_records").insert({
                "user_id": user_id, "cost_usd": run.total_cost, "cost_breakdown": [vars(r) for r in run.records],
                "metadata": {"kind": "galaxy_groups", "charged": False, "nebula": summary.get("nebula"),
                             "constellation": summary.get("constellation")},
                "micro_credits_charged": 0}).execute())
    except Exception as e:
        print(f"⚠️ [galaxy-groups] failed to record cost for {user_id}: {e}")
    waiting = (summary.get("nebula") or {}).get("waiting_after") or 0
    if WAITING_ALERT and waiting >= WAITING_ALERT:
        print(f"⚠️ [galaxy-groups] {waiting} waiting stars for {user_id}")
        try:
            await _alert_waiting(user_id, waiting)
        except Exception as e:
            print(f"⚠️ [galaxy-groups] failed to send the waiting alert: {e}")
    print(f"🌌 [galaxy-groups] {json.dumps(summary, ensure_ascii=False, default=str)[:2000]}")
    return summary


def list_due_users(sb) -> list[str]:
    rows = sb.rpc("list_users_due_galaxy_groups", {
        "p_interval_days": INTERVAL_DAYS, "p_min_inner_stars": START_MIN_STARS,
        "p_min_days": START_MIN_DAYS, "p_max_count": PATROL_MAX_USERS}).execute().data or []
    return [r["user_id"] for r in rows]
