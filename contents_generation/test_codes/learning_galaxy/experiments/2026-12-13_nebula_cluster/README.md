# 星雲の実験（計画 06 のフェーズ8、2026-12-13）

問い: 星雲（形のない内面のまとまり）を、どう産み、どう育てるか。結論は計画 `06_space_view_plan.md` の 6章と `04_decisions.md`（2026-12-13）。

| ファイル | 中身 |
|---|---|
| `nebula.py` | `fetch`: 開発者の星を DB から読む（`inputs/`、git 対象外）。`run`: 旧計画（embedding の凝集型クラスタリング＋τ＋日ごとの再計算）を再現 |
| `persona.py` | 架空の人物「みお」（講義38・チャットの星74、正解のテーマ T1〜T4 付き）を作り、本番の `_embed` で embedding |
| `inner.py` | 案1: 子の内面の言葉だけで embedding |
| `form.py` | 細かい塊 → LLM 1回で一度に星雲を作る（v1） |
| `step.py` | **本番と同じく少しずつ**: 星10個ごとに LLM 1回（v2〜v5）。`--model`、`--prompt`、`--user persona|dev` |
| `prompts/nebula_step_prompt_v7.txt` | 採用したプロンプト（v5 ＋ 星雲＝気持ち・心地よさ、行動の下の気持ちを読む、気持ちの名前、星と同じ言語）。v5 は v2 ＋ 名前は向かう先の1行 |

結果のまとめ（`results/`、日付順）:
1. `2026-12-13_dev_summary.md` / `2026-12-13_persona_summary.md`: 旧計画の embedding のまとめ方は、話題・場面でまとまり、雪だるまになる
2. `2026-12-13_persona_inner_summary.md` / `2026-12-13_dev_children_survey.md`: 子の言葉の embedding は純度が上がるが拾えない。本番の子には description がある
3. `2026-12-13_form_v1_summary.md`: 一度に作る（本番の条件と違うのでやめた）
4. `2026-12-13_step_v2_summary.md` → `v3` → `v4` → `2026-12-13_step_v2_luna_haiku_x2_summary.md` → `2026-12-13_step_v5_models_summary.md`
5. `20261213_160529_step_v5_dev_gpt-6-luna.md`: 開発者のデータ（2週間分なので産まれず）
6. v6・v7（星雲を気持ちに寄せた版）: `../2026-12-13_constellation_theme/results/2026-12-13_find_v2_nebula_v6_summary.md` に記録

`results/_superseded/` は、子の文に種類名を付けて失敗した回（`persona_inner_summary.md` に説明）。
費用の合計（embedding・LLM）: 約 $0.24（うち Hydrogen 1回 $0.15、Terra 1回 $0.042）。
