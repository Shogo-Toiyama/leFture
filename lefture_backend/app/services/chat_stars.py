# app/services/chat_stars.py
#
# Learning Galaxy の「チャットの星」を作って保存する。
# 設計: contents_generation/test_codes/learning_galaxy/04_decisions.md(2026-11-28 / 11-29)、
#       実験: contents_generation/test_codes/learning_galaxy/experiments/2026-11-29_chat_star_maker/
#
# ・振り分け役が generate_star = true にしたメッセージだけ、回答と並行して星を作る役を走らせる
#   (本人の発言と直前の往復だけを読むので、回答を待たない)。失敗したらその場で1回だけやり直す。
# ・回答が完了したときだけ保存する(save_chat_stars。返答の行が complete でなければ DB 側で何もしない)。
#   途中停止・エラー・断った返答では捨てる。
# ・1メッセージ = 親(話題)が0〜3個。子は7種類(experience / trait / value / interest / idea / aspiration / insight)。
#   子の引用が本人の発言に一字一句ないものは捨て、子が残らない親も捨てる。
# ・親だけ embedding(「title: 名前 | text: 説明」)。失敗しても星は保存する。
# ・費用はユーザーのクレジットに含めず、usage_records に原価だけ記録する(charged: False)。
# ・このモジュールは chat_service を import しない(chat_service がこれを import するため)。

import asyncio
import os
import re
import time
from dataclasses import dataclass, field
from typing import Any, Optional

from app.services.helpers.helpers import _load_prompt
from app.services.helpers.llm_unified import BillingEngine, LLMOptions, Message, UnifiedLLM
from app.services.knowledge_index import KNOWLEDGE_EMBEDDING_MODEL, _embed
from app.services.profile_extraction import output_language_name

# 2026-11-29 の実験で決定: 3ケースで flash-lite / Haiku low / Haiku none / gpt-6-luna を比べ、
# Haiku 5.5(low)が子の種類と強さを最も正確に付けた。紛らわしい例16件＋実データ6件で機械チェック全合格。
# 同日、本番のスレッド(3件)で none に変更(ユーザー判断): 星の数は low とほぼ同じ(9個 vs 9個)で、0.9〜7.0秒 → 1.4〜4.9秒。
# 星にすべきでない発言(AIへの頼みごと)も弾けた。Gemini 3.1 Flash-Lite は速いが、AIへの頼みごとを星にした。
STAR_MAKER_MODEL = "anthropic/claude-haiku-5-5"
STAR_MAKER_REASONING = "none"
STAR_MAKER_MAX_OUTPUT_TOKENS = 4000
MAX_PARENTS = 3
MAX_CHILDREN = 4
EARLIER_ROUNDS = 2
ASSISTANT_SNIPPET_CHARS = 300  # 実験と同じ(前の往復の AI の返答は文脈用に短く切る)
ATTEMPTS = 2  # 失敗したら1回だけやり直す

KINDS = ("experience", "trait", "value", "interest", "idea", "aspiration", "insight")
STRENGTHS = ("weak", "medium", "strong")

STAR_SCHEMA: dict[str, Any] = {
    "type": "object",
    "properties": {"stars": {"type": "array", "items": {
        "type": "object",
        "properties": {
            "title": {"type": "string"},
            "description": {"type": "string"},
            "children": {"type": "array", "items": {
                "type": "object",
                "properties": {
                    "kind": {"type": "string", "enum": list(KINDS)},
                    "title": {"type": "string"},
                    "description": {"type": "string"},
                    "strength": {"type": "string", "enum": list(STRENGTHS)},
                    "quote": {"type": "string"},
                },
                "required": ["kind", "title", "description", "strength", "quote"],
            }},
        },
        "required": ["title", "description", "children"],
    }}},
    "required": ["stars"],
}

_PLACEHOLDER_RE = re.compile(r"\$\{([A-Z_]+)\}")


def chat_stars_enabled() -> bool:
    """
    星づくりを止めるスイッチ。Cloud Run の環境変数 CHAT_STARS_ENABLED=false で、コードを戻さずに止められる
    (振り分け役は generate_star を判断し続けるが、星を作る役を呼ばず、回答の後に待つこともしない)。既定は有効。
    """
    return os.getenv("CHAT_STARS_ENABLED", "true").strip().lower() not in ("false", "0", "no", "off")


