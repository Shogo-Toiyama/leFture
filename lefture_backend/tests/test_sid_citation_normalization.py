import sys
from pathlib import Path
import unittest

# Ensure lefture_backend/ is importable
BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from app.services.helpers.helpers import (  # noqa: E402
    is_strict_sid_body,
    normalize_sid_citations,
    normalize_sid_citations_in_obj,
)
from app.services.chat_units import mark_units, strip_citations  # noqa: E402
from app.services.chat_materials import Material, format_sources_block, normalize_citations  # noqa: E402


class TestSidCitationNormalization(unittest.TestCase):
    def test_single_bracket_strict_sids_normalized(self):
        src = (
            "まとめられました。[s000136-s000139]\n"
            "構造です。[s000191-s000194, s000197, s000377-s000378]\n"
            "This is important[s000123]."
        )
        expected = (
            "まとめられました。⟦s000136-s000139⟧\n"
            "構造です。⟦s000191-s000194, s000197, s000377-s000378⟧\n"
            "This is important⟦s000123⟧."
        )
        self.assertEqual(normalize_sid_citations(src), expected)

    def test_variant_double_brackets_normalized(self):
        self.assertEqual(
            normalize_sid_citations("text 〚s000010〛 and [[s000020-s000022]]"),
            "text ⟦s000010⟧ and ⟦s000020-s000022⟧",
        )

    def test_non_citation_brackets_preserved(self):
        src = "arr[s0] + arr[s1] + [s1, s2] + [0, 1] + [a-b] + [s000123 see above] + [s000123"
        self.assertEqual(normalize_sid_citations(src), src)

    def test_is_strict_sid_body(self):
        self.assertTrue(is_strict_sid_body("s000136"))
        self.assertTrue(is_strict_sid_body("s000136-s000139"))
        self.assertTrue(is_strict_sid_body("s1000-s1005"))
        self.assertTrue(is_strict_sid_body("s01, s02"))
        self.assertFalse(is_strict_sid_body("s0"))
        self.assertFalse(is_strict_sid_body("s1, s2"))
        self.assertFalse(is_strict_sid_body("s000136 extra"))
        self.assertFalse(is_strict_sid_body(""))

    def test_normalize_in_obj(self):
        obj = {
            "topic_idx": 2,
            "review_cards": [
                {
                    "title": "テスト",
                    "content_blocks": [
                        {"type": "text", "text": "本文です。[s000136-s000139]"},
                        {"type": "list", "items": ["項目1 [s000140]", "配列 arr[s1]"]},
                    ],
                }
            ],
        }
        out = normalize_sid_citations_in_obj(obj)
        self.assertEqual(
            out["review_cards"][0]["content_blocks"][0]["text"],
            "本文です。⟦s000136-s000139⟧",
        )
        self.assertEqual(
            out["review_cards"][0]["content_blocks"][1]["items"],
            ["項目1 ⟦s000140⟧", "配列 arr[s1]"],
        )

    def test_chat_units_strip_citations(self):
        src = "まとめられました。[s000136-s000139] 次の文⟦s000140⟧と arr[s1]と ⟦att:abc-123⟧。"
        self.assertEqual(strip_citations(src), "まとめられました。 次の文と arr[s1]と ⟦att:abc-123⟧。")

    def test_mark_units_uses_double_brackets_and_strips_old_citations(self):
        mat = Material(
            key="chat_turn:t1:1",
            kind="chat_turn",
            label="Prev Chat",
            content="前の回答です⟦2.5⟧。次の文です⟦s000010⟧。",
        )
        self.assertNotIn("⟦2.5⟧", mat.content)
        self.assertNotIn("⟦s000010⟧", mat.content)
        formatted = format_sources_block([mat])
        self.assertIn("⟦1.1⟧", formatted)
        self.assertNotIn("‹1.1›", formatted)

    def test_normalize_citations_repairs_angle_and_trailing_backtick(self):
        # 実際の崩れパターン: ⟦1.20›` や ⟦1.24›` でインラインコードと誤爆する形
        mat = Material(
            key="lec:1",
            kind="lecture",
            label="Lecture",
            content="\n\n".join(f"Unit {i} content is detailed enough." for i in range(1, 30)),
        )
        broken = (
            "`server.c` と `client.c` で重複しちゃうことだったんだって⟦1.20›`。これだとバグの温床になるよね⟦1.21›`。\n"
            "役割を分ける**のが大事！⟦1.24›`\n"
            "コード内 `` `⟦1.20›` `` や `⟦1.20›` は残る。"
        )
        normalized = normalize_citations(broken, [mat])
        self.assertIn("だって⟦1.20⟧。", normalized)
        self.assertIn("よね⟦1.21⟧。", normalized)
        self.assertIn("大事！⟦1.24⟧", normalized)
        self.assertIn("`⟦1.20›`", normalized)
        # 21以降の文がインラインコードにならず、後ろの引用も壊れていないこと
        self.assertNotIn("›`", normalized.split("大事！")[0])


if __name__ == "__main__":
    unittest.main()
