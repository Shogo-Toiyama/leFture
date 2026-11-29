# 引き継ぎ計画: 「講義・チャットで星が増え、銀河が育つ」を最後までつなぐ

作成: 2026-11-28 / ブランチ: `feature/learning-galaxy`（push 前）
読む人: この作業を引き継ぐエージェント・開発者。先に `AGENTS.md` と、このフォルダの `04_decisions.md`（決定ログ。正本）を読むこと。

## 0. ゴールと進め方

**ゴール**: 講義を完了すると星が増える → チャットをすると星が増える → 星が増えると銀河が育つ。ここまでを動かす。星座・星雲は後回し。

**守るルール（AGENTS.md より）**
- 推測しない。分からないことは「分からない」と書き、DB・コード・実験で確かめる。
- プロンプトは英語のみ。UI の文言は ARB（Flutter）に ja/en 両方で追加し、直書きしない。
- 本番のファイルを直接いじる前に、`contents_generation/test_codes/<フォルダ>` で実験する。API を呼ぶ前に必ず dry-run。レイテンシ・トークン・費用を記録し、`results/` に残す。
- 実験結果をコミットする前に `python3 tools/experiment_privacy/check_results.py` を実行する。
- 返信・資料は日本語。

## 1. 今の状態（確認済み）

| 区分 | 状態 | 根拠 |
|---|---|---|
| DB | `galaxy_stars` は「1行＝親、子は `children`(jsonb)」。本番に push 済み。`star_count`（=1+子の数）は DB が計算 | `supabase/migrations/20261128000000_galaxy_stars_parent_children.sql`、`experiments/2026-11-24_lecture_stars/db_check_v2.py` が全項目合格 |
| DB 関数 | `replace_lecture_star`（service_role のみ）、`galaxy_star_counts_for`、`get_my_galaxy_star_counts`（本人用） | 同上、および 20261124 の migration |
| 成長の式 | `drawn = a × earned^b`（上限なし）。半径は巨大より先も広がる。6万粒のチップを調整画面に追加済み | `user_interface/lib/application/galaxy/galaxy_growth.dart` |
| 講義の星の形を作る関数 | `build_lecture_star`（親＋ACADEMIC トピックの子）。**実験コードの中だけ**にあり、本番コードにはまだ無い | `db_check_v2.py` |
| 本番コードからの利用 | **まだ無い**。`lefture_backend` にも `user_interface/lib` にも `galaxy_stars` を使う箇所は見つからなかった | grep で確認 |
| 本番に残っている星 | 開発者の講義 `3c5ca517-…`（8個）のみ | 同上 |

**まだ確かめていないこと**: メッセージ削除に星が合わせて消える・戻るトリガー、スレッド／講義の完全削除トリガー、`get_my_galaxy_star_counts` を本人の JWT（RLS）で呼ぶこと、6万粒の実機での描画の重さ。

## 2. 決定済み事項（要点。詳細は `04_decisions.md`）

- 親も子も1個の星として数える。星は一度生まれたら変えない（合体・後から子を足すことはしない）。例外は講義の再分析で、その講義の行を丸ごと作り直す。
- 講義: 親＝講義（名前は手動の `title`、無ければ `title_generated`）、子＝ACADEMIC のトピック。説明は `lectures.summary`。
- チャット: ルーターはメッセージごとに「星を作るか（True/False）」だけ判断。True なら裏の「星を作る役」が、メッセージ内の話題ごとに親を1つ、その話題の要素を子として作る。親にも子にも LLM が名前を付ける。同じ話題が前のメッセージにあっても、新しいメッセージなら新しい親。
- チャットの子の種類は7つ: 経験・出来事 / 性格・クセ / 価値観 / 興味・おもしろがり / アイデア / 目標・やりたいこと / 気づき。「その他」と「人との関わり」は無し。
- 「過去と未来のつながり」は星づくりから外した。復習チャットも通常チャットと同じ扱い（問題を解くだけなら星なし）。
- 星の数はサーバーが星のテーブルから数える。星の数の列は持たない。ローカル（drift）には「見た目」と「最後に数えた数」を持つ。
- `earned_at`（銀河に加わった日時）は今から入れる。復習で星が加わる仕組みは後回し。
- Free プランは全トピックが星になる。チュートリアル講義は星なし。
- スレッドの削除: ゴミ箱の間は星を隠し、復元で戻し、完全削除で消す。編集で消えたメッセージの星は消えたまま。
- embedding は親だけ（講義: 「タイトル＋講義要約」、チャット: 「名前＋説明」）。
- 星雲・星座は成長の式に含めない（それぞれ別テーブルが星をまとめて持つ）。
- 子の `attributes`（見た目を決める条件）は、最初は「種類」と、チャットなら強さ（弱い/中/強い）。**【仮】開発者は明示的に確認していない。実装前に確認すること。**

