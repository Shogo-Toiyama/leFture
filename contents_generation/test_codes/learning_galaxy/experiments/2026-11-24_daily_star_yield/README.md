# 1日に星が約20個集まるかを確かめる実験（2026-11-24）

問い: 決めた数え方（講義はトピック1つ＝星1個、チャットは案2を根拠1つ＝星1個）で、1日に星が約20個集まるか。

LLM も外部 API も使わない。

- 講義の星は、Supabase の `lecture_topics` を数える（読み取りのみ）。
- チャットの星は、`../2026-11-22_named_star_count/results/20261122_202024_stars.json` を数え直す。
- 開発者の見込みで、今後チャットが増える分を ×1.5 / ×2 として掛ける。

| ファイル | 役割 |
|---|---|
| `run.py` | 集計。`--dry-run` はチャット側だけ（Supabase を読まない） |
| `results/` | `*_yield.json`（数字のみ）と `*_summary.md` |

実行: `.venv/bin/python contents_generation/test_codes/learning_galaxy/experiments/2026-11-24_daily_star_yield/run.py [--dry-run]`

対象は `tools/experiment_privacy/allowlist.json` の3人（開発者・同意済みの友人2人）。
