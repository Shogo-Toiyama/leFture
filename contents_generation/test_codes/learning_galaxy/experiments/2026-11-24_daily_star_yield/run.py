"""Does a user collect about 20 stars a day? (no LLM / no API spend)

Lecture stars  = number of lecture topics (1 topic = 1 star), read from Supabase.
Chat stars     = re-count of the 2026-11-22 named_star_count result (named stars +
                 one unnamed star per counted evidence), with the developer's expected
                 future usage multiplier (x1.5 / x2) applied.

Read-only. Only users in tools/experiment_privacy/allowlist.json are read.

Usage:
  .venv/bin/python contents_generation/test_codes/learning_galaxy/experiments/2026-11-24_daily_star_yield/run.py [--dry-run]
"""
import argparse
import json
import os
import statistics
from collections import Counter, defaultdict
from datetime import date, datetime, timedelta
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
STARS_JSON = HERE.parent / "2026-11-22_named_star_count" / "results" / "20261122_202024_stars.json"
ALLOWLIST = ROOT / "tools" / "experiment_privacy" / "allowlist.json"

FUTURE_T = "0.75"   # thresholds adopted in the 11-22 summary
REVISIT_T = "0.8"
CHAT_MULTIPLIERS = [1.0, 1.5, 2.0]
TARGET_PER_DAY = 20


def chat_counts():
    d = json.loads(STARS_JSON.read_text())
    meta = d["meta"]
    span = meta["chat_span_days"]
    named = 0
    unnamed = Counter()
    per_day = Counter()
    for s in d["stars"]:
        if s.get("dropped"):
            continue
        c = s["counts"]
        named += 1
        parts = {
            "own_words": c["own_words"],
            "emotion_strong": c["emotion_strong"],
            "experience": c["experience"],
            "future": c["future"][FUTURE_T],
            "revisit": c["revisit_days"][REVISIT_T],
        }
        unnamed.update(parts)
        per_day[s["date"]] += 1 + sum(parts.values())
    total_unnamed = sum(unnamed.values())
    variants = {
        "as_is": named + total_unnamed,
        # own_words currently ~= every utterance (11-22 finding #3); show the total without it too
        "without_own_words": named + total_unnamed - unnamed["own_words"],
    }
    return {
        "span_days": span,
        "date_range": meta["chat_date_range"],
        "threads": meta["threads"],
        "rounds": meta["rounds"],
        "named": named,
        "unnamed_breakdown": dict(unnamed),
        "unnamed_total": total_unnamed,
        "totals": variants,
        "active_days": len(per_day),
        "per_active_day_median": statistics.median(per_day.values()) if per_day else 0,
    }


def lecture_counts(client, users, window):
    out = {}
    for u in users:
        uid, label = u["user_id"], u["label"].split(" ")[0]
        lec = (
            client.table("lectures")
            .select("id, lecture_datetime, created_at, deleted_at")
            .eq("user_id", uid)
            .execute()
            .data
        )
        lec = [x for x in lec if x["deleted_at"] is None]
        topics = (
            client.table("lecture_topics")
            .select("lecture_id, deleted_at")
            .eq("user_id", uid)
            .execute()
            .data
        )
        tcount = Counter(t["lecture_id"] for t in topics if t["deleted_at"] is None)
        rows = []
        for x in lec:
            ts = x["lecture_datetime"] or x["created_at"]
            day = datetime.fromisoformat(ts.replace("Z", "+00:00")).date()
            rows.append({"day": day, "topics": tcount.get(x["id"], 0)})
        analysed = [r for r in rows if r["topics"] > 0]
        if not analysed:
            out[label] = {"lectures": len(rows), "analysed": 0}
            continue
        days = sorted(r["day"] for r in analysed)
        span = (days[-1] - days[0]).days + 1
        tpl = [r["topics"] for r in analysed]
        weekly = Counter(r["day"].isocalendar()[:2] for r in analysed)
        res = {
            "lectures": len(rows),
            "analysed": len(analysed),
            "not_analysed": len(rows) - len(analysed),
            "first_day": days[0].isoformat(),
            "last_day": days[-1].isoformat(),
            "span_days": span,
            "active_days": len(set(days)),
            "topics_total": sum(tpl),
            "topics_per_lecture_mean": round(statistics.mean(tpl), 2),
            "topics_per_lecture_median": statistics.median(tpl),
            "topics_per_lecture_min_max": [min(tpl), max(tpl)],
            "lectures_per_week_median": statistics.median(weekly.values()),
            "weeks_with_lectures": len(weekly),
            "topics_per_span_day": round(sum(tpl) / span, 2),
        }
        if window:
            w0, w1 = window
            in_w = [r for r in analysed if w0 <= r["day"] <= w1]
            wdays = (w1 - w0).days + 1
            res["window"] = {
                "range": [w0.isoformat(), w1.isoformat()],
                "days": wdays,
                "lectures": len(in_w),
                "topics": sum(r["topics"] for r in in_w),
                "topics_per_day": round(sum(r["topics"] for r in in_w) / wdays, 2),
            }
        out[label] = res
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true", help="chat side only, no Supabase reads")
    args = ap.parse_args()

    chat = chat_counts()
    w0, w1 = (date.fromisoformat(x) for x in chat["date_range"])
    span = chat["span_days"]

    print("== chat (2026-11-22 result, re-counted) ==")
    print(json.dumps(chat, ensure_ascii=False, indent=1))
    if args.dry_run:
        print("dry-run: skipped Supabase")
        return

    from dotenv import load_dotenv
    from supabase import create_client

    load_dotenv(ROOT / "lefture_backend" / ".env")
    client = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    users = json.loads(ALLOWLIST.read_text())["users"]
    lectures = lecture_counts(client, users, (w0, w1))
    print("== lectures ==")
    print(json.dumps(lectures, ensure_ascii=False, indent=1))

    # Developer, same window as the chat data
    dev_lec_per_day = lectures["developer"]["window"]["topics_per_day"]
    scen = []
    for variant, total in chat["totals"].items():
        for m in CHAT_MULTIPLIERS:
            chat_day = total / span * m
            scen.append({
                "chat_variant": variant,
                "chat_multiplier": m,
                "chat_per_day": round(chat_day, 2),
                "lecture_per_day": dev_lec_per_day,
                "total_per_day": round(chat_day + dev_lec_per_day, 2),
                "pct_of_target": round((chat_day + dev_lec_per_day) / TARGET_PER_DAY * 100),
            })
    print("== developer scenarios (per calendar day) ==")
    for s in scen:
        print(s)

    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    (HERE / "results").mkdir(exist_ok=True)
    out = HERE / "results" / f"{ts}_yield.json"
    out.write_text(json.dumps({
        "timestamp": ts, "target_per_day": TARGET_PER_DAY,
        "chat": chat, "lectures": lectures, "developer_scenarios": scen,
    }, ensure_ascii=False, indent=1, default=str))
    print("saved", out.relative_to(ROOT))


if __name__ == "__main__":
    main()