## 3. 作業計画

依存関係: A → B は独立に進められる。C（アプリ）は A のあとが望ましい。D は B のあと。

### フェーズ A: 講義の星をパイプラインに入れる

1. **新タスク `GALAXY_STARS_GENERATION` を追加**（依存は `DETAIL_CONTENTS_GENERATION`）。
   - 追加が必要な箇所（確認済みの場所）:
     - `lefture_backend/app/main.py` のタスク一覧（約 782 行）と、ワーカーのパス表（約 3395 行 `"/worker/..."`）
     - `lefture_backend/trigger_analysis.py` のタスク一覧（約 74 行）
     - `lefture_backend/app/services/task_runners.py` に実行関数（`DETAIL_CONTENTS_GENERATION` は約 2534 行。同じ作りに合わせる）
     - `main.py` 約 2967 行のキャッシュ表は、必要なら確認
   - 中身: `build_lecture_star` を本番コードに移し、embedding を1回呼び、`replace_lecture_star` を呼ぶ。LLM は使わない（トピック要約と講義要約をそのまま使う）。
   - 名前が無い講義は星にしない（`build_lecture_star` が `None` を返す）。
2. **`FINALIZE_JOB` の依存に入れるか決める。** 入れると、星の失敗で講義全体の完了が遅れる／止まる。入れないと、完了直後は星の数が合わないことがある。**未決。** 推奨案は「入れない。失敗しても講義は完了とし、ログと再実行で拾う」だが、既存のタスク失敗時の挙動（再試行・失敗の伝播）を `main.py` で確認してから決める。
3. **再分析の扱い**: 再分析で同じタスクが走れば `replace_lecture_star` が行を作り直す。ただし `earned_at` も作り直しで「今」に戻る点を確認する（`p_star` に `earned_at` を渡せば保てる）。
4. **チュートリアル講義は星を作らない**。判定方法（フラグ・ID）はコードで確認する。**未確認。**
5. **バックフィル**: 既存の講義すべてに星を作るスクリプトを `contents_generation/test_codes/` に置く（先に dry-run）。embedding の費用は前に約0.03ドルと見積もったが、「親だけ」に変わったので**再見積もりすること**。実行の前に、対象ユーザー・講義数を開発者に見せて確認を取る（本番書き込みのため）。
6. 検証: 新しい講義を1本分析して、星が1行できること、`star_count` と `galaxy_star_counts_for` の値が合うこと。

### フェーズ B: チャットの星

1. **ルーター**: `chat_service.py` の `ROUTER_SCHEMA`（約 257 行）に `generate_star`（Bool）を追加し、`lefture_backend/app/services/prompts/chat_router_prompt.txt`（英語のみ）に判定基準を書く。基準の方向: アイデア・性格の共有・興味を示した反応は True、ただ問題を解くだけは False。
2. **星を作る役**（新しいプロンプトと呼び出し）。メッセージ1つ → 話題ごとの親（名前・説明）＋子（7種類のどれか・名前・説明・強さ）。
   - 紛らわしい例をプロンプトに入れる（例:「いつも焦る」→ 性格、「昨日のテストで焦った」→ 経験）。
   - 実行はチャットの返答の裏（バックグラウンド）。保存は `(message_id, topic_idx)` で一意（重複した送り直しは DB が弾く）。
   - 親の `kind` も同じ7種類にするかは**未決**。決めてから実装する。
