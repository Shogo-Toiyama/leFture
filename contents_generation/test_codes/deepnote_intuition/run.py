"""
Deep Notes: intuitive explanation without leaving the lecture (see PLAN.md).

One call, Haiku 5.5 (reasoning low, production options), prompt v1, on L17 topic 2 narrowed to the
Rust trait passage (s000268-s000288). The production code path is used as is:
  app.services.logic.topic_details_generation.TopicDetailGenerationService.run_from_memory
Only these are changed for the experiment:
  - prompt file -> prompts/<version>.txt
  - model_alias -> anthropic/claude-haiku-5-5 (production is temporarily on Gemini; it will return to Haiku)
  - topic end_sid -> s000288 (the ±20 context buffer stays production's); keywords outside the slice dropped
  - max_tokens 32000 -> 8000 as a cost guard (does not change the text unless hit)
Safety: R2 pipeline_cache reads/writes disabled; nothing is written to Supabase or R2.

Usage (repo root):
  .venv/bin/python contents_generation/test_codes/deepnote_intuition/run.py prepare
  .venv/bin/python contents_generation/test_codes/deepnote_intuition/run.py dryrun
  .venv/bin/python contents_generation/test_codes/deepnote_intuition/run.py run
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
from app.services.logic import topic_details_generation as dn_mod  # noqa: E402

LECTURE_ID = "0c4e572b-a5fe-4c37-a07b-a234b4f35370"  # L17 (2026-11-19), topic 2 「言語ごとの継承モデル」
TOPIC_IDX = 2
SLICE_END_SID = "s000288"
MODEL = "anthropic/claude-haiku-5-5"
MAX_TOKENS_GUARD = 8000
PROMPT_FILE = "topic_details_generation_prompt.txt"
INPUTS_DIR = EXP_DIR / "inputs"
RESULTS_DIR = EXP_DIR / "results"
PROMPTS_DIR = EXP_DIR / "prompts"
INPUT_PATH = INPUTS_DIR / f"{LECTURE_ID}.json"


def prepare() -> None:
    sb = get_supabase_client()
    INPUTS_DIR.mkdir(exist_ok=True)
    lec = sb.table("lectures").select("id,user_id").eq("id", LECTURE_ID).single().execute().data
    uid = lec["user_id"]
    role = storage_service.load_json_cache(f"{uid}/{LECTURE_ID}/pipeline_logs/role_classification.json")
    core = storage_service.load_json_cache(f"{uid}/{LECTURE_ID}/pipeline_logs/core_extraction.json")
    content_language, transcript_language, is_bilingual = H._get_content_language_context(LECTURE_ID)
    baseline = sb.table("deep_notes").select("topic_number,note_contents,created_at") \
        .eq("lecture_id", LECTURE_ID).eq("topic_number", TOPIC_IDX).is_("deleted_at", "null").execute().data
    data = {"lecture": lec,
            "language": {"content_language": content_language, "transcript_language": transcript_language,
                         "is_bilingual": is_bilingual},
            "role_classification": role, "core_extraction": core, "production_deep_note": baseline}
    INPUT_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    t = [x for x in core["topics"] if x.get("idx") == TOPIC_IDX][0]
    print(f"topic {t['idx']} {t['start_sid']}-{t['end_sid']} {t['title']} | lang {transcript_language}->"
          f"{content_language} bilingual={is_bilingual} | sentences={len(role)} | baseline={len(baseline)}")


class ExperimentLLM(UnifiedLLM):
    def __init__(self, billing: BillingEngine, dry_run: bool):
        super().__init__(billing)
        self.dry_run = dry_run
        self.calls: List[Dict[str, Any]] = []

    async def generate(self, model, messages, options=None):  # type: ignore[override]
        options = dataclasses.replace(options, max_tokens=MAX_TOKENS_GUARD)
        kwargs = self._build_kwargs(model, messages, options)
        rec: Dict[str, Any] = {"model": model,
                               "request_kwargs": {k: v for k, v in kwargs.items() if k != "messages"},
                               "system_chars": len(messages[0].content), "user_chars": len(messages[1].content)}
        if self.dry_run:
            rec["messages"] = [{"role": m.role, "content": m.content} for m in messages]
            self.calls.append(rec)
            return LLMResult(output_text="# dry", output_json=None, model_used="mock")
        n_before = len(self.billing.records)
        t0 = time.perf_counter()
        res = await super().generate(model, messages, options)
        rec.update(elapsed_seconds=round(time.perf_counter() - t0, 2), input_tokens=res.input_tokens,
                   output_tokens=res.output_tokens, finish_reason=res.finish_reason,
                   cost_usd=round(sum(r.cost_usd for r in self.billing.records[n_before:]
                                      if r.dimension == "tokens"), 6),
                   output_text=res.output_text)
        self.calls.append(rec)
        return res


async def run(mode: str, version: str, keyword_names_only: bool = False, topic_idx: int = TOPIC_IDX) -> None:
    dry = mode == "dryrun"
    storage_service.load_json_cache = lambda path: None  # type: ignore[assignment]
    storage_service.save_json_cache = lambda path, data: "(experiment: not saved)"  # type: ignore[assignment]
    prompt_path = PROMPTS_DIR / f"{version}.txt"
    original_loader = H._load_prompt
    dn_mod._load_prompt = lambda f: prompt_path.read_text(encoding="utf-8") if f == PROMPT_FILE else original_loader(f)  # type: ignore

    inp = json.loads(INPUT_PATH.read_text(encoding="utf-8"))
    core = inp["core_extraction"]
    topic = dict([x for x in core["topics"] if x.get("idx") == topic_idx][0])
    sliced = topic_idx == TOPIC_IDX
    if sliced:
        topic["end_sid"] = SLICE_END_SID
        # Keep only the keywords taught inside the slice; the others (prototype, shadowing, auto-tuning) belong to
        # s000289-s000490, and leaving them in would invite the model to write sections the slice has no transcript for.
        topic["keywords"] = [k for k in topic.get("keywords", []) if "interface inheritance" in k["keyword"] or "trait" in k["keyword"]]
    if keyword_names_only:
        # Hypothesis: keyword definitions phrased 「講義では…示された」 are copied into the notes as meta-language.
        topic["keywords"] = [k["keyword"] if isinstance(k, dict) else k for k in topic.get("keywords", [])]
    core_slice = {**core, "topics": [topic]}
    lang = inp["language"]

    billing = BillingEngine(task_type="DEEP_NOTES")
    llm = ExperimentLLM(billing, dry)
    svc = dn_mod.TopicDetailGenerationService(llm, H.TaskLogger(inp["lecture"]["user_id"], LECTURE_ID, "EXP:deepnote_intuition"))
    svc.model_alias = MODEL
    t0 = time.perf_counter()
    out = await svc.run_from_memory(inp["role_classification"], core_slice, uid=inp["lecture"]["user_id"],
                                    lecture_id=LECTURE_ID, content_language=lang["content_language"],
                                    transcript_language=lang["transcript_language"], is_bilingual=lang["is_bilingual"])
    wall = round(time.perf_counter() - t0, 1)

    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    out_dir = RESULTS_DIR / f"{ts}_{mode}_{version}{'_kwnames' if keyword_names_only else ''}{'_trait' if sliced else f'_topic{topic_idx}'}"
    out_dir.mkdir(parents=True, exist_ok=True)
    cost = round(sum(c.get("cost_usd") or 0 for c in llm.calls), 6)
    meta = {"mode": mode, "prompt_version": version, "model": MODEL, "lecture_id": LECTURE_ID,
            "topic": {k: topic[k] for k in ("idx", "title", "start_sid", "end_sid")},
            "max_tokens_guard": MAX_TOKENS_GUARD, "keyword_names_only": keyword_names_only, "wall_seconds": wall, "token_cost_usd": cost}
    note = out[0]["content"] if out else ""
    (out_dir / "raw.json").write_text(json.dumps({"meta": meta, "calls": llm.calls, "note": note},
                                                 ensure_ascii=False, indent=1), encoding="utf-8")
    if not dry:
        (out_dir / "note.md").write_text(note, encoding="utf-8")
    print(f"=== {mode} {version} wall={wall}s cost=${cost} ===")
    for c in llm.calls:
        print({k: c.get(k) for k in ("model", "elapsed_seconds", "input_tokens", "output_tokens",
                                       "finish_reason", "cost_usd", "system_chars", "user_chars")})
        print("   options:", c["request_kwargs"])
    print("saved:", out_dir)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("mode", choices=["prepare", "dryrun", "run"])
    ap.add_argument("--prompt-version", default="v1")
    ap.add_argument("--keyword-names-only", action="store_true")
    ap.add_argument("--topic", type=int, default=TOPIC_IDX, help="topic idx; the trait slice applies only to topic 2")
    a = ap.parse_args()
    if a.mode == "prepare":
        prepare()
    else:
        asyncio.run(run(a.mode, a.prompt_version, a.keyword_names_only, a.topic))


if __name__ == "__main__":
    main()
