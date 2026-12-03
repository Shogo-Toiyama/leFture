"""
2-case experiment testing the prompt refinement for distinguishing
understanding checks ("is this order right?") from personal perspectives/connections.

Cases:
1. ラムダとクロージャー (thread e5b0e1ba-5761-4b2b-9a61-56ae60616af5) - last turn (expected: NO star)
2. パニックと例外処理の違い (thread d8780649-ba22-4600-8203-b753f64e5e9e) - last turn (expected: star OK)
"""

import argparse
import asyncio
import json
import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

from dotenv import load_dotenv

REPO_ROOT = Path(__file__).resolve().parents[5]
BACKEND_DIR = REPO_ROOT / "lefture_backend"
EXP_DIR = Path(__file__).resolve().parent

sys.path.insert(0, str(BACKEND_DIR))
load_dotenv(BACKEND_DIR / ".env")

from supabase import create_client
from app.services.helpers.helpers import _load_prompt, _render_conditional_sections
from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM
from app.services.chat_service import (
    ROUTER_MODEL,
    ROUTER_REASONING_EFFORT,
    ROUTER_SCHEMA,
    fill_placeholders,
    format_router_conversation,
)
from app.services.chat_stars import (
    MAX_CHILDREN,
    MAX_PARENTS,
    STAR_MAKER_MAX_OUTPUT_TOKENS,
    STAR_MAKER_MODEL,
    STAR_MAKER_REASONING,
    STAR_SCHEMA,
    _blocked_areas_sync,
    _fill,
    earlier_rounds_text,
    validate_stars,
)
from app.services.profile_extraction import output_language_name

CASES = [
    {
        "label": "lambda_and_closure_check_turn",
        "thread_id": "e5b0e1ba-5761-4b2b-9a61-56ae60616af5",
        "target_message_id": "744d9371-e77d-4fe7-8422-19b626416fa5",
        "expected_star": False,
    },
    {
        "label": "lambda_and_closure_confused_turn",
        "thread_id": "e5b0e1ba-5761-4b2b-9a61-56ae60616af5",
        "target_message_id": "662e75cc-fcb6-4bdd-a660-47b8fd902792",
        "expected_star": False,
    },
    {
        "label": "panic_vs_exception_target_turn",
        "thread_id": "d8780649-ba22-4600-8203-b753f64e5e9e",
        "target_message_id": "dbd600d2-b8c7-478d-ad28-4b9c7459c412",
        "expected_star": True,
    },
]

CASES_8 = [
    # 2 clearly False
    {
        "label": "clear_false_1_summarize_binding",
        "category": "clear_false",
        "target_message_id": "598d1ed0-0a42-43ba-bdfd-6606395c918d",
        "expected_star": False,
    },
    {
        "label": "clear_false_2_shadowing_check",
        "category": "clear_false",
        "target_message_id": "751d158c-5936-429c-9387-67b317a6c9e3",
        "expected_star": False,
    },
    # 2 clearly True
    {
        "label": "clear_true_1_focus_tabs",
        "category": "clear_true",
        "target_message_id": "77b98f48-f452-4cad-80c0-62b52c89d4f3",
        "expected_star": True,
    },
    {
        "label": "clear_true_2_focus_adhd_curiosity",
        "category": "clear_true",
        "target_message_id": "25332044-fe82-47af-8936-9c3fcc4db97f",
        "expected_star": True,
    },
    # 4 borderline
    {
        "label": "borderline_1_lambda_order_check",
        "category": "borderline",
        "target_message_id": "744d9371-e77d-4fe7-8422-19b626416fa5",
        "expected_star": False,
    },
    {
        "label": "borderline_2_lambda_confused",
        "category": "borderline",
        "target_message_id": "662e75cc-fcb6-4bdd-a660-47b8fd902792",
        "expected_star": False,
    },
    {
        "label": "borderline_3_panic_ui_ai_stance",
        "category": "borderline",
        "target_message_id": "dbd600d2-b8c7-478d-ad28-4b9c7459c412",
        "expected_star": True,
    },
    {
        "label": "borderline_4_shadowing_heuristic",
        "category": "borderline",
        "target_message_id": "e6a85d6e-c6d7-4713-89ae-ae30539724d6",
        "expected_star": False,
    },
]

