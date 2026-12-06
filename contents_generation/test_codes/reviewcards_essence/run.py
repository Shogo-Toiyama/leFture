"""
Review Cards: a map of the key points (see PLAN.md).

Runs the production code path app.services.logic.review_card_generation.ReviewCardGenerationService.run_from_memory
on one lecture; only the chosen topic calls the API, other topics get a mock so that first-topic / next-topic
context stays exactly as in production. Changed for the experiment only:
  - prompt files -> prompts/<version>_system.txt, prompts/<version>_user.txt
  - model -> anthropic/claude-haiku-5-5 (production is temporarily on Gemini; it will return to Haiku)
  - max_tokens 32000 -> 12000 as a cost guard (does not change the output unless hit)
Safety: R2 pipeline_cache reads/writes disabled; nothing is written to Supabase or R2.

Usage (repo root):
  .venv/bin/python contents_generation/test_codes/reviewcards_essence/run.py prepare
  .venv/bin/python contents_generation/test_codes/reviewcards_essence/run.py dryrun --topic 1
  .venv/bin/python contents_generation/test_codes/reviewcards_essence/run.py run --topic 1
"""

import argparse
import asyncio
import dataclasses
import json
import sys
import time
from datetime import datetime
from pathlib import Path
from typing import Any, Dict, List

EXP_DIR = Path(__file__).resolve().parent
REPO_ROOT = EXP_DIR.parents[2]
sys.path.insert(0, str(REPO_ROOT / "lefture_backend"))

from dotenv import load_dotenv  # noqa: E402

load_dotenv(REPO_ROOT / "lefture_backend" / ".env")

from app.core.r2_storage import storage_service  # noqa: E402
from app.core.supabase import get_supabase_client  # noqa: E402
from app.services.helpers import helpers as H  # noqa: E402
from app.services.helpers.llm_unified import BillingEngine, LLMResult, UnifiedLLM  # noqa: E402
from app.services.logic import review_card_generation as rc_mod  # noqa: E402

LECTURE_ID = "3b78cbfb-0c0f-59fc-8b64-ca68d2cc5715"  # PL 2026-12-01 反復処理、非同期プログラミング、Prolog
MODEL = "anthropic/claude-haiku-5-5"
MAX_TOKENS_GUARD = 12000
INPUTS_DIR = EXP_DIR / "inputs"
RESULTS_DIR = EXP_DIR / "results"
PROMPTS_DIR = EXP_DIR / "prompts"
INPUT_PATH = INPUTS_DIR / f"{LECTURE_ID}.json"
DUMMY = {"topic_evaluation": {"micro_topics": [], "card_mapping_strategy": "", "core_concept_identified": ""},
         "review_cards": [{"card_type": t, "hero_emoji": "", "title": "", "content_blocks": []}
                          for t in rc_mod.EXPECTED_CARD_SEQUENCE]}