def _fill(template: str, values: dict[str, str]) -> str:
    """${NAME} を一度に置換する(差し込んだ本文の中の ${...} は置換しない)。"""
    return _PLACEHOLDER_RE.sub(lambda m: values.get(m.group(1), m.group(0)), template)


def earlier_rounds_text(history_rows: list[dict], k: int = EARLIER_ROUNDS) -> str:
    """まだ要約に畳んでいない履歴(古い順)から、直前 k 往復(本人の発言 + AI の返答の先頭)を作る。"""
    rounds: list[tuple[str, str]] = []
    pending_user: Optional[str] = None
    for r in history_rows:
        if r.get("role") == "user":
            pending_user = r.get("content") or ""
        elif r.get("role") == "assistant" and pending_user is not None:
            rounds.append((pending_user, (r.get("content") or "")[:ASSISTANT_SNIPPET_CHARS]))
            pending_user = None
    rounds = rounds[-k:]
    if not rounds:
        return "(none)"
    return "\n\n".join(f"Round {i}\nStudent: {u}\nAssistant: {a}" for i, (u, a) in enumerate(rounds, 1))


def validate_stars(raw: Any, new_message: str) -> list[dict]:
    """LLM の出力を検証して、保存する形に直す。引用が本人の発言に一字一句ない子・子のない親は捨てる。"""
    stars = raw.get("stars") if isinstance(raw, dict) else None
    if not isinstance(stars, list):
        raise ValueError("star maker output has no 'stars' list")
    out = []
    for s in stars:
        if not isinstance(s, dict):
            continue
        title = (s.get("title") or "").strip() if isinstance(s.get("title"), str) else ""
        if not title:
            continue
        children = []
        for c in s.get("children") or []:
            if not isinstance(c, dict):
                continue
            quote = c.get("quote") if isinstance(c.get("quote"), str) else ""
            if not quote.strip() or quote not in new_message:
                continue
            if c.get("kind") not in KINDS or c.get("strength") not in STRENGTHS:
                continue
            c_title = (c.get("title") or "").strip() if isinstance(c.get("title"), str) else ""
            if not c_title:
                continue
            children.append({
                "idx": len(children) + 1,
                "kind": c["kind"],
                "title": c_title,
                "description": (c.get("description") or "").strip() if isinstance(c.get("description"), str) else "",
                "quote": quote,
                "attributes": {"strength": c["strength"]},
                "visual_attributes": {},
            })
            if len(children) >= MAX_CHILDREN:
                break
        if not children:
            continue
        out.append({
            "title": title,
            "description": (s.get("description") or "").strip() if isinstance(s.get("description"), str) else "",
            "children": children,
        })
        if len(out) >= MAX_PARENTS:
            break
    return out


@dataclass
class StarDraft:
    """回答と並行して作った星(まだ保存していない)。"""
    stars: list[dict] = field(default_factory=list)
    billing: BillingEngine = field(default_factory=lambda: BillingEngine(task_type="GALAXY_CHAT_STARS"))
    attempts: int = 0
    seconds: float = 0.0
    error: Optional[str] = None


def _blocked_areas_sync(admin_client, user_id: str) -> list[str]:
    res = admin_client.table("profile_blocked_areas").select("area").eq("user_id", user_id).execute()
    return [r["area"] for r in res.data or []]


