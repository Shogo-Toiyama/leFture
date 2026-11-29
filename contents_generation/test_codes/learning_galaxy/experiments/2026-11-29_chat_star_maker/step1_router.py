"""
ステップ1: ルーターの generate_star(13件・B-strict の1設定。PLAN.md)。
本番のルータープロンプトの「### LAST」の前に prompts/router_star_section_strict.txt を差し込み、
本番の ROUTER_SCHEMA に star_reason と generate_star を足す。入力は本番と同じ形(router_reasoning_eval/run_eval.build_input)。
--base を付けると、同じ13件を本番のプロンプト・スキーマ(star の項目なし)でも流し、レイテンシ・トークンの差だけを見る。

  .venv/bin/python <this> --dry-run          # API なし。入力を組んでトークン数と見積もり費用を出す
  .venv/bin/python <this> [--base]           # 実行
"""
import argparse
import asyncio
import copy
import json
import sys
import time
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[4]
sys.path.insert(0, str(REPO_ROOT / "contents_generation" / "test_codes" / "router_reasoning_eval"))
import run_eval as base_eval  # noqa: E402  (lefture_backend への path と .env の読み込みもここで済む)
from run_eval import create_client, os  # noqa: E402

from app.services import chat_service as cs  # noqa: E402
from app.services.chat_attachments import estimate_tokens  # noqa: E402
from app.services.helpers.helpers import _load_prompt  # noqa: E402
from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM  # noqa: E402

# messages.json の番号 -> (期待: True / False / None=どちらでもよい, 一言)
CASES = {
    63: (True, "Y 受験期〜今・自責"), 225: (True, "Y ものづくり・起業の不安"), 3: (True, "Y CSが合うか・気づき"),
    228: (True, "Y(intent は learning)プロダクトエンジニア"),
    78: (True, "B 論文5本(生活の状況。v3 から True)"), 216: (True, "B テストが終わった(大事だった節目。v3 から True)"), 77: (False, "B 自力でできた(課題中の反応。v3 から False)"),
    98: (False, "N 「ううう、難しい」(intent personal)"), 423: (False, "N AI の名前を教える雑談"),
    134: (False, "N 「一個もわからない」"), 133: (False, "N セットアップ完了の報告"),
    110: (False, "N 長い宿題の貼り付け"), 0: (False, "N あいさつ"),
}
SECTION_NAME = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--section=")), "strict")
SECTION = (HERE / "prompts" / f"router_star_section_{SECTION_NAME}.txt").read_text(encoding="utf-8")
# Gemini 3.1 Flash-Lite の単価(第三者サイト経由。見積もり用): 入力 $0.25 / 出力 $1.50(100万トークンあたり)
RATE_IN, RATE_OUT = 0.25e-6, 1.50e-6


def make_system() -> str:
    prod = _load_prompt("chat_router_prompt.txt")
    marker = "### LAST\n"
    assert prod.count(marker) == 1
    a = prod.index(marker)
    return prod[:a] + SECTION.rstrip("\n") + "\n\n" + prod[a:]