3. **実験（先にやる）**: `contents_generation/test_codes/learning_galaxy/experiments/` に新しいフォルダを作る。本番の実データ（Supabase のチャット）と本番のコードで試し、次を測る: ルーターの精度（True/False）、星を作る役の品質と名前、レイテンシ、トークン、費用。**使うモデルは最新の情報を Web で確認してから決める**（AGENTS.md）。過去の実験（`2026-11-24_relabel_by_thread` など）の結果を先に読むこと。実験の進め方は、手法を開発者に確認してから API を呼ぶ。
4. センシティブな話題の扱いは**未決**。星の名前に出してよいかを、実験で出た例を見て相談する。
5. 本番の組み込み後に、メッセージの削除・復元・スレッド削除の各トリガーを、テスト用のスレッドで実際に確かめる（本物のチャットを動かさない）。

### フェーズ C: アプリの配線

1. Flutter のプロバイダーで `get_my_galaxy_star_counts` を読み、`galaxyLookForEarnedStars`（`galaxy_growth.dart`）につなぐ。Home と銀河ページの両方。既存: `application/galaxy/` に `galaxy_data_provider.dart`、`galaxy_state_provider.dart`、`galaxy_home_preview.dart`。
2. **銀河テーブル**（ユーザーごとの見た目設定: 中心の色・パレットなど）を新しく作る。星の数の列は持たない。
3. ローカル（drift）に「見た目」と「最後に数えた数」を持つ。オフラインで増えた分は「最後の数＋Outbox」で表示し、サーバーが確定する。詳細な星・星座の画面はオンラインのみ。Outbox の既存の仕組み（`lecture_controller.dart` などで使用）に合わせる。
4. 講義の分析完了後・チャットの返信後に星の数を更新する。
5. 銀河ページを本番用にする（今は `kGalaxyPageEnabled = kDebugMode || isTestMode`）。Auto Rotate は付けない。ページの見た目は**開発者と一緒に設計する**。新しい文言は ja/en の ARB に追加。
6. 6万粒の実機描画（profile ビルド）の重さを確認する。

### フェーズ D: 仕上げ

- `02_plan.md` を、親と子のモデルに合わせて書き直す（今は古いトピック単位の記述が残っている）。
- 実験結果のコミット前にプライバシーチェックを実行する。
- 決定は `04_decisions.md` に、未決は `concept/01_open_questions.md` に追記する。

## 4. 未決事項（開発者に聞く・相談するもの）

1. 星の作成を `FINALIZE_JOB` の依存に入れるか（フェーズ A-2）。
2. チャットの親の `kind` も7種類にするか。
3. 子の `attributes`（種類＋強さ）の確定。
4. センシティブな話題の星の扱い。
5. 最初の星（オンボーディング）。チュートリアル講義は星なしの前提。
6. 講義の星を「分析完了」でなく「復習」で加える案（後で）。
7. Free から下げたとき何を失うか。
8. 講義の星の正式な名前の付け方（今は講義タイトルのまま）。
9. 銀河ページの見た目。
10. 1年単位で銀河を切り離す機能（約1年後）。

## 5. このコミットに含めていないもの

- `experiments/2026-11-24_star_visual_tool/`（星の工房。別のエージェントに引き継ぎ済み）
- `learning_galaxy/README.md` の星の工房の案内1行
- `contents_generation/test_codes/gemini4_hydrogen_swap/`（`inputs/` を `.gitignore` に入れるか、開発者に未確認）

## 6. 参照

- 決定ログ: `04_decisions.md`（2026-11-27、2026-11-28 の項目）
- データモデル: `03_design.md` の「0. 1行＝親の星、子の星は jsonb」
- 未決事項: `concept/01_open_questions.md`
- 本番確認の結果: `experiments/2026-11-24_lecture_stars/results/20261128_143014_db_check_v2.json`
- 直近のコミット: `2062a8d`（成長の式）、`c15dd29`（migration）、`9a502cd`（確認スクリプト）、`974ad14`（文書）
