"""Nebula experiment (plan 06, phase 8): the plan's 6-1 to 6-3 as code, on stored embeddings. No LLM, no embedding calls.

6-1 decide:   agglomerative clustering of CHAT parent stars, average linkage on cosine distance, each star weighted by its
              strongest child (strong 1.0 / medium 0.8 / weak 0.5). A cluster is a nebula candidate when it has
              >= MIN_CHAT chat parents on >= MIN_DAYS different days.
6-2 compose:  add stars of any source (lecture stars of all time, not only the window). A lecture star joins when it is "stuck" (a chat star of the nebula was born in a
              thread started from that lecture, chat_threads.context_lecture_id) or "near" (cosine to the nebula centre
              >= TAU). Lecture stars are capped at LECT_CAP of the nebula and COURSE_CAP per course.
6-3 grow:     replay the days in order; recluster every day; a new cluster that overlaps an existing nebula by >= half of
              its chat stars is the same nebula (stars are added, never removed).

  .venv/bin/python <this> fetch --user dev --since 2026-11-13   read-only DB query -> inputs/<user>.json (git-ignored)
  .venv/bin/python <this> run --user dev [--t 0.30] [--tau 0.70]  cluster, compose, grow -> results/<stamp>_<user>.md
"""
import argparse
import json
import math
import os
import pathlib
import sys
from collections import Counter, defaultdict
from datetime import datetime

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[4]
USERS = {"dev": "5be0566d-9b7a-499f-b7d2-f1c736fd5082"}  # the developer (in tools/experiment_privacy/allowlist.json)
STRENGTH_W = {"strong": 1.0, "medium": 0.8, "weak": 0.5}
MIN_CHAT, MIN_DAYS = 4, 2          # plan 6-1 (provisional)
LECT_CAP, COURSE_CAP = 0.4, 0.2    # plan 6-2 (provisional)


# ------------------------------------------------------------------ data
def fetch(user, since):
    sys.path.insert(0, str(ROOT))
    from dotenv import load_dotenv
    load_dotenv(ROOT / "lefture_backend" / ".env")
    from supabase import create_client
    c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    uid = USERS[user]
    # plan 6-1 decides from recent chat stars; 6-2 composes from ALL stars, so lecture stars are read without a window
    sel = "id,title,description,source,source_id,occurred_at,children,embedding"
    base = lambda: c.table("galaxy_stars").select(sel).eq("user_id", uid).is_("deleted_at", "null")
    rows = (base().eq("source", "chat").gte("occurred_at", since).order("occurred_at").execute().data
            + base().eq("source", "lecture").order("occurred_at").execute().data)
    thread_ids = list({r["source_id"] for r in rows if r["source"] == "chat" and r["source_id"]})
    lecture_ids = list({r["source_id"] for r in rows if r["source"] == "lecture" and r["source_id"]})
    threads = c.table("chat_threads").select("id,context_lecture_id").in_("id", thread_ids).execute().data if thread_ids else []
    lectures = c.table("lectures").select("id,course_id").in_("id", lecture_ids).execute().data if lecture_ids else []
    t_ctx = {t["id"]: t["context_lecture_id"] for t in threads}
    l_course = {l["id"]: l["course_id"] for l in lectures}
    stars = []
    for r in rows:
        emb = json.loads(r["embedding"]) if isinstance(r["embedding"], str) else r["embedding"]
        if not emb:
            continue
        kids = r["children"] or []
        w = max([STRENGTH_W.get((k.get("attributes") or {}).get("strength"), 0.8) for k in kids] or [0.8])
        stars.append({"id": r["id"], "title": r["title"], "desc": r.get("description") or "", "theme": None, "source": r["source"], "day": r["occurred_at"][:10], "w": w,
                      "kids": [f'{k.get("kind")}:{(k.get("attributes") or {}).get("strength")}:{k.get("title")}' for k in kids],
                      "context_lecture": t_ctx.get(r["source_id"]) if r["source"] == "chat" else None,
                      "lecture": r["source_id"] if r["source"] == "lecture" else None,
                      "course": l_course.get(r["source_id"]) if r["source"] == "lecture" else None,
                      "emb": emb})
    out = HERE / "inputs" / f"{user}.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(json.dumps({"user": user, "since": since, "stars": stars}, ensure_ascii=False), encoding="utf-8")
    print(f"wrote {out.name}: {Counter(s['source'] for s in stars)}")


