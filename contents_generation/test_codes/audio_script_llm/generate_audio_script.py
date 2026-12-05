#!/usr/bin/env python3
"""Generate listening-optimized SSML audio scripts from Deep Notes or Review Cards via Haiku 5.5."""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import sys
import time
from typing import Any, Dict, List, Optional

os.environ.setdefault("LITELLM_LOCAL_MODEL_COST_MAP", "True")

from dotenv import load_dotenv
import litellm

EXPERIMENT_DIR = Path(__file__).resolve().parent
REPO_ROOT = EXPERIMENT_DIR.parents[2]
BACKEND_ENV_PATH = REPO_ROOT / "lefture_backend" / ".env"
PROMPT_PATH = EXPERIMENT_DIR / "prompts" / "audio_script_prompt.txt"
INPUTS_DIR = EXPERIMENT_DIR / "inputs"
RESULTS_DIR = EXPERIMENT_DIR / "results"

DEFAULT_MODEL = "anthropic/claude-haiku-5-5"
# Claude Haiku 5.5 standard rate (USD per 1M tokens)
HAIKU_5_5_PRICING_PER_1M = {"input": 0.10, "output": 0.50}


def _load_env() -> Path:
    if BACKEND_ENV_PATH.exists():
        load_dotenv(dotenv_path=BACKEND_ENV_PATH, override=False)
    return BACKEND_ENV_PATH


def _format_review_card(card: Dict[str, Any]) -> str:
    parts: List[str] = [f"Title: {card.get('title', '')}"]
    for block in card.get("card_content") or []:
        if not isinstance(block, dict):
            continue
        if block.get("type") == "list":
            for item in block.get("items") or []:
                parts.append(f"- {item}")
        elif block.get("text"):
            parts.append(str(block["text"]))
    return "\n\n".join(parts)


def _load_source_item(target: str, item_id: Optional[str]) -> Dict[str, Any]:
    if target == "deep_note":
        path = INPUTS_DIR / "shogo_deep_notes.json"
        rows = json.loads(path.read_text(encoding="utf-8"))
        rows = [
            r for r in rows
            if str(r.get("note_contents") or "") != "__SKIPPED_PLAN_LIMIT__"
        ]
        chosen = (
            next((r for r in rows if r["id"] == item_id), None)
            if item_id
            else rows[0]
        )
        if not chosen:
            raise ValueError(f"Deep Note not found for id={item_id}")
        return {
            "target": "deep_note",
            "id": chosen["id"],
            "lecture_id": chosen.get("lecture_id"),
            "topic_number": chosen.get("topic_number"),
            "raw_text": str(chosen["note_contents"]),
        }

    path = INPUTS_DIR / "shogo_review_cards.json"
    rows = json.loads(path.read_text(encoding="utf-8"))
    chosen = (
        next((r for r in rows if r["id"] == item_id), None)
        if item_id
        else rows[0]
    )
    if not chosen:
        raise ValueError(f"Review Card not found for id={item_id}")
    return {
        "target": "review_card",
        "id": chosen["id"],
        "lecture_id": chosen.get("lecture_id"),
        "topic_number": chosen.get("topic_number"),
        "card_type": chosen.get("card_type"),
        "title": chosen.get("title"),
        "raw_text": _format_review_card(chosen),
    }


def _strip_code_fences(text: str) -> str:
    cleaned = text.strip()
    cleaned = re.sub(r"^```(?:xml|ssml)?\s*\n?", "", cleaned)
    cleaned = re.sub(r"\n?```\s*$", "", cleaned)
    return cleaned.strip()


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Convert Deep Notes or Review Cards into listening-optimized SSML via Haiku 5.5.",
    )
    parser.add_argument("--target", choices=("deep_note", "review_card"), default="deep_note")
    parser.add_argument("--id", help="Specific item UUID from inputs/*.json (defaults to first valid item).")
    parser.add_argument("--model", default=DEFAULT_MODEL)
    parser.add_argument("--tag", help="Optional label for output files.")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    env_path = _load_env()
    system_prompt = PROMPT_PATH.read_text(encoding="utf-8").strip()
    source = _load_source_item(args.target, args.id)
    user_message = (
        f"Source type: {source['target']}\n\n"
        f"--- BEGIN SOURCE MATERIAL ---\n{source['raw_text']}\n--- END SOURCE MATERIAL ---"
    )

    if args.dry_run:
        print(
            json.dumps(
                {
                    "dry_run": True,
                    "env_file": str(env_path),
                    "anthropic_api_key_set": bool(os.getenv("ANTHROPIC_API_KEY", "").strip()),
                    "model": args.model,
                    "prompt_path": str(PROMPT_PATH),
                    "system_prompt_chars": len(system_prompt),
                    "source_target": source["target"],
                    "source_id": source["id"],
                    "source_chars": len(source["raw_text"]),
                    "source_preview": source["raw_text"][:200],
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return 0

    t0 = time.perf_counter()
    resp = litellm.completion(
        model=args.model,
        messages=[
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_message},
        ],
        max_tokens=16384,
        reasoning_effort="none",
    )
    latency_sec = round(time.perf_counter() - t0, 3)

    script_ssml = _strip_code_fences(resp.choices[0].message.content or "")
    usage = getattr(resp, "usage", None)
    in_tok = int(getattr(usage, "prompt_tokens", 0) or 0)
    out_tok = int(getattr(usage, "completion_tokens", 0) or 0)
    in_cost = (in_tok / 1_000_000) * HAIKU_5_5_PRICING_PER_1M["input"]
    out_cost = (out_tok / 1_000_000) * HAIKU_5_5_PRICING_PER_1M["output"]

    timestamp = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
    tag_part = f"_{args.tag}" if args.tag else f"_{args.target}"
    RESULTS_DIR.mkdir(parents=True, exist_ok=True)
    ssml_path = RESULTS_DIR / f"{timestamp}{tag_part}_script.ssml"
    ssml_path.write_text(script_ssml + "\n", encoding="utf-8")

    report = {
        "timestamp_utc": timestamp,
        "model": args.model,
        "source_target": source["target"],
        "source_id": source["id"],
        "source_chars": len(source["raw_text"]),
        "output_ssml_chars": len(script_ssml),
        "latency_sec": latency_sec,
        "usage": {"input_tokens": in_tok, "output_tokens": out_tok},
        "estimated_cost_usd": round(in_cost + out_cost, 8),
        "ssml_path": str(ssml_path.relative_to(EXPERIMENT_DIR)),
        "source_text": source["raw_text"],
        "script_ssml": script_ssml,
    }
    report_path = RESULTS_DIR / f"{timestamp}{tag_part}_run.json"
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
