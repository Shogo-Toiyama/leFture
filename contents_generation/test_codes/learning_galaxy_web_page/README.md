# Web の銀河ページ(/galaxy)の表示確認

実際の `GalaxyPage` を Chrome(ヘッドレス)で動かし、通信とログインだけを偽物にして確認した。モデル API・本番データは使わない(利用料 0)。
数は URL の `?stars=N&lang=ja|en&fail=1` で作る(`fixtures.ts`)。

確認したこと(`results/20261129_galaxy_page.json`):
- 540個・7,300個・3個で、上部のタイトルと星の数、下部の「これまでの活動」(授業の数と時間・チャットの数)が出る。ja/en。
- 「くわしく」で Stats 詳細のモーダルが開き、星の内訳・講義・チャット・時間の注意書きが出る。
- 「…」メニューが開き、自動回転にチェックが付く。OFF にしたあと、ドラッグとホイールで見た目が変わる。
- 取得に失敗したときは、カードが出ず、星の数は「–」。

確認していないこと: 実機のスマホでのタッチ操作(ピンチ)、描画の重さ(全画面)、本物のログインでの数字。
画像は `SHOT_DIR` に出る(コミットしない)。

実行: リポジトリのルートから `node contents_generation/test_codes/learning_galaxy_web_page/build.mjs`、続けて `SHOT_DIR=<出力先> node contents_generation/test_codes/learning_galaxy_web_page/run.mjs`。Chrome の場所は `CHROME_BIN`。