CASES_4_MISTAKES = [
    c for c in CASES_8 if c["label"] in {
        "clear_false_1_summarize_binding",
        "borderline_1_lambda_order_check",
        "borderline_2_lambda_confused",
        "borderline_4_shadowing_heuristic",
    }
]


def fetch_case_data(client, case: dict) -> dict:
    tid = case.get("thread_id")
    if not tid:
        row = client.table("chat_messages").select("thread_id").eq("id", case["target_message_id"]).single().execute().data
        tid = row["thread_id"]
    thread = client.table("chat_threads").select("id, user_id, title").eq("id", tid).single().execute().data
    msgs = (
        client.table("chat_messages")
        .select("id, role, content, created_at")
        .eq("thread_id", tid)
        .order("created_at")
        .execute()
        .data
    )
    target_idx = next(i for i, m in enumerate(msgs) if m["id"] == case["target_message_id"])
    history_rows = msgs[:target_idx]
    new_message_row = msgs[target_idx]
    blocked = _blocked_areas_sync(client, thread["user_id"])
    return {
        "label": case["label"],
        "expected_star": case["expected_star"],
        "thread": thread,
        "history_rows": history_rows,
        "new_message": new_message_row["content"],
        "new_message_id": new_message_row["id"],
        "message_time": new_message_row["created_at"],
        "blocked_areas": blocked,
    }


def build_router_messages(case_data: dict, router_system_prompt: str) -> list[Message]:
    input_template = _render_conditional_sections(
        _load_prompt("chat_router_input_prompt.txt"),
        {"HAS_REFERENCED_SOURCES": False},
    )
    history = [
        Message(role=r["role"], content=r["content"] or "")
        for r in case_data["history_rows"]
    ]
    user_input = fill_placeholders(input_template, {
        "EARLIER_CONVERSATION": "(none)",
        "REFERENCED_SOURCES": "",
        "RECENT_CONVERSATION": format_router_conversation(history),
        "SCREEN_CONTEXT": "(none)",
        "COURSES": "(unknown)",
        "ATTACHMENTS": "(none)",
        "IS_FIRST_MESSAGE": "false",
        "CURRENT_TIME": case_data["message_time"],
        "NEW_MESSAGE": case_data["new_message"],
    })
    return [
        Message(role="system", content=router_system_prompt),
        Message(role="user", content=user_input),
    ]


def build_star_maker_messages(case_data: dict, star_maker_system_template: str) -> list[Message]:
    system = _fill(star_maker_system_template, {
        "MAX_PARENTS": str(MAX_PARENTS),
        "MAX_CHILDREN": str(MAX_CHILDREN),
        "OUTPUT_LANGUAGE": output_language_name("ja"),
    })
    blocked = case_data["blocked_areas"]
    user = _fill(_load_prompt("chat_star_maker_input_prompt.txt"), {
        "BLOCKED_AREAS": ", ".join(blocked) if blocked else "(none)",
        "MESSAGE_TIME": case_data["message_time"],
        "EARLIER_ROUNDS": earlier_rounds_text(case_data["history_rows"]),
        "NEW_MESSAGE": case_data["new_message"],
    })
    return [
        Message(role="system", content=system),
        Message(role="user", content=user),
    ]


