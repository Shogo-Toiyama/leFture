# Home の銀河 ⇄ 銀河ページの切り替え(View Transitions)の確認

Flutter の Hero のように、Home の銀河の枠が全画面へ広がって銀河ページになり、戻るときは縮んで Home に戻るかを、Chrome(ヘッドレス)で確かめる。
Home は `.home-hero` と同じ枠に本物の `GalaxyView` とクリック処理を置いた最小のもの(本物の HomePage はデータ取得が多いため)。
銀河ページは本物(本番と同じく遅延読み込み)。通信・ログインは `../learning_galaxy_web_page/fixtures.ts` の偽物。モデル API なし(利用料 0)。

実行(リポジトリのルートから): `node contents_generation/test_codes/learning_galaxy_web_transition/build.mjs`、
続けて `SHOT_DIR=<出力先> node contents_generation/test_codes/learning_galaxy_web_transition/run.mjs`(`W`・`H` で画面の大きさ)。

結果: `results/20261129_summary.md`
