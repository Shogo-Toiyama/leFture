"""星を作る役の共通部分: プロンプトの組み立て・スキーマ・呼び出し・機械チェック。ステップ2a/2b/2c が使う。"""
import json
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[4]
sys.path.insert(0, str(REPO_ROOT / "lefture_backend"))
from dotenv import load_dotenv  # noqa: E402

load_dotenv(REPO_ROOT / "lefture_backend" / ".env")

from app.services.chat_attachments import estimate_tokens  # noqa: E402
from app.services.chat_service import fill_placeholders  # noqa: E402
from app.services.helpers.llm_unified import LLMOptions, Message  # noqa: E402
from app.services.profile_extraction import output_language_name  # noqa: E402

KINDS = ["experience", "trait", "value", "interest", "idea", "aspiration", "insight"]
STRENGTHS = ["weak", "medium", "strong"]
SENSITIVE = ["none", "religion", "health", "sexuality", "politics", "ethnicity"]
MAX_PARENTS, MAX_CHILDREN = 3, 4
ASSISTANT_SNIPPET = 300  # messages.json の assistant_head は300字まで
PROMPT_FILE = "star_maker_prompt.txt"

# 設定名 -> (litellm のモデル名, reasoning_effort)
MODELS = {
    "flash-lite": ("gemini/gemini-3.1-flash-lite", "none"),
    "haiku-5.5": ("anthropic/claude-haiku-5-5", "low"),
    "luna": ("gpt-6-luna", "low"),
    "haiku-5.5-none": ("anthropic/claude-haiku-5-5", "none"),
}

SCHEMA = {
    "type": "object",
    "properties": {"stars": {"type": "array", "items": {
        "type": "object",
        "properties": {
            "title": {"type": "string"}, "description": {"type": "string"},
            "sensitive": {"type": "string", "enum": SENSITIVE},
            "children": {"type": "array", "items": {
                "type": "object",
                "properties": {"kind": {"type": "string", "enum": KINDS}, "title": {"type": "string"},
                               "description": {"type": "string"}, "strength": {"type": "string", "enum": STRENGTHS},
                               "quote": {"type": "string"}},
                "required": ["kind", "title", "description", "strength", "quote"]}},
        },
        "required": ["title", "description", "sensitive", "children"]}}},
    "required": ["stars"],
}


def system_prompt(language: str = "ja", prompt_file: str = PROMPT_FILE) -> str:
    t = (HERE / "prompts" / prompt_file).read_text(encoding="utf-8")
    return fill_placeholders(t, {"MAX_PARENTS": str(MAX_PARENTS), "MAX_CHILDREN": str(MAX_CHILDREN),
                                 "OUTPUT_LANGUAGE": output_language_name(language)})


def earlier_rounds_text(msgs: list[dict], idx: int, k: int = 2) -> str:
    """messages.json の idx 番目の発言の、同じスレッドの直前 k 往復(AI の返答は先頭300字)。"""
    prev = []
    j = idx - 1
    while j >= 0 and msgs[j]["thread_id"] == msgs[idx]["thread_id"] and len(prev) < k:
        prev.append(msgs[j])
        j -= 1
    prev.reverse()
    if not prev:
        return "(none)"
    return "\n\n".join(f"Round {m['round']}\nStudent: {m['content']}\nAssistant: {(m['assistant_head'] or '')[:ASSISTANT_SNIPPET]}" for m in prev)


def user_input(new_message: str, earlier: str, message_time: str, blocked: str = "(none)") -> str:
    t = (HERE / "prompts" / "star_maker_input.txt").read_text(encoding="utf-8")
    return fill_placeholders(t, {"BLOCKED_AREAS": blocked, "MESSAGE_TIME": message_time, "EARLIER_ROUNDS": earlier, "NEW_MESSAGE": new_message})


def options(model: str, effort: str, max_out: int = 4000) -> LLMOptions:
    if model == "gpt-6-luna":  # temperature の既定値(1)以外を受け付けない。推論のトークンも出力の上限に含まれる(profile_extraction と同じ)
        return LLMOptions(output_type="json", json_schema=SCHEMA, temperature=1.0, max_completion_tokens=max_out, reasoning_effort=effort)
    return LLMOptions(output_type="json", json_schema=SCHEMA, temperature=0.0, max_tokens=max_out, reasoning_effort=effort)


def checks(out: dict | None, new_message: str) -> dict:
    """機械で見る項目。引用が本人のメッセージに一字一句あるか、種類・数・上限。"""
    stars = (out or {}).get("stars") if isinstance(out, dict) else None
    if not isinstance(stars, list):
        return {"valid_json": False}
    kids = [c for s in stars for c in s.get("children", [])]
    quotes_ok = [c.get("quote", "") in new_message and bool(c.get("quote")) for c in kids]
    return {"valid_json": True, "parents": len(stars), "children": len(kids),
            "quotes_verbatim": f"{sum(quotes_ok)}/{len(kids)}",
            "kinds_valid": all(c.get("kind") in KINDS for c in kids),
            "within_limits": len(stars) <= MAX_PARENTS and all(0 < len(s.get("children", [])) <= MAX_CHILDREN for s in stars),
            "sensitive": [s.get("sensitive") for s in stars]}


async def run_one(llm, billing, name: str, system: str, user: str, new_message: str, language="ja"):
    model, effort = MODELS[name]
    n = len(billing.records)
    t0 = time.perf_counter()
    r = await llm.generate(model, [Message(role="system", content=system), Message(role="user", content=user)], options(model, effort))
    dt = round(time.perf_counter() - t0, 2)
    return {"model": name, "latency_s": dt, "tokens": {"in": r.input_tokens, "out": r.output_tokens, "cache": r.cache_read_tokens},
            "cost_usd": round(sum(x.cost_usd for x in billing.records[n:]), 6), "finish": r.finish_reason,
            "json_error": r.json_parse_error, "output": r.output_json, "checks": checks(r.output_json, new_message)}