def make_schema() -> dict:
    s = copy.deepcopy(cs.ROUTER_SCHEMA)
    add = json.load(open(HERE / "prompts" / "router_star_schema_addition.json"))
    add.pop("_comment", None)
    props = s["properties"]
    props.update(add)
    order = ["intent", "user_goal", "retrieval_reason", "needs_retrieval", "reasoning_level",
             "star_reason", "generate_star", "reply_language", "thread_title"]
    assert set(order) == set(props), set(props) ^ set(order)
    s["properties"] = {k: props[k] for k in order}
    s["required"] = [k for k in order]
    return s


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--base", action="store_true", help="同じ13件を本番のプロンプト(星の項目なし)でも流す")
    ap.add_argument("--ids", default="", help="CASES の番号をカンマ区切りで(既定: 全部)")
    ap.add_argument("--section", default="strict", help="prompts/router_star_section_<name>.txt")
    a = ap.parse_args()

    msgs = json.load(open(HERE / "inputs" / "messages.json"))
    c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    system_star, schema_star = make_system(), make_schema()
    system_base, schema_base = _load_prompt("chat_router_prompt.txt"), cs.ROUTER_SCHEMA
    print(f"model={cs.ROUTER_MODEL} effort={cs.ROUTER_REASONING_EFFORT}  system chars: star={len(system_star)} base={len(system_base)}")

    threads, built = {}, []
    for idx in [i for i in CASES if not a.ids or str(i) in a.ids.split(",")]:
        m = msgs[idx]
        tid = m["thread_id"]
        if tid not in threads:
            th = c.table("chat_threads").select("id, user_id").eq("id", tid).single().execute().data
            rows = (c.table("chat_messages").select("id, role, content, status, created_at, context, router, usage")
                    .eq("thread_id", tid).is_("deleted_at", "null").order("created_at").order("id").execute().data)
            courses = c.table("courses").select("course_title").eq("user_id", th["user_id"]).is_("deleted_at", "null").execute().data
            threads[tid] = {"user_id": th["user_id"], "rows": rows, "blocked": cs._load_blocked_source_types(th["user_id"]),
                            "courses_text": "\n".join(f"- {r['course_title']} (term not set)" for r in courses)}
        t = threads[tid]
        ri = next(i for i, r in enumerate(t["rows"]) if r["id"] == m["message_id"])
        user_input, meta = base_eval.build_input(c, t["rows"], ri, t["user_id"], t["courses_text"], t["blocked"], thread=tid)
        built.append((idx, user_input, meta))
    tin = sum(estimate_tokens(system_star) + estimate_tokens(u) for _, u, _ in built)
    print(f"{len(built)} inputs built. 推定入力トークン合計(星あり)≈{tin:,}  "
          f"見積もり費用(入力のみ。出力は1回約100トークンとして)≈${tin * RATE_IN + len(built) * 100 * RATE_OUT:.4f}")
    for idx, u, meta in built:
        print(f"  #{idx:<3} in≈{estimate_tokens(system_star) + estimate_tokens(u):,} history={meta['history']} blocks={meta['summary_blocks']} | {CASES[idx][1]}")
    if a.dry_run:
        print("\nDRY RUN OK (no API calls)")
        return

    billing = BillingEngine(task_type="chat_star_router_step1")
    llm = UnifiedLLM(billing)

    async def call(system, schema, user_input):
        n = len(billing.records)
        t0 = time.perf_counter()
        r = await llm.generate(cs.ROUTER_MODEL, [Message(role="system", content=system), Message(role="user", content=user_input)],
                               LLMOptions(output_type="json", json_schema=schema, temperature=0.0, reasoning_effort=cs.ROUTER_REASONING_EFFORT))
        return r, round(time.perf_counter() - t0, 2), round(sum(x.cost_usd for x in billing.records[n:]), 6)

    rows = []
    for idx, user_input, meta in built:
        exp, note = CASES[idx]
        r, dt, usd = await call(system_star, schema_star, user_input)
        out = r.output_json or {}
        got = out.get("generate_star")
        row = {"idx": idx, "note": note, "expected": exp, "got": got, "star_reason": out.get("star_reason"),
               "ok": None if exp is None else got is exp, "intent": out.get("intent"),
               "latency_s": dt, "tokens": {"in": r.input_tokens, "cache": r.cache_read_tokens, "out": r.output_tokens}, "cost_usd": usd,
               "message_head": (msgs[idx]["content"] or "")[:80].replace("\n", " ")}
        if a.base:
            rb, dtb, usdb = await call(system_base, schema_base, user_input)
            row["base"] = {"latency_s": dtb, "tokens": {"in": rb.input_tokens, "cache": rb.cache_read_tokens, "out": rb.output_tokens},
                           "cost_usd": usdb, "intent": (rb.output_json or {}).get("intent")}
        rows.append(row)
        mark = {True: "OK", False: "NG", None: "--"}[row["ok"]]
        print(f"{mark} #{idx:<3} got={got!s:<5} exp={exp!s:<5} intent={row['intent']:<9} {dt}s ${usd:.5f} | {note}\n      reason: {row['star_reason']}")

    judged = [r for r in rows if r["ok"] is not None]
    summary = {"pass": sum(r["ok"] for r in judged), "judged": len(judged),
               "Y_true": sum(1 for r in rows if r["expected"] is True and r["got"] is True), "Y": sum(1 for r in rows if r["expected"] is True),
               "N_false": sum(1 for r in rows if r["expected"] is False and r["got"] is False), "N": sum(1 for r in rows if r["expected"] is False),
               "B_true": [r["idx"] for r in rows if r["expected"] is None and r["got"] is True],
               "latency_median_s": sorted(r["latency_s"] for r in rows)[len(rows) // 2],
               "total_cost_usd": billing.total_usd()}
    if a.base:
        summary["base_latency_median_s"] = sorted(r["base"]["latency_s"] for r in rows)[len(rows) // 2]
        summary["mean_in_tokens_star_vs_base"] = [round(sum(r["tokens"]["in"] for r in rows) / len(rows)), round(sum(r["base"]["tokens"]["in"] for r in rows) / len(rows))]
        summary["mean_out_tokens_star_vs_base"] = [round(sum(r["tokens"]["out"] for r in rows) / len(rows)), round(sum(r["base"]["tokens"]["out"] for r in rows) / len(rows))]
    print("\n", json.dumps(summary, ensure_ascii=False))
    p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_step1_router_{SECTION_NAME}.json"
    p.write_text(json.dumps({"model": cs.ROUTER_MODEL, "section": SECTION_NAME, "summary": summary, "rows": rows}, ensure_ascii=False, indent=1))
    print("saved", p.relative_to(REPO_ROOT))


asyncio.run(main())
