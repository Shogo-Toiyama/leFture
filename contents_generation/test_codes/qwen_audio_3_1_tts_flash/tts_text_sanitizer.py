#!/usr/bin/env python3
"""Sanitize Deep Notes and Review Cards text for TTS playback tests.

Strips non-spoken structural/decorative markup (internal citations, Markdown
heading hashes, leading emojis, bold markers, inline backticks, code-fence
wrappers, list bullets, table separator rows) while preserving spoken content,
English parenthetical terms, code tokens, dots, and dollar signs.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
from typing import Any, Dict, List

_LEADING_EMOJI_RE = re.compile(
    r"^[\U0001F300-\U0001FAFF\u2600-\u27BF\uFE0F\u200D\s]+"
)
_CITATION_RE = re.compile(r"\s*⟦[^⟧]+⟧")
_CODE_FENCE_RE = re.compile(r"^[ \t]*```[^\n]*$", flags=re.MULTILINE)
_HEADING_RE = re.compile(r"^[ \t]*#{1,6}[ \t]+(.+)$", flags=re.MULTILINE)
_TABLE_SEP_RE = re.compile(
    r"^[ \t]*\|?(?:[ \t]*:?-{2,}:?[ \t]*\|)+[ \t]*:?-{2,}:?[ \t]*\|?[ \t]*$",
    flags=re.MULTILINE,
)
_BULLET_RE = re.compile(r"^[ \t]*[-*+][ \t]+", flags=re.MULTILINE)
_LINK_RE = re.compile(r"\[([^\]\n]+)\]\([^)\n]+\)")
_BOLD_ASTERISK_RE = re.compile(r"\*\*([^*\n]+?)\*\*")
_BOLD_UNDERSCORE_RE = re.compile(r"__([^_\n]+?)__")
_ITALIC_ASTERISK_RE = re.compile(r"(?<!\*)\*([^*\s][^*\n]*?)\*(?!\*)")
_INLINE_CODE_RE = re.compile(r"`([^`\n]+)`")


def _clean_heading(match: re.Match[str]) -> str:
    title = _LEADING_EMOJI_RE.sub("", match.group(1)).strip()
    if title and title[-1] not in "。．.!?！？":
        return f"{title}。"
    return title


def sanitize_for_tts(text: str) -> str:
    """Clean Markdown and internal tags while keeping code, symbols, and parens."""
    cleaned = text.replace("\r\n", "\n")
    cleaned = _CITATION_RE.sub("", cleaned)
    cleaned = _CODE_FENCE_RE.sub("", cleaned)
    cleaned = _HEADING_RE.sub(_clean_heading, cleaned)
    cleaned = _TABLE_SEP_RE.sub("", cleaned)
    cleaned = _BULLET_RE.sub("", cleaned)
    cleaned = _LINK_RE.sub(r"\1", cleaned)
    cleaned = _BOLD_ASTERISK_RE.sub(r"\1", cleaned)
    cleaned = _BOLD_UNDERSCORE_RE.sub(r"\1", cleaned)
    cleaned = _ITALIC_ASTERISK_RE.sub(r"\1", cleaned)
    cleaned = _INLINE_CODE_RE.sub(r"\1", cleaned)

    lines: List[str] = []
    blank_pending = False
    for raw_line in cleaned.splitlines():
        line = raw_line.strip()
        if not line:
            if lines:
                blank_pending = True
            continue
        if blank_pending:
            lines.append("")
            blank_pending = False
        if line.startswith("|") and line.endswith("|"):
            cells = [c.strip() for c in line.strip("|").split("|") if c.strip()]
            line = "、".join(cells)
        line = re.sub(r"[ \t]{2,}", " ", line)
        lines.append(line)

    return "\n".join(lines)


def review_card_to_tts_text(card: Dict[str, Any]) -> str:
    """Convert a Supabase review_cards row into sanitized TTS-ready text."""
    parts: List[str] = []
    title = str(card.get("title") or "").strip()
    if title:
        title_clean = _LEADING_EMOJI_RE.sub("", title).strip()
        if title_clean:
            parts.append(
                title_clean
                if title_clean[-1] in "。．.!?！？"
                else f"{title_clean}。"
            )

    content = card.get("card_content") or []
    if isinstance(content, list):
        for block in content:
            if not isinstance(block, dict):
                continue
            btype = block.get("type")
            if btype == "list":
                items = block.get("items") or []
                for item in items:
                    sanitized = sanitize_for_tts(str(item))
                    if sanitized:
                        parts.append(sanitized)
            else:
                text = block.get("text")
                if text:
                    sanitized = sanitize_for_tts(str(text))
                    if sanitized:
                        parts.append(sanitized)
    elif isinstance(content, str):
        sanitized = sanitize_for_tts(content)
        if sanitized:
            parts.append(sanitized)

    return "\n\n".join(parts)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Preview sanitized TTS text from saved Deep Notes / Review Cards JSON.",
    )
    parser.add_argument(
        "--deep-notes",
        type=Path,
        default=Path(__file__).resolve().parent / "inputs" / "deep_notes_samples.json",
    )
    parser.add_argument(
        "--review-cards",
        type=Path,
        default=Path(__file__).resolve().parent / "inputs" / "review_cards_samples.json",
    )
    parser.add_argument("--max-chars", type=int, default=400)
    args = parser.parse_args()

    if args.review_cards.exists():
        cards = json.loads(args.review_cards.read_text(encoding="utf-8"))
        print("=== REVIEW CARDS (SANITIZED PREVIEW) ===")
        for card in cards:
            text = review_card_to_tts_text(card)
            print(f"\n--- Card {card.get('id')} ({card.get('card_type')}) ---")
            print(text[: args.max_chars])

    if args.deep_notes.exists():
        notes = json.loads(args.deep_notes.read_text(encoding="utf-8"))
        print("\n=== DEEP NOTES (SANITIZED PREVIEW) ===")
        for note in notes:
            text = sanitize_for_tts(str(note.get("note_contents") or ""))
            print(f"\n--- Deep Note {note.get('id')} ---")
            print(text[: args.max_chars])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
