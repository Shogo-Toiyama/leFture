"""
ステップ0の続き: スレッドを「勉強(課題・授業の復習)」と「相談・雑談」に分け、それぞれで
  - 本人の発言のうち星になる割合(Y / Y+B)
  - 星の数の見積もり(親・子の数。下の STARS は Claude が Y のメッセージを1件ずつ読んで数えた手作業の見積もり。LLM の出力ではない)
  - 1スレッドあたり・100発言あたりの星の数
  - 相談・雑談の割合が増えたときの 100発言あたりの星の数
を出す。LLM は呼ばない。

スレッドの分け方は、スレッドの題名と中身から、そのスレッドの主な目的で決めた(下の CONSULT)。
迷ったもの(BORDER)は、逆のグループに入れたときの値も出す。
"""
import json
import statistics
from collections import Counter, OrderedDict
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[4]
msgs = json.load(open(HERE / "inputs" / "messages.json"))
labels = {l["idx"]: l["label"] for l in json.load(open(HERE / "labels.json"))}

# スレッドの並び順(messages.json の出てくる順)の番号。相談・雑談 = 主な目的が「自分の話・進路・気持ち・雑談」のスレッド
CONSULT = {0, 2, 6, 12, 16, 23, 27, 36, 39}
BORDER = {2: "聖書の説明を聞いたあと宗教の誘いを相談(前半は知識の質問)", 9: "励ましを求めて始まるが、中身は課題の相談(勉強に入れた)",
          27: "テスト勉強の不安を話す3往復(相談に入れた)", 0: "あいさつ中心(自己紹介の一言のみ)",
          36: "開発者がスクロールのテスト用に長文を出させた雑談で、本当の雑談とは言いにくい"}

# Y / B のメッセージ(番号) -> (親の数, 子の数)。Claude の手作業の見積もり。B は「1親＋子1」と仮定(星になる場合)
STARS_Y = {2: (2, 2), 3: (1, 2), 30: (1, 2), 62: (1, 1), 63: (1, 3), 80: (1, 2), 81: (1, 1), 82: (1, 1), 84: (1, 1), 117: (1, 2),
           144: (1, 2), 145: (1, 2), 222: (1, 2), 223: (1, 1), 225: (1, 3), 226: (1, 2), 227: (1, 1), 228: (1, 1), 278: (1, 1),
           478: (1, 2), 479: (1, 1)}
STAR_B = (1, 1)


def stars_of(i, mode):
    if labels[i] == "Y":
        p, c = STARS_Y[i]
        return p + c
    if labels[i] == "B" and mode == "Y+B":
        return STAR_B[0] + STAR_B[1]
    return 0


threads = OrderedDict()
for i, m in enumerate(msgs):
    threads.setdefault(m["thread_id"], {"title": m["thread_title"], "idx": [], "date": m["created_at"][:10]})["idx"].append(i)
tlist = list(threads.values())


def summarize(thread_ids):
    idx = [i for t in thread_ids for i in tlist[t]["idx"]]
    n = len(idx)
    out = {"threads": len(thread_ids), "user_messages": n,
           "messages_per_thread_median": statistics.median(len(tlist[t]["idx"]) for t in thread_ids) if thread_ids else None}
    for mode in ("Y", "Y+B"):
        ok = [i for i in idx if labels[i] == "Y" or (mode == "Y+B" and labels[i] == "B")]
        st = sum(stars_of(i, mode) for i in idx)
        per_thread = [sum(stars_of(i, mode) for i in tlist[t]["idx"]) for t in thread_ids]
        out[mode] = {
            "star_messages": len(ok), "share_of_messages": round(len(ok) / n, 4) if n else None,
            "threads_with_a_star": sum(1 for x in per_thread if x > 0), "stars": st,
            "stars_per_100_messages": round(100 * st / n, 1) if n else None,
            "stars_per_thread_mean": round(st / len(thread_ids), 2) if thread_ids else None,
            "stars_per_thread_median": statistics.median(per_thread) if per_thread else None,
        }
    return out


all_ids = list(range(len(tlist)))
study = [t for t in all_ids if t not in CONSULT]
consult = sorted(CONSULT)
res = {"at": datetime.now().isoformat(timespec="seconds"),
       "grouping": {"consult_thread_numbers": consult, "border": BORDER,
                    "consult_titles": [tlist[t]["title"] for t in consult]},
       "study": summarize(study), "consult": summarize(consult), "all": summarize(all_ids)}

# 感度: 迷ったものを動かしたとき
alt = {}
for name, moved in {"36 を除く(スクロール用のテスト雑談)": ({36}, "drop"), "0 と 36 を除く(あいさつ・テスト雑談)": ({0, 36}, "drop"),
                    "2・27 を勉強に移す": ({2, 27}, "to_study"), "9 を相談に移す": ({9}, "to_consult")}.items():
    ids, kind = moved
    c = [t for t in consult if t not in ids] if kind in ("drop", "to_study") else consult + sorted(ids)
    s = [t for t in study if kind != "to_consult" or t not in ids] + (sorted(ids) if kind == "to_study" else [])
    alt[name] = {"consult": summarize(sorted(c))["Y+B"] | {"user_messages": summarize(sorted(c))["user_messages"]},
                 "study": summarize(s)["Y+B"]}
res["sensitivity_Y+B"] = alt

# 相談・雑談の発言の割合が変わったときの、100発言あたりの星(同じ発言あたりの割合のまま、混ぜ方だけを変える)
mix = {}
for mode in ("Y", "Y+B"):
    ps, pc = res["study"][mode]["stars_per_100_messages"], res["consult"][mode]["stars_per_100_messages"]
    mix[mode] = {f"consult_{int(s*100)}%": round((1 - s) * ps + s * pc, 1) for s in (0.05, 0.10, 0.25, 0.5, 0.75)}
res["stars_per_100_messages_by_consult_share"] = mix
res["current_consult_share_of_messages"] = round(res["consult"]["user_messages"] / res["all"]["user_messages"], 3)

# 日あたり(期間 = 最初のスレッド〜最後のスレッドの日付)
d0, d1 = datetime.fromisoformat(tlist[0]["date"]), datetime.fromisoformat(tlist[-1]["date"])
res["days_span"] = (d1 - d0).days + 1
for g in ("study", "consult", "all"):
    for mode in ("Y", "Y+B"):
        res[g][mode]["stars_per_day"] = round(res[g][mode]["stars"] / res["days_span"], 2)

print(json.dumps(res, ensure_ascii=False, indent=1))
p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_by_thread_kind.json"
p.write_text(json.dumps(res, ensure_ascii=False, indent=1))
print("saved", p.relative_to(REPO_ROOT))