async def make_chat_stars(admin_client, user_id: str, new_message: str, history_rows: list[dict],
                          reply_language: str, message_time: str) -> StarDraft:
    """星を作る役を呼び、検証した星と親の embedding を返す(保存はしない)。失敗したら1回だけやり直す。"""
    draft = StarDraft()
    started = time.perf_counter()
    try:
        blocked = await asyncio.to_thread(_blocked_areas_sync, admin_client, user_id)
    except Exception as e:
        # ブロックした分野が読めないときは、安全側に倒して星を作らない
        draft.error = f"blocked_areas: {e}"
        return draft
    system = _fill(_load_prompt("chat_star_maker_prompt.txt"), {
        "MAX_PARENTS": str(MAX_PARENTS), "MAX_CHILDREN": str(MAX_CHILDREN),
        "OUTPUT_LANGUAGE": output_language_name(reply_language or "en"),
    })
    user = _fill(_load_prompt("chat_star_maker_input_prompt.txt"), {
        "BLOCKED_AREAS": ", ".join(blocked) if blocked else "(none)",
        "MESSAGE_TIME": message_time,
        "EARLIER_ROUNDS": earlier_rounds_text(history_rows),
        "NEW_MESSAGE": new_message,
    })
    llm = UnifiedLLM(draft.billing)
    options = LLMOptions(output_type="json", json_schema=STAR_SCHEMA, temperature=0.0,
                         max_tokens=STAR_MAKER_MAX_OUTPUT_TOKENS, reasoning_effort=STAR_MAKER_REASONING)
    for attempt in range(1, ATTEMPTS + 1):
        draft.attempts = attempt
        try:
            result = await llm.generate(STAR_MAKER_MODEL, [Message(role="system", content=system),
                                                           Message(role="user", content=user)], options)
            draft.stars = validate_stars(result.output_json, new_message)
            draft.error = None
            break
        except asyncio.CancelledError:
            raise
        except Exception as e:
            draft.error = str(e)[:300]
            print(f"⚠️ [chat-stars] star maker failed (attempt {attempt}/{ATTEMPTS}): {e}")
    if draft.stars:
        try:
            vectors, tokens = await _embed([f"title: {s['title']} | text: {s['description'] or 'none'}" for s in draft.stars])
            draft.billing.add_token_cost(KNOWLEDGE_EMBEDDING_MODEL, tokens, 0)
            for s, v in zip(draft.stars, vectors):
                s["embedding"] = v
                s["embedding_model"] = KNOWLEDGE_EMBEDDING_MODEL
        except asyncio.CancelledError:
            raise
        except Exception as e:
            # embedding が無くても星は保存する(後で埋め直せる)
            print(f"⚠️ [chat-stars] embedding failed, saving stars without it: {e}")
    draft.seconds = round(time.perf_counter() - started, 2)
    return draft


def _record_cost_sync(admin_client, user_id: str, draft: StarDraft, metadata: dict) -> None:
    """請求しない原価の記録(profile_store._record_cost と同じ形)。"""
    cost = sum(r.cost_usd for r in draft.billing.records if r.dimension == "tokens")
    if cost <= 0:
        return
    admin_client.table("usage_records").insert({
        "user_id": user_id,
        "cost_usd": cost,
        "cost_breakdown": [vars(r) for r in draft.billing.records],
        "metadata": {"kind": "galaxy_chat_stars", "charged": False, **metadata},
        "micro_credits_charged": 0,
    }).execute()


async def save_chat_stars(admin_client, *, user_id: str, thread_id: str, user_message_id: str,
                          assistant_message_id: str, draft: StarDraft) -> Optional[dict]:
    """
    作った星を保存し、返答の行のまとめ({"count", "stars": [{"id", "title", "star_count"}]})を返す。
    星が無い・保存できる状態でない(回答が完了していない、メッセージが消えた)なら None。原価はどちらでも記録する。
    """
    summary: Optional[dict] = None
    if draft.stars:
        n = await asyncio.to_thread(lambda: admin_client.rpc("save_chat_stars", {
            "p_user_id": user_id, "p_thread_id": thread_id,
            "p_user_message_id": user_message_id, "p_assistant_message_id": assistant_message_id,
            "p_stars": draft.stars,
        }).execute().data)
        if n:
            row = await asyncio.to_thread(lambda: admin_client.table("chat_messages").select("galaxy_stars")
                                          .eq("id", assistant_message_id).single().execute().data)
            summary = (row or {}).get("galaxy_stars")
    try:
        await asyncio.to_thread(_record_cost_sync, admin_client, user_id, draft, {
            "thread_id": thread_id, "message_id": user_message_id, "stars": (summary or {}).get("count", 0),
            "attempts": draft.attempts, "seconds": draft.seconds, **({"error": draft.error} if draft.error else {}),
        })
    except Exception as e:
        print(f"⚠️ [chat-stars] failed to record cost for message {user_message_id}: {e}")
    return summary