# ------------------------------------------------------------------ math
def unit(v):
    n = math.sqrt(sum(x * x for x in v)) or 1.0
    return [x / n for x in v]


def cos(a, b):
    return sum(x * y for x, y in zip(a, b))


def centre(members):
    d = len(members[0]["u"])
    acc = [0.0] * d
    for s in members:
        for i, x in enumerate(s["u"]):
            acc[i] += s["w"] * x
    return unit(acc)


def cluster(chat, t):
    """Weighted average linkage; merge while the closest pair is nearer than t (cosine distance). Returns (clusters, merges)."""
    n = len(chat)
    d = [[1 - cos(chat[i]["u"], chat[j]["u"]) for j in range(n)] for i in range(n)]
    groups = {i: [i] for i in range(n)}
    merges = []

    def link(a, b):
        num = den = 0.0
        for i in groups[a]:
            for j in groups[b]:
                ww = chat[i]["w"] * chat[j]["w"]
                num += ww * d[i][j]; den += ww
        return num / den

    while len(groups) > 1:
        keys = list(groups)
        best = min(((link(a, b), a, b) for x, a in enumerate(keys) for b in keys[x + 1:]), key=lambda z: z[0])
        if best[0] > t:
            break
        _, a, b = best
        merges.append((round(best[0], 3), [chat[i]["title"] for i in groups[a]], [chat[i]["title"] for i in groups[b]]))
        groups[a] += groups.pop(b)
    return [[chat[i] for i in g] for g in groups.values()], merges


def is_candidate(members):
    return len(members) >= MIN_CHAT and len({s["day"] for s in members}) >= MIN_DAYS


def compose(members, lectures, tau):
    """Plan 6-2: add lecture stars that are stuck or near, under the caps. Returns [(star, reason, cos)]."""
    c = centre(members)
    stuck_ids = {s["context_lecture"] for s in members if s["context_lecture"]}
    cand = []
    for l in lectures:
        sim = cos(c, l["u"])
        if l["lecture"] in stuck_ids:
            cand.append((0, -sim, l, "stuck", sim))
        elif sim >= tau:
            cand.append((1, -sim, l, "near", sim))
    cand.sort(key=lambda z: (z[0], z[1]))
    chosen, per_course = [], Counter()
    for _, _, l, why, sim in cand:
        total = len(members) + len(chosen) + 1
        if (len(chosen) + 1) / total > LECT_CAP:
            break
        if l["course"] and (per_course[l["course"]] + 1) / total > COURSE_CAP:
            continue
        chosen.append((l, why, sim)); per_course[l["course"]] += 1
    return chosen, c


