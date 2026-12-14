# 星座を見つける実験（計画 06 のフェーズ9、2026-12-13）

問い: 星座のテーマ（実際の動き方）と形を、どう見つけるか。結論は計画 `06_space_view_plan.md` の 7-1・7-2 と `04_decisions.md`（2026-12-13）。

| ファイル | 中身 |
|---|---|
| `ground_truth_persona.md` | 架空の人物みおの星座の正解（LLM を回す前に書いた） |
| `find.py` | みおの3か月を1週間ずつ再生し、1週間に1回 LLM が星座を見つける。`--prompt v1|v2`、`--nebulae <星雲の結果 json>` |
| `prompts/constellation_find_prompt_v2.txt` | 採用（行動の星だけ・一文と形を一緒に・同じ一文の関門） |

結果（`results/`）:
1. `2026-12-13_find_v1_summary.md`: 星雲と同じ定義だと、星雲の写しが4個できた
2. `2026-12-13_find_v2_nebula_v6_summary.md`: 星雲＝気持ち、星座＝動き方に分けた。星座は足場座・ハンモック座の2個。行動の星の判定 適合率 0.90・再現率 0.96。星雲 v6 → v7 の直しも追記

材料: `../2026-12-13_nebula_cluster/inputs/persona.json`（git 対象外。`persona.py` から作り直せる）。費用: v1 $0.0095、v2 $0.0121。
