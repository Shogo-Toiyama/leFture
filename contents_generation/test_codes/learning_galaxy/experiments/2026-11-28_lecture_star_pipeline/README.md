# 2026-11-28 講義の星をパイプラインに入れる(フェーズA)

## 何をしたか
- 新タスクは作らず、`FINALIZE_JOB` の中で、講義の完了後に「失敗しても講義は完了のまま」の一手として星を作る(開発者と合意、2026-11-28)。
  - 理由: `_run_worker_task`(`main.py`)は、どのタスクでも最後の再試行まで失敗するとジョブ全体を FAILED にする。星の保存の失敗で講義全体を失敗にしないため。
  - 再分析: `/retry-task` のカスケードで FINALIZE_JOB が走り直すと、星も作り直される。
- 本番コード: `lefture_backend/app/services/galaxy_stars.py`(`build_lecture_star` / `rebuild_lecture_star`)、`task_runners.py` の FINALIZE_JOB に 4.6 として追加。
- 作り直しでも `earned_at` は最初の値を保つ(既存の行から読んで `p_star` に渡す)。
- embedding の原価はログに出すだけで、課金レポートには入れない。

## 結果(`check.py`、開発者の講義1つ)
| 項目 | 値 |
|---|---|
| dry-run(`results/20261128_164707_dry_run.json`) | 全項目合格。純粋関数の境目6項目 + 開発者の講義から星ができる |
| run(`results/20261128_164718_run.json`) | 全項目合格。2回の作り直しで1行のまま、star_count 8 = 1 + 子7、768次元、earned_at 不変、合計の星の数も 8 のまま |
| 1回あたりの時間 | 1.59 秒 / 1.00 秒(DB 読み + embedding + RPC) |
| embedding のトークン | 191 / 回 |
| 費用 | $0.0000382 / 回(gemini-embedding-2、$0.20 / 1M)。このテストの合計 $0.0000764 |

## まだ確かめていないこと
- 実際の分析ジョブ(FINALIZE_JOB)を通しての動作。新しい講義を1本分析して確認する。
- 既存の講義へのバックフィル(対象数・費用を dry-run で出して、開発者に確認してから)。