# ------------------------------------------------------------------ run
def run(user, t, tau):
    data = json.loads((HERE / "inputs" / f"{user}.json").read_text(encoding="utf-8"))
    stars = data["stars"]
    for s in stars:
        s["u"] = unit(s["emb"])
    chat = [s for s in stars if s["source"] == "chat"]
    lectures = [s for s in stars if s["source"] == "lecture"]
    L = [f"# 星雲の実験: user={user}（{data['since']} 以降）、t={t}、τ={tau}", "",
         f"チャットの星 {len(chat)}（{len({s['day'] for s in chat})}日）、講義の星 {len(lectures)}。LLM・embedding の呼び出しなし（DB の embedding を使用）。",
         f"最小の大きさ: チャットの親 {MIN_CHAT}個・{MIN_DAYS}日。講義の上限 {int(LECT_CAP*100)}%・1コース {int(COURSE_CAP*100)}%。", ""]

    # distances, to choose t: nearest neighbour of each chat star
    nn = sorted(round(min(1 - cos(a["u"], b["u"]) for b in chat if b is not a), 3) for a in chat)
    L += ["## 距離の分布（参考）", f"各チャットの星から最も近い星までの距離（1−cos）: 最小 {nn[0]}、中央 {nn[len(nn)//2]}、最大 {nn[-1]}", ""]

    clusters, merges = cluster(chat, t)
    L += ["## 6-1 まとめる（最後の日まで全部）", "", "結合の順（距離、A ＋ B）:", ""]
    for dist, a, b in merges:
        L.append(f"- {dist}: {' / '.join(a)}  ＋  {' / '.join(b)}")
    L.append("")
    cands = [m for m in clusters if is_candidate(m)]
    L.append(f"まとまり {len(clusters)} 個のうち、星雲の候補（{MIN_CHAT}個・{MIN_DAYS}日以上）は {len(cands)} 個。")
    L.append("")
    for k, m in enumerate(sorted(cands, key=len, reverse=True), 1):
        chosen, c = compose(m, lectures, tau)
        L.append(f"### 候補 {k}: チャットの星 {len(m)}個・{len({s['day'] for s in m})}日"
                 + (f"（正解のテーマ: {dict(Counter(s.get('theme') or '-' for s in m))}）" if "theme" in m[0] else ""))
        for s in sorted(m, key=lambda s: s["day"]):
            L.append(f"- {s['day']} [w {s['w']}]{' [' + (s.get('theme') or '-') + ']' if 'theme' in s else ''} {s['title']} — {', '.join(s['kids'])}")
        L.append("")
        L.append("6-2 で足す講義の星:" + ("" if chosen else " なし"))
        for l, why, sim in chosen:
            L.append(f"- {why} (cos {sim:.3f}) [{l['course']}] {l['title']}")
        near_all = sorted(((cos(c, l["u"]), l["title"], l["course"]) for l in lectures), reverse=True)
        L.append("（参考: 中心に近い講義の上位5: " + "、".join(f"{s:.3f} [{co}] {ti}" for s, ti, co in near_all[:5])
                 + f"。全講義の範囲 {near_all[-1][0]:.3f}〜{near_all[0][0]:.3f}）")
        L.append("")
    rest = [s for m in clusters if not is_candidate(m) for s in m]
    L.append(f"候補にならなかったチャットの星 {len(rest)}個: " + "、".join(s["title"] + (f"[{s.get('theme') or '-'}]" if "theme" in s else "") for s in rest))
    L.append("")

    # 6-3 growth: replay day by day
    L += ["## 6-3 育ち方（日ごとに再計算）", ""]
    nebulae = []  # [{"ids": set(chat ids), "born": day}]
    for day in sorted({s["day"] for s in chat}):
        upto = [s for s in chat if s["day"] <= day]
        if len(upto) < 2:
            continue
        cl, _ = cluster(upto, t)
        for m in cl:
            if not is_candidate(m):
                continue
            ids = {s["id"] for s in m}
            hit = next((n for n in nebulae if len(ids & n["ids"]) >= len(ids) / 2), None)
            if hit:
                hit["ids"] |= ids
            else:
                nebulae.append({"ids": set(ids), "born": day})
        by_id = {s["id"]: s for s in chat}
        L.append(f"- {day}: チャットの星 {len(upto)}個 → 星雲 {len(nebulae)}個 "
                 + str([f"{len(n['ids'])}{'(' + Counter(by_id[i].get('theme') or '-' for i in n['ids']).most_common(1)[0][0] + ')' if 'theme' in chat[0] else ''}" for n in nebulae]))
    L.append("")
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    out = HERE / "results" / f"{stamp}_{user}_t{t}_tau{tau}.md"
    out.write_text("\n".join(L) + "\n", encoding="utf-8")
    print(out.name); print("\n".join(L))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["fetch", "run"])
    ap.add_argument("--user", default="dev")
    ap.add_argument("--since", default="2026-11-13")
    ap.add_argument("--t", type=float, default=0.30)
    ap.add_argument("--tau", type=float, default=0.70)
    a = ap.parse_args()
    fetch(a.user, a.since) if a.cmd == "fetch" else run(a.user, a.t, a.tau)


if __name__ == "__main__":
    main()
