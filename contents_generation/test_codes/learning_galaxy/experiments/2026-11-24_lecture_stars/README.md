# フェーズ2の実験: 講義の星

作成: 2026-11-24 / 状態: `run.py` 実装済み、dry-run 実行済み（結果は `results/`）。embedding はまだ呼んでいない

## 先に分かっていること（コードと実データで確認済み）
- `CORE_EXTRACTION` の出力（R2 の `pipeline_logs/core_extraction.json`）は、`topics`・`summary`・`title`・`fun_fact_selection`。
  - 各トピック: `idx`・`title`・`topic_type`・`keywords`・`start_sid`・`end_sid`。`keywords` は `{"keyword", "definition"}`（定義つき）の形が大半で、古い講義は文字列だけ（`run.py` は両方を受ける）。1トピックに平均約4.4個。
  - **トピックごとの要約（`summary`）は無い**（講義全体の `summary` だけ）。トピックの要約は後の `DETAIL_CONTENTS_GENERATION` が作る。
- `lecture_topics` は `DETAIL_CONTENTS_GENERATION` が書き、再分析のたびに全削除して作り直す（行の ID が変わる）。DB の `lecture_topics` は開発者・友人2人の680件すべて `ACADEMIC`。
- 再分析は実際にある（3人の講義で、分析のジョブが2回ある講義が16件）。ただし `core_extraction.json` は同じパスに上書きされるので、前回のトピック数は残っていない。**再分析でトピック数がどう変わるかは、データが無く測れない**（開発者の「よくある」を前提にする）。
- R2 の読み取り: `R2StorageService.load_json_cache(path)`。パスは `processing_tasks.result_payload.core_extraction_path`。

## 検証する問い
| # | 問い | 方法 | 合格の目安 |
|---|---|---|---|
| Q1 | `CORE_EXTRACTION` だけで、星1個の材料（タイトル・説明）は足りるか | 3人の全講義の `core_extraction.json` を読み、星の行を作る関数（純粋関数）に通す | タイトルが空でない。説明の元（keywords）がある割合を数える |
| Q2 | `CORE_EXTRACTION` のトピック数と `lecture_topics` の件数は一致するか | 講義ごとに2つを比べる | 一致しない講義を全件リストし、理由を分類（`ACADEMIC` 以外・無料プラン・失敗） |
| Q3 | `ACADEMIC` 以外の種類のトピックはあるか。星にするのは `ACADEMIC` だけでよいか | `topic_type` を全件集計 | 種類ごとの件数 |
| Q4 | 講義の星の1日あたり（開発者・友人2人）は、2026-11-24 の結果（3.63 / 3.24 / 2.17）と一致するか | `CORE_EXTRACTION` から数え直す | 違いが出たら理由を説明できる |
| Q5 | 星の embedding（`gemini-embedding-2`、768次元）に入れる文を、3案（`title` のみ / `title`＋summary / `title`＋summary＋keywords の語）のどれにするか。summary は `lecture_topics.summary`（DETAIL_CONTENTS_GENERATION が書く。CORE_EXTRACTION の `summary` 欄はほぼ空: 開発者 9/219、友人A 92/310、友人B 14/151）。時間・トークン・費用 | dry-run → `--embed-one`（1講義で3案を比べる）→ `--embed-all --variant <案>`。星の近傍（コサイン類似度の上位）を数件見て、意味が近いか目で確かめる | 全件で費用が数セント以内。近傍が不自然でない |
| Q6 | 星を作る関数は、同じ講義に2回かけても同じ結果になるか（作り直しで安全か） | 全件で2回実行して比べる | 完全に一致（ID は講義ID＋idx から決まる） |

## 星の行の作り方（実験で確かめる案）
- `source` = `lecture`、`source_id` = 講義ID、`source_ref` = `{"topic_idx": idx}`。
- `title` = トピックの `title`。`description` = `lecture_topics.summary`（平均130〜190文字。3人の684件のうち空は1件、全ユーザーで1050件中2件）。講義全体の要約は使わない（星ごとに同じ文になるため）。
- `kind` = `learning`。`occurred_at` = 講義の日時（`lectures.lecture_datetime`、無ければ `created_at`）。**1日の獲得数の集計には `created_at` ではなく `occurred_at` を使う**（作り直しで `created_at` が変わるため）。
- `evidence_counts` = `{}`、`star_count` = 1（講義の星は根拠を数えない）。
- 星にするのは `ACADEMIC` のトピックだけ（Q3で確認）。

## この実験でやらないこと
- DB への書き込み。`galaxy_stars` はまだ無い。書き込み（作り直しを1つのトランザクションで行う、`created_at` を保つ、ゴミ箱の講義を数えない）は、migration を書いた後の実装時のテストで確かめる。
- LLM の呼び出し（`CORE_EXTRACTION` の結果をそのまま使う）。

## 実装の前に確かめる（実験ではなくコードの確認）
- 講義・コースをゴミ箱に入れる処理（`lectures.deleted_at` / `courses.deleted_at` を更新する場所）。バックエンド（`main.py`）には完全削除しか見当たらず、ゴミ箱に入れる処理はクライアント側にありそう。コースをゴミ箱に入れたとき、配下の講義の `deleted_at` も更新されるのかは未確認（3人以外も含む全体で、ゴミ箱のコース10件に講義が0件で、判断できなかった）。
- 星の数を数える口は「星の行 ＋ 講義の `deleted_at` ＋ コースの `deleted_at`」を見て、ゴミ箱の講義を除く形にする（削除・復元の処理に手を入れない）。コースだけがゴミ箱に入る場合に備えて、コースの `deleted_at` も見る。
- 開発用のデータベース（本番と別）があるか。無ければ、書き込みのテストの方法（本番のテスト用ユーザーを使うなど）を決める。

## 指標と保存
- 結果は `results/<タイムスタンプ>_*.json` と `_summary.md` に保存（星の数、種類別、不一致の講義、embedding の時間・トークン・費用）。
- 対象は `tools/experiment_privacy/allowlist.json` の3人のみ。コミット前に `python3 tools/experiment_privacy/check_results.py`。講義のタイトルは本人のものだけ載せる。友人の講義の内容（タイトル・keywords）は、同意済みでも要約には載せず、件数だけにする。
- 実行手順: `--dry-run`（R2 とDBの読み取りのみ、embedding を呼ばない）→ 1講義で embedding → 全件。

## 実行コマンド
`.venv/bin/python contents_generation/test_codes/learning_galaxy/experiments/2026-11-24_lecture_stars/run.py --dry-run | --embed-one | --embed-all [--variant title|summary|summary_keywords]`

## 2026-11-24 夕方: 星を作るタイミングの変更案
開発者の要望「embedding はタイトル＋サマリーにしたい」を受けて、星を作るタイミングを `CORE_EXTRACTION` の直後ではなく、`DETAIL_CONTENTS_GENERATION`（`lecture_topics` を書く処理）の後にする案を調べた（決定ではない。`../../02_plan.md` のフェーズ2を参照）。
- `lecture_topics` の行 = `ACADEMIC` のトピック。星の集合と完全に一致する（dry-run で3人 全講義 一致）。summary もここにある。
- `FINALIZE_JOB` は `FIGURE_GENERATION` を待ち、`FIGURE_GENERATION` は `DETAIL_CONTENTS_GENERATION` に依存する。講義の完了は、どのみち `DETAIL_CONTENTS_GENERATION` の後。
