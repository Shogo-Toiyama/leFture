# 2026-12-12 星空View 試作（フェーズ6）

銀河ページ → ワープ → 3Dの星空（星・星雲・星座・引き出し線ラベル）→ 図鑑（スマホ=ボトムシート / PC=サイドバー）を1枚のHTMLで確かめる試作。計画は `../../06_space_view_plan.md`。

## 開く
```
open index.html
```
- 右上のセレクタでデータを切り替え: `試験用の人物（架空・1年分）` = `data_sample.js`（いつでも使える） / `本人（直近のデータ）` = `data_dev.js`（下の手順で作る。git管理外）。
- 銀河でホイール/ピンチで最大まで寄り、さらに寄せる（1.35倍ぶん）か「星空へ ↓」ボタンでワープ。戻りは「← 銀河へ」または星空で最大まで引く。
- 星雲・星座は手で決めたもの（表示確認用）。生成の仕組みはまだ作っていない。
- 試作なので日本語文言をHTMLに直書きしている（本番は l10n）。

## ファイル
| ファイル | 役割 |
|---|---|
| `index.html` | 試作本体（Canvas 2D + 自前の3D投影。three.js なし） |
| `star_forge.js` | 工房（`../2026-11-24_star_visual_tool/index.html`）の星描画を取り出したもの。`python3 build_star_forge.py` で再生成 |
| `figures.js` | 星座の絵と星・線（LLM の出力形式、計画 7-4）。`python3 build_figures.py` で `../2026-12-12_constellation_draw/results/` から生成。今は傘（絵 luna・配置 luna v3）だけ。モチーフ名が一致する星座に使われる（本人データの傘座） |
| `data_sample.js` | 架空の人物「Ren」426星・星雲3・星座1（CPU座＝距離0の例） |
| `export_dev.py` | 開発者本人の星を `data_dev.js` に書き出す（DB読み取りのみ、LLMなし）。**メインリポジトリのルートで** `.venv/bin/python <このフォルダ>/export_dev.py` |
| `check.mjs` | ヘッドレスChromeで PC 1280×800 / スマホ 390×844 を一巡（銀河→ワープ→星空→星座→星雲→星→戻り）。`node check.mjs <出力先> [dev|sample]`。スクショは個人の内容を含むのでリポジトリ外へ出す |