async def run_case(
    case_data: dict,
    router_prompt: str,
    star_prompt: str,
    dry_run: bool,
    router_only: bool = False,
    star_only: bool = False,
    star_reasoning: str = STAR_MAKER_REASONING,
) -> dict:
    router_msgs = build_router_messages(case_data, router_prompt)
    star_msgs = build_star_maker_messages(case_data, star_prompt)

    if dry_run:
        return {
            "label": case_data["label"],
            "expected_star": case_data["expected_star"],
            "dry_run": True,
            "router_only": router_only,
            "star_only": star_only,
            "star_reasoning": star_reasoning,
            "router_input_chars": 0 if star_only else sum(len(m.content) for m in router_msgs),
            "star_maker_input_chars": 0 if router_only else sum(len(m.content) for m in star_msgs),
            "new_message_preview": case_data["new_message"][:80],
        }

    billing = BillingEngine(task_type="EXPERIMENT_STAR_CHECK")
    llm = UnifiedLLM(billing)

    router_out = None
    if not star_only:
        t0 = time.perf_counter()
        router_res = await llm.generate(
            ROUTER_MODEL,
            router_msgs,
            LLMOptions(
                output_type="json",
                json_schema=ROUTER_SCHEMA,
                temperature=0.0,
                reasoning_effort=ROUTER_REASONING_EFFORT,
            ),
        )
        router_sec = round(time.perf_counter() - t0, 2)
        router_json = router_res.output_json or {}
        router_out = {
            "model": ROUTER_MODEL,
            "seconds": router_sec,
            "input_tokens": router_res.input_tokens,
            "output_tokens": router_res.output_tokens,
            "generate_star": router_json.get("generate_star"),
            "star_reason": router_json.get("star_reason"),
        }

    if router_only:
        return {
            "label": case_data["label"],
            "thread_title": case_data["thread"]["title"],
            "expected_star": case_data["expected_star"],
            "router": router_out,
            "total_cost_usd": round(billing.total_usd(), 6),
        }

    t1 = time.perf_counter()
    star_res = await llm.generate(
        STAR_MAKER_MODEL,
        star_msgs,
        LLMOptions(
            output_type="json",
            json_schema=STAR_SCHEMA,
            temperature=0.0,
            max_tokens=STAR_MAKER_MAX_OUTPUT_TOKENS,
            reasoning_effort=star_reasoning,
        ),
    )
    star_sec = round(time.perf_counter() - t1, 2)

    validated = validate_stars(star_res.output_json, case_data["new_message"])

    out = {
        "label": case_data["label"],
        "thread_title": case_data["thread"]["title"],
        "expected_star": case_data["expected_star"],
    }
    if router_out is not None:
        out["router"] = router_out
    out["star_maker"] = {
        "model": STAR_MAKER_MODEL,
        "reasoning": star_reasoning,
        "seconds": star_sec,
        "input_tokens": star_res.input_tokens,
        "output_tokens": star_res.output_tokens,
        "raw_stars_count": len((star_res.output_json or {}).get("stars") or []),
        "validated_parents_count": len(validated),
        "validated_stars": validated,
    }
    out["total_cost_usd"] = round(billing.total_usd(), 6)
    return out


async def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--router-only", action="store_true")
    parser.add_argument("--star-only", action="store_true")
    parser.add_argument("--star-reasoning", default=STAR_MAKER_REASONING)
    parser.add_argument("--suite", choices=["3cases", "8cases", "4mistakes"], default="3cases")
    args = parser.parse_args()

    router_prompt = (EXP_DIR / "prompts" / "chat_router_prompt.txt").read_text(encoding="utf-8")
    star_prompt = (EXP_DIR / "prompts" / "chat_star_maker_prompt.txt").read_text(encoding="utf-8")

    client = create_client(os.environ["SUPABASE_URL"], os.environ["SUPABASE_SECRET_KEY"])
    if args.suite == "8cases":
        selected_cases = CASES_8
    elif args.suite == "4mistakes":
        selected_cases = CASES_4_MISTAKES
    else:
        selected_cases = CASES
    cases_data = [fetch_case_data(client, c) for c in selected_cases]

    results = []
    for cd in cases_data:
        res = await run_case(
            cd,
            router_prompt,
            star_prompt,
            dry_run=args.dry_run,
            router_only=args.router_only,
            star_only=args.star_only,
            star_reasoning=args.star_reasoning,
        )
        results.append(res)

    out = {
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "dry_run": args.dry_run,
        "router_only": args.router_only,
        "star_only": args.star_only,
        "star_reasoning": args.star_reasoning,
        "results": results,
    }
    print(json.dumps(out, ensure_ascii=False, indent=2))

    if not args.dry_run:
        ts = datetime.now().strftime("%Y-%m-%d_%H%M%S")
        if args.router_only:
            suffix = "router_only"
        elif args.star_only:
            suffix = f"star_only_{args.star_reasoning}_{args.suite}"
        else:
            suffix = args.suite
        out_path = EXP_DIR / "results" / f"{ts}_{suffix}.json"
        out_path.write_text(json.dumps(out, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"\nSaved to {out_path}")


if __name__ == "__main__":
    asyncio.run(main())
