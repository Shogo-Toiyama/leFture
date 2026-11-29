# 引き継ぎ: Learning Galaxy（銀河ページまで実装済み。実機確認の段階）

更新: 2026-11-29 / ブランチ: `feature/learning-galaxy`
読む人: この作業を引き継ぐエージェント・開発者。先に `AGENTS.md` と、このフォルダの `04_decisions.md`（決定ログ。正本。2026-11-29 の項目が最新）を読むこと。古い経緯は書かない。

## 0. 守るルール（AGENTS.md より）
- 推測しない。分からないことは「分からない」と書く。
- UI の文言は ARB（Flutter）と `webapp/src/i18n/locales/{ja,en}.ts` に ja/en 両方で入れる。
- 実験は「少数の特徴的なケースで、1設定ずつ、セント単位」。
- 返信・資料は日本語。

## 1. いまの状態

### 本番に出ている（main、`b7920d3`）
- チャットの星（ルーター `generate_star`、星を作る役、回答完了時に保存、SSE `stars`、`chat_messages.galaxy_stars`）。止めるスイッチ `CHAT_STARS_ENABLED=false`。
- 講義の星（FINALIZE_JOB の中。バックフィル済み）。
- migration `20261129000000_galaxy_chat_stars.sql`。

### このブランチにあって、まだ push していない
- 星を作る役を Haiku 5.5 の推論 none に（`9218c09`。**main には未反映。今の本番は low**）。
- Flutter: チャットの星のエフェクト・回答の詳細の星の数・Home の銀河が集めた星で育つ（`59e44a5`）。
- Web: 同じ内容（`a3a8217` と、その後の10個以下の一粒描き）。
- Flutter: 序盤の銀河（0個は淡い中心光、1〜10個は一粒ずつ、11個から星屑）、**銀河ページ**、背景の星の隠し方。

### 適用済みのもの
- `supabase/migrations/20261130000000_galaxy_activity_stats.sql`（`get_my_galaxy_activity_stats()`）は本番にある（2026-11-29 にサービスキーで呼んで確認。本人の数字が合うかは、本人のアカウントで未確認）。

## 2. 銀河ページ（Flutter。Web は下の 2b）
- Home の銀河をタップで開く（開発ビルド限定をやめた）。`learning_galaxy_page.dart`。
- 上部: 「あなたの銀河」と集めた星の数。下部: 「これまでの活動」カード（授業の数と時間・自分が送ったチャットのメッセージ数）。「くわしく」で Stats 詳細のシート。右上「…」メニューで自動回転 ON/OFF（Home と共有の設定）。日記・星座・星雲は機能ができるまで出さない。
- 取得のルール（`galaxy_activity_stats_provider.dart`）: アプリを開いたとき必ず / 銀河ページを開いたとき必ず（取れなければ保存した値のまま）/ 前面・オンライン復帰は最後に取ってから3時間以上のとき / 再読み込み（Home の引っ張って更新、カードとシートの更新ボタン）は必ず。取った値はローカル（drift スキーマ29、`LocalGalaxyStates`）に持つ。
- 授業の時間は `audio_duration_seconds` が分かる講義だけの合計（322件中132件が空。94件は列ができる前の講義）。
- 背景の星は、銀河の星が詰まっている所で薄くなる（`galaxy_star_coverage.dart`。強さ・格子の大きさは仮の値）。
- 開発ビルド専用の実験室: `galaxy_lab_page.dart`（`/galaxy_lab`。「…」メニューから入る）。調整パネル・成長プレビューはここ。
- 試作: `experiments/2026-11-29_galaxy_page_design/`（Artifact）。

## 2b. Web の銀河ページ（`/galaxy`。未コミット）
- `webapp/src/pages/galaxy/GalaxyPage.tsx`。Home の銀河をクリックで開く。Stats 詳細はモーダル。アプリを開いているあいだ1つの置き場から読む（`lib/galaxyStatsStore.ts`、`hooks/useGalaxyStats.ts`。最初に使ったとき・更新ボタン・チャットで星が生まれたとき・3時間以上たって前面に戻ったときだけ取る。保存しない）。数が分かるまでは銀河を描かない（ふわっと出す）。
- `GalaxyView.tsx` に `interactive`（ドラッグ回転・ホイールとピンチでズーム）と `autoRotate`、背景の星を隠す処理（`lib/galaxyCoverage.ts`）を追加。Home の銀河にも背景の星の処理が効く。
- 表示確認: `contents_generation/test_codes/learning_galaxy_web_page/`（Chrome ヘッドレス。実機のスマホのタッチは未確認）。`learning_galaxy_web_smoke` は「旧版との違いは背景の星が減っただけ」に直した。

## 3. 開発者に確認・実機で見てもらうこと
- 本人のアカウントで、銀河ページのカードに数字が出るか・合っているか。
- 銀河ページの見え方、Home からの遷移、背景の星の隠れ方（強さの調整が要るかもしれない）、描画の重さ。
- Home の読み込み中の見た目（集計値が来るまで既定の銀河→0個の人は淡い中心光に変わる）。
- チャットの星: エフェクト、回答の直後に次を送れるか、`get_my_galaxy_star_counts` が本人の JWT で読めるか。
- 星を作る役の none を本番に出すか。回答モデルを Hydrogen から Haiku に戻すタイミング（`ANSWER_MODEL` の1行）。
- テスト用スレッド「[テスト] 星の保存の確認」は、確認後に開発者が消す。
- `ListTile` の背景色の警告（デバッグビルドのみ）: 長押しの操作シート（`tile_actions_sheet.dart`）が原因で、透明な Material で包んで直した。ほかの `ListTile`（`course_create_sheet.dart` の候補一覧など）は、同じ形だが警告が出たとは確認していない。

## 4. 未決・保留
- 銀河の星に芯のある専用の画像を使う（拡大でのぼやけ対策）。描画が重くなるので後回し。
- センシティブな星の見せ方、銀河の見た目を選ぶ画面と銀河のテーブル（銀河の名前もここで）、オンボーディングの最初の星、星の数の目安（1日20個）の見直し。
- TODO（メモリの todo.md）: アプリ全体の振動、表示言語を増やす。
- `02_plan.md` のフェーズ表は古い（フェーズ2・4・5の演出は完了、3は銀河ページまで実装）。

## 5. 参照
- 決定ログ: `04_decisions.md`。チャットの星の実験: `experiments/2026-11-29_chat_star_maker/`。
- Web・Flutter の序盤の検証: `contents_generation/test_codes/learning_galaxy_web_first_stars/`、`learning_galaxy_flutter_first_stars/`、`learning_galaxy_web_smoke/`。
