# Web の銀河を Flutter と同じ描き方にする(2026-11-29)

Web アプリの `webapp/src/components/GalaxyView.tsx` を、Flutter の `galaxy_data_provider.dart`(生成)と
`galaxy_view.dart`(描画)の移植に置き換えた。マーケティングサイト(`website/`)の銀河は変えていない。

同じ集めた星の数・同じ大きさ・同じカメラ(初期の向き、自動回転なし、既定の画角)で両方を PNG にし、並べて比べる。
モデル API は使わない(利用料 0)。画像は `patched/`(コミットしない)。

実行(リポジトリのルートから):
1. `node contents_generation/test_codes/learning_galaxy_web_flutter_parity/build.mjs`
2. `node contents_generation/test_codes/learning_galaxy_web_flutter_parity/run_web.mjs`(Chrome ヘッドレス。動きを減らす設定で止めた絵)
3. `cd user_interface && flutter test ../contents_generation/test_codes/learning_galaxy_web_flutter_parity/flutter_render_test.dart`
4. `.venv/bin/python contents_generation/test_codes/learning_galaxy_web_flutter_parity/compare.py`(`patched/side_*.png` に左 Flutter・右 Web)

結果: `results/20261129_summary.md`