def prepare() -> None:
    sb = get_supabase_client()
    INPUTS_DIR.mkdir(exist_ok=True)
    lec = sb.table("lectures").select("id,user_id").eq("id", LECTURE_ID).single().execute().data
    uid = lec["user_id"]
    role = storage_service.load_json_cache(f"{uid}/{LECTURE_ID}/pipeline_logs/role_classification.json")
    core = storage_service.load_json_cache(f"{uid}/{LECTURE_ID}/pipeline_logs/core_extraction.json")
    content_language, transcript_language, is_bilingual = H._get_content_language_context(LECTURE_ID)
    cards = sb.table("review_cards").select("topic_number,card_type,hero_emoji,title,card_content,created_at") \
        .eq("lecture_id", LECTURE_ID).order("topic_number").order("created_at").execute().data
    INPUT_PATH.write_text(json.dumps({
        "lecture": lec,
        "language": {"content_language": content_language, "transcript_language": transcript_language,
                     "is_bilingual": is_bilingual},
        "role_classification": role, "core_extraction": core, "production_cards": cards,
    }, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"lang {transcript_language}->{content_language} bilingual={is_bilingual} | sentences={len(role)} "
          f"| production cards={len(cards)}")


class ExperimentLLM(UnifiedLLM):
    def __init__(self, billing: BillingEngine, dry_run: bool, topic_title: str, reasoning: str = "low"):
        super().__init__(billing)
        self.dry_run, self.topic_title, self.reasoning = dry_run, topic_title, reasoning
        self.calls: List[Dict[str, Any]] = []

    async def generate(self, model, messages, options=None):  # type: ignore[override]
        if f"Generate Review Cards for Topic: {self.topic_title}\n" not in messages[1].content:
            return LLMResult(output_text=json.dumps(DUMMY), output_json=json.loads(json.dumps(DUMMY)), model_used="mock")
        options = dataclasses.replace(options, max_tokens=MAX_TOKENS_GUARD, reasoning_effort=self.reasoning)
        kwargs = self._build_kwargs(model, messages, options)
        rec: Dict[str, Any] = {"model": model,
                               "request_kwargs": {k: v for k, v in kwargs.items() if k not in ("messages", "response_format")},
                               "system_chars": len(messages[0].content), "user_chars": len(messages[1].content)}
        if self.dry_run:
            rec["messages"] = [{"role": m.role, "content": m.content} for m in messages]
            self.calls.append(rec)
            return LLMResult(output_text=json.dumps(DUMMY), output_json=json.loads(json.dumps(DUMMY)), model_used="mock")
        n_before = len(self.billing.records)
        t0 = time.perf_counter()
        res = await super().generate(model, messages, options)
        rec.update(elapsed_seconds=round(time.perf_counter() - t0, 2), input_tokens=res.input_tokens,
                   output_tokens=res.output_tokens, finish_reason=res.finish_reason,
                   json_parse_error=res.json_parse_error,
                   cost_usd=round(sum(r.cost_usd for r in self.billing.records[n_before:] if r.dimension == "tokens"), 6),
                   output_json=res.output_json, output_text=None if res.output_json else res.output_text)
        self.calls.append(rec)
        return res


async def run(mode: str, version: str, topic_idx: int, reasoning: str = "low") -> None:
    dry = mode == "dryrun"
    storage_service.load_json_cache = lambda path: None  # type: ignore[assignment]
    storage_service.save_json_cache = lambda path, data: "(experiment: not saved)"  # type: ignore[assignment]
    files = {"review_cards_generation_prompt.txt": PROMPTS_DIR / f"{version}_system.txt",
             "review_cards_generation_user_prompt.txt": PROMPTS_DIR / f"{version}_user.txt"}
    original_loader = H._load_prompt
    rc_mod._load_prompt = lambda f: files[f].read_text(encoding="utf-8") if f in files else original_loader(f)  # type: ignore

    inp = json.loads(INPUT_PATH.read_text(encoding="utf-8"))
    core = inp["core_extraction"]
    topic = [t for t in core["topics"] if t.get("idx") == topic_idx][0]
    lang = inp["language"]
    billing = BillingEngine(task_type="REVIEW_CARD_GENERATION")
    llm = ExperimentLLM(billing, dry, topic["title"], reasoning)
    svc = rc_mod.ReviewCardGenerationService(llm, H.TaskLogger(inp["lecture"]["user_id"], LECTURE_ID, "EXP:reviewcards_essence"))
    svc.model_alias = MODEL
    t0 = time.perf_counter()
    out = await svc.run_from_memory(inp["role_classification"], core, uid=inp["lecture"]["user_id"], lecture_id=LECTURE_ID,
                                    content_language=lang["content_language"],
                                    transcript_language=lang["transcript_language"], is_bilingual=lang["is_bilingual"])
    wall = round(time.perf_counter() - t0, 1)
    result = [o for o in out if o.get("topic_idx") == topic_idx]

    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    out_dir = RESULTS_DIR / f"{ts}_{mode}_{LECTURE_ID[:8]}_{version}{'' if reasoning == 'low' else '_' + reasoning}_topic{topic_idx}"
    out_dir.mkdir(parents=True, exist_ok=True)
    cost = round(sum(c.get("cost_usd") or 0 for c in llm.calls), 6)
    meta = {"mode": mode, "prompt_version": version, "model": MODEL, "lecture_id": LECTURE_ID,
            "topic": {k: topic[k] for k in ("idx", "title", "start_sid", "end_sid")},
            "max_tokens_guard": MAX_TOKENS_GUARD, "reasoning_effort": reasoning, "wall_seconds": wall, "token_cost_usd": cost}
    (out_dir / "raw.json").write_text(json.dumps({"meta": meta, "calls": llm.calls, "result": result},
                                                 ensure_ascii=False, indent=1), encoding="utf-8")
    if not dry and result:
        lines = [f"# {version} — topic {topic_idx} {topic['title']}\n",
                 f"STRATEGY: {result[0]['topic_evaluation'].get('card_mapping_strategy')}\n"]
        for c in result[0]["review_cards"]:
            lines.append(f"\n## [{c['card_type']}] {c['hero_emoji']} {c['title']}\n")
            for b in c["content_blocks"]:
                if b["type"] == "list":
                    lines += [f"- {i}" for i in b["items"]]
                elif b["type"] == "code":
                    lines.append(f"```{b.get('language', '')}\n{b['code_string']}\n```\n{b.get('explanation', '')}")
                else:
                    lines.append(f"[{b['type']}{'/' + b['alert_type'] if b.get('alert_type') else ''}] {b['text']}")
                lines.append("")
        (out_dir / "cards.md").write_text("\n".join(lines), encoding="utf-8")
    print(f"=== {mode} {version} topic={topic_idx} wall={wall}s cost=${cost} ===")
    for c in llm.calls:
        print({k: c.get(k) for k in ("model", "elapsed_seconds", "input_tokens", "output_tokens", "finish_reason",
                                       "json_parse_error", "cost_usd", "system_chars", "user_chars")})
        print("   options:", c["request_kwargs"])
    print("saved:", out_dir)


def main() -> None:
    global LECTURE_ID, INPUT_PATH
    ap = argparse.ArgumentParser()
    ap.add_argument("mode", choices=["prepare", "dryrun", "run"])
    ap.add_argument("--prompt-version", default="v1")
    ap.add_argument("--topic", type=int, default=1)
    ap.add_argument("--reasoning", default="low", choices=["low", "medium", "high"])
    ap.add_argument("--lecture", default=LECTURE_ID, help="lecture id (default: PL 2026-12-01)")
    a = ap.parse_args()
    LECTURE_ID = a.lecture
    INPUT_PATH = INPUTS_DIR / f"{LECTURE_ID}.json"
    if a.mode == "prepare":
        prepare()
    else:
        asyncio.run(run(a.mode, a.prompt_version, a.topic, a.reasoning))


if __name__ == "__main__":
    main()
