"""
本番のスレッド「挨拶」(2026-11-29、開発者)の4ターンの回答を、Claude Haiku 5.5 で作り直し、
本番の回答(gemini/gemini-4-hydrogen、2026-11-23 の切り替え)と長さ・時間・費用を比べる。
問い: 回答が短いのは回答のモデル(Hydrogen)のせいか。

回答役の入力は reply_ending_eval/replay.build_case(本番の _build_answer_messages で組み直す)。
推論の強さは本番と同じく、振り分け役の reasoning_level(この4ターンは none)。キャッシュは使わない。
  .venv/bin/python contents_generation/test_codes/chat_answer_haiku_vs_hydrogen/run.py --dry-run
  .venv/bin/python contents_generation/test_codes/chat_answer_haiku_vs_hydrogen/run.py
"""
import argparse
import asyncio
import json
import os
import sys
import time
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "reply_ending_eval"))
import replay as R  # noqa: E402  (.env と lefture_backend の path もここで済む)

from supabase import create_client  # noqa: E402

from app.services import chat_service as cs  # noqa: E402
from app.services.chat_attachments import estimate_tokens  # noqa: E402
from app.services.helpers.llm_unified import BillingEngine, StreamState, UnifiedLLM  # noqa: E402

THREAD = "d40dea61-2292-4a6a-94a0-e26113d60e48"
MODEL = "anthropic/claude-haiku-5-5"


async def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    c = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    assistants = c.table("chat_messages").select("id, router, usage, content").eq("thread_id", THREAD).eq("role", "assistant") \
        .order("created_at").execute().data
    built = []
    for row in assistants:
        b = await R.build_case(c, {"id": row["id"][:8], "msg": row["id"][:8]})
        effort = (row.get("router") or {}).get("reasoning_level") or "none"
        msgs = b["messages_prod_prompt"]
        built.append((row, b, effort, msgs))
        u = row.get("usage") or {}
        print(f"  {row['id'][:8]} effort={effort} in≈{sum(estimate_tokens(m.content if isinstance(m.content, str) else str(m.content)) for m in msgs):,} "
              f"| prod {u.get('answer_model')} out={u.get('answer_output_tokens')} chars={len(row['content'] or '')} | {b['u_row']['content'][:30]!r}")
    print(f"answer model now in production: {cs.ANSWER_MODEL}; test model: {MODEL}")
    if a.dry_run:
        print("DRY RUN OK (no API calls)")
        return
    billing = BillingEngine(task_type="chat_answer_haiku_vs_hydrogen")
    llm = UnifiedLLM(billing)
    rows = []
    for row, b, effort, msgs in built:
        R.FrozenDatetime.frozen = b["when"]
        n = len(billing.records)
        state = StreamState()
        opts = cs.answer_options(MODEL, effort, cs._answer_max_tokens(None, []))
        t0, first = time.perf_counter(), None
        async for _ in llm.generate_stream(MODEL, msgs, state, opts):
            if first is None:
                first = time.perf_counter() - t0
        total = time.perf_counter() - t0
        u = row.get("usage") or {}
        tm = (u.get("timings") or {}).get("ms") or {}
        r = {"assistant_id": row["id"], "user_message": b["u_row"]["content"], "effort": effort,
             "haiku": {"answer": state.output_text, "chars": len(state.output_text), "out_tokens": state.output_tokens,
                       "in_tokens": state.input_tokens, "ttft_s": round(first or 0, 2), "total_s": round(total, 2),
                       "cost_usd": round(sum(x.cost_usd for x in billing.records[n:]), 6)},
             "production": {"model": u.get("answer_model"), "answer": row["content"], "chars": len(row["content"] or ""),
                            "out_tokens": u.get("answer_output_tokens"),
                            "ttft_s": round((tm.get("answer_first_token", 0) - tm.get("answer_started", 0)) / 1000, 2) if tm else None}}
        rows.append(r)
        print(f"\n######## {r['user_message'][:50]!r}  (effort {effort})")
        print(f"--- production {r['production']['model']}: {r['production']['chars']} chars, out {r['production']['out_tokens']}, ttft {r['production']['ttft_s']}s\n{row['content']}")
        print(f"--- Haiku 5.5: {r['haiku']['chars']} chars, out {r['haiku']['out_tokens']}, ttft {r['haiku']['ttft_s']}s, total {r['haiku']['total_s']}s, ${r['haiku']['cost_usd']:.5f}\n{state.output_text}")
    print(f"\nTOTAL ${billing.total_usd():.5f}")
    p = HERE / "results" / f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_run.json"
    p.write_text(json.dumps({"thread": THREAD, "model": MODEL, "total_cost_usd": billing.total_usd(), "rows": rows}, ensure_ascii=False, indent=1))
    print("saved", p)

asyncio.run(main())
