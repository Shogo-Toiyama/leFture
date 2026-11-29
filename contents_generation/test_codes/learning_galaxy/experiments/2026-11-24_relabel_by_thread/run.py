"""Re-label every piece of evidence from the 2026-11-22 named-star run and re-count per thread.
No LLM / API. Labels were assigned by Claude reading each quote (labels.txt, one char per evidence,
in the order of stars -> evidence in 20261122_202024_stars.json). Edit labels.txt to override.

K = the student's own thought / curiosity / experience / feeling about self or life / value / future  (counts)
B = borderline: own reasoning or restated understanding while doing the task, or a plain content question (shown separately)
D = task progress, request to the AI, quick reaction ("できた", "難しい", "次へ"), lookup, code           (does not count)

Counting rule (same as 11-22): own_words = distinct rounds of counted evidence; emotion_strong = distinct rounds with
reaction=strong; experience = distinct rounds with is_experience. future / revisit are kept as computed on 11-22
(they are per star, from embeddings). A named star with no counted evidence left is removed with all its unnamed stars.
"""
import json
from collections import OrderedDict
from pathlib import Path

HERE = Path(__file__).resolve().parent
SRC = HERE.parent / "2026-11-22_named_star_count" / "results" / "20261122_202024_stars.json"
FT, RT = "0.75", "0.8"

d = json.loads(SRC.read_text())
labels = "".join((HERE / "labels.txt").read_text().split())
ev_all = [(s, e) for s in d["stars"] if not s.get("dropped") for e in s["evidence"]]
assert len(labels) == len(ev_all), (len(labels), len(ev_all))
lab = {id(e): labels[i] for i, (s, e) in enumerate(ev_all)}

def count(keep):
    th = OrderedDict()
    for t in d["threads"]:
        th[t["thread_id"]] = {"title": t["title"], "rounds": t["rounds"], "named": 0, "stars": 0,
                              "own": 0, "strong": 0, "exp": 0, "future": 0, "revisit": 0,
                              "named_before": 0, "stars_before": 0}
    for s in d["stars"]:
        if s.get("dropped"):
            continue
        r = th[s["thread_id"]]
        c = s["counts"]
        r["named_before"] += 1
        r["stars_before"] += 1 + c["own_words"] + c["emotion_strong"] + c["experience"] + c["future"][FT] + c["revisit_days"][RT]
        ev = [e for e in s["evidence"] if lab[id(e)] in keep and e["grounding"] != "inferred"]
        if not ev:
            continue
        own = len({e["round"] for e in ev if e["initiative"] == "user"})
        strong = len({e["round"] for e in ev if e["reaction"] == "strong"})
        exp = len({e["round"] for e in ev if e["is_experience"]})
        r["named"] += 1
        r["own"] += own; r["strong"] += strong; r["exp"] += exp
        r["future"] += c["future"][FT]; r["revisit"] += c["revisit_days"][RT]
        r["stars"] += 1 + own + strong + exp + c["future"][FT] + c["revisit_days"][RT]
    return th

strict, lenient = count({"K"}), count({"K", "B"})
from collections import Counter
print("label totals:", dict(Counter(labels)))
print(f"{'thread':<34}{'rds':>4} | {'11-22':>5} | {'K only':>6} {'K+B':>5} | named(11-22/K/K+B)")
rows = []
for k in strict:
    a, b, c = strict[k], lenient[k], strict[k]
    rows.append((a["title"], a["rounds"], a["stars_before"], a["stars"], b["stars"], a["named_before"], a["named"], b["named"]))
rows.sort(key=lambda r: -r[1])
for r in rows:
    print(f"{r[0][:30]:<34}{r[1]:>4} | {r[2]:>5} | {r[3]:>6} {r[4]:>5} | {r[5]}/{r[6]}/{r[7]}")
tot = lambda i: sum(r[i] for r in rows)
print(f"{'TOTAL':<34}{tot(1):>4} | {tot(2):>5} | {tot(3):>6} {tot(4):>5} | {tot(5)}/{tot(6)}/{tot(7)}")
span = d["meta"]["chat_span_days"]
print("per day (54d):", round(tot(2)/span, 2), round(tot(3)/span, 2), round(tot(4)/span, 2))
for name, th in (("K", strict), ("K+B", lenient)):
    print(name, "unnamed breakdown:", {k: sum(v[k] for v in th.values()) for k in ("own", "strong", "exp", "future", "revisit")})
json.dump({"labels_total": dict(Counter(labels)), "rows": rows, "strict": strict, "lenient": lenient},
          open(HERE / "results" / "20261124_relabel.json", "w"), ensure_ascii=False, indent=1)
