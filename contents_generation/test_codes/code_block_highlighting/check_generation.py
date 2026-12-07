import argparse
from copy import deepcopy
from pathlib import Path
import sys

from dotenv import load_dotenv
from jsonschema import Draft202012Validator

BACKEND = Path(__file__).resolve().parents[3] / "lefture_backend"
sys.path.insert(0, str(BACKEND))
load_dotenv(BACKEND / ".env")

from app.services.chat_materials import normalize_citations
from app.services.helpers.helpers import (
    _load_prompt,
    _render_conditional_sections,
    normalize_sid_citations,
    normalize_sid_citations_in_obj,
)
from app.services.logic.review_card_generation import REVIEW_CARD_SCHEMA

EDITS = {
    "topic_details_generation_prompt.txt": [
        ("for programming syntax/algorithms, and", "with a language tag (use `text` for pseudocode or plain text), and"),
    ],
    "chat_answer_prompt.txt": [
        ("code blocks for code).", "fenced code blocks with a language tag (use `text` for plain text or pseudocode))."),
    ],
    "review_cards_generation_prompt.txt": [
        ("For programming code, set `\"language\": \"<python|cpp|etc>\"`.",
         "Use the language name for code or `text` for pseudocode, and tag any Markdown code fence."),
        ('  - Required fields: `"type": "code"`, `"code_string": "<string>"`\n'
         '  - Optional fields: `"language": "<language_name or \'latex\'>"`, `"explanation": "<string>"`',
         '  - Required fields: `"type": "code"`, `"code_string": "<string>"`, `"language": "<language_name|latex|text>"`\n'
         '  - Optional fields: `"explanation": "<string>"`'),
    ],
}


def check(*, candidate: bool) -> None:
    for name, replacements in EDITS.items():
        prompt = _load_prompt(name)
        for old, new in replacements:
            if candidate:
                assert prompt.count(old) == 1, name
                prompt = prompt.replace(old, new)
            assert new in prompt, name
        assert _render_conditional_sections(prompt, {})

    schema = deepcopy(REVIEW_CARD_SCHEMA)
    definitions = schema["properties"]["review_cards"]["items"]["properties"]["content_blocks"]["items"]["anyOf"]
    code = next(block for block in definitions if block["properties"]["type"]["enum"] == ["code"])
    if candidate:
        code["required"].append("language")
    validator = Draft202012Validator(code)
    validator.check_schema(code)
    for language in ("python", "java", "text", "latex"):
        validator.validate({"type": "code", "code_string": "a[s000123]\n", "language": language})
    assert not validator.is_valid({"type": "code", "code_string": "x"})

    block = "~~~~python\na[s000123] = '⟦99⟧'\n~~~\n~~~~\n"
    assert normalize_sid_citations(block + "Outside [s000123]") == block + "Outside ⟦s000123⟧"
    assert normalize_citations(block + "Outside ⟦99⟧", []) == block + "Outside"
    card = {"type": "code", "code_string": "a[s000123]", "explanation": "Outside [s000123]"}
    assert normalize_sid_citations_in_obj(card) == {**card, "explanation": "Outside ⟦s000123⟧"}
    print("Three prompt instructions, four code languages, missing-language rejection and code preservation passed. Zero LLM calls.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--candidate", action="store_true")
    check(candidate=parser.parse_args().candidate)
