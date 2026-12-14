# 星の工房（Star Visual Tool）

Learning Galaxy の恒星の見た目を、つまみで作って決める道具です。
目的は「星のどの条件（データ）を、どの見た目に結びつけるか」を開発者が触って決めることです。
決めた設定は JSON で書き出し、`03_design.md` の `visual_attributes` の方針に書き写します。

- 本体: `index.html` の1ファイルだけ。ビルド不要、ライブラリなし（Canvas 2D と素の JavaScript）。外部から読むのは Google Fonts だけ。
- 正本はこのファイルです。claude.ai の Artifact（https://claude.ai/artifact/ViWy829NwduKd2zCjVgMYK、非公開）は、このファイルを公開したコピーです。

## 開き方

どちらでも動きます。

```sh
# そのまま開く
open contents_generation/test_codes/learning_galaxy/experiments/2026-11-24_star_visual_tool/index.html

# またはローカルサーバー
python3 -m http.server 8765 --directory contents_generation/test_codes/learning_galaxy/experiments/2026-11-24_star_visual_tool
# → http://localhost:8765/
```

ローカルで開いたときだけ、「書き出し」タブに「ファイルに保存」ボタンが出ます。

## 他のエージェント（Antigravity など）へ

- **見る・編集する**: `index.html` を直接編集してください。claude.ai の Artifact は claude.ai にログインした本人しか開けないので、他のエージェントからは見えません。
- **Artifact への反映**: Artifact を更新できるのは、claude.ai に接続した Claude Code だけです。`index.html` を直したら、開発者が Claude Code に「星の工房を再公開して」と頼みます（URL は上のもの）。
- **開発者が決めた設定を読む**: `configs/*.json` を読んでください。開発者が「書き出し」→「ファイルに保存」したファイルを置く場所です（形式は下の「書き出しの JSON」）。まだ無いこともあります。
- **編集したら確認すること**: JavaScript の構文チェック（下のコマンド）と、ブラウザで開いて3つのタブが1つずつ切り替わること。

```sh
python3 -c "import re;t=open('index.html',encoding='utf-8').read();open('/tmp/tool.js','w',encoding='utf-8').write(re.search(r'<script>(.*)</script>',t,re.S).group(1))" && node --check /tmp/tool.js
```

## コードの地図（`index.html` の `<script>` 内、上から順）

| 区切りのコメント | 中身 | 変えたいとき |
|---|---|---|
| `parameters` | `PARAMS`: 見た目のつまみ32個。`[グループ, key, ラベル, 最小, 最大, 刻み, 初期値]` | つまみを足すなら、ここに1行足し、`drawStar` でその `p.<key>` を使う |
| 同上 | `PRESETS`: プリセット（主系列星など9種）。`o` は初期値からの上書きだけ | プリセットを足すなら1要素足す |
| `data conditions` | `CONDS`: データの条件8つ（source, kind, reaction, evidence, future, revisit, age, course）。`type` は `cat`（種類）/ `ord`（順序）/ `num`（数） | 条件を足すなら1要素足し、`defaultMap()` と `SAMPLES` にも同じ key を足す |
| 同上 | `CHANNELS`: 条件で動かせる見た目（`PARAMS` の key の一部） | 動かせる見た目を増やすなら key を足す |
| 同上 | `defaultMap()`: 最初の対応（出どころ → 色温度、種類 → 光条の本数、反応 → 明るさ、根拠 → 伴星、未来 → リング、過去 → 脈動） | |
| 同上 | `SAMPLES`: サンプルの星12個（講義5、チャット7） | 開発者本人のデータ以外のタイトルは入れない（下の「注意」） |
| `state` | 状態と `localStorage`（キー `star-forge-v2`）。保存できない環境でも初期値で動く | 形を変えたらキーの版を上げる |
| `rendering` | `drawStar(ctx, size, p, seed, t)`: 描く順は 光の広がり → 後ろ側のリングと伴星 → コロナ → 本体（表面の模様） → 手前のリングと伴星 → 光条。`seed` は星のタイトルのハッシュ | 見た目の描き方はここ |
| `mapping` | `condN`（条件を 0〜1 に）、`effective(sample)`（土台＋対応 → その星のつまみの値） | 対応の計算式はここ |
| `UI: ...` | プリセット・大きな星・サンプル・各タブ | 画面の文言はここ |
| `UI: export tab` | `exportObj()`: 書き出しの JSON | 形を変えたら `version` を上げる |

対応の計算式: `値 = 土台 + 強さ × ((最小 + n × (最大 − 最小)) − 土台)`。最小・最大は、動かす見た目（つまみ）の範囲。`n` は条件を 0〜1 にしたもの（数の条件は `CONDS` の min〜max で割る。種類の条件は値ごとに決めた位置）。「向きを逆にする」は `n` を `1 − n` にする。根拠の数 → 伴星の数だけは、計算せず 1対1 でそのまま数にする（上限は伴星のつまみの最大 40）。

## 書き出しの JSON

```json
{
  "tool": "star-forge",
  "version": 2,
  "rule": "value = base + amount * ((min + n*(max-min)) - base); ...",
  "base": { "temp": 5800, "size": 1, "...": "PARAMS の key ごとの土台の値" },
  "mapping": {
    "source":   { "channel": "temp", "amount": 1, "invert": false, "positions": { "lecture": 0.82, "chat": 0.08, "diary": 0.4 } },
    "evidence": { "channel": "comp", "amount": 1, "invert": false, "range": [0, 12] },
    "age":      { "channel": "none" }
  }
}
```

`positions` は種類・順序の条件、`range` は数の条件に付きます。

## 注意

- このリポジトリは公開です。`SAMPLES` のタイトルは開発者本人の実験データから取っています。友人など、`tools/experiment_privacy/allowlist.json` にいない人の講義やチャットの内容は入れないでください（`AGENTS.md` の「Experiment Results & Privacy」）。
- これは実験用の道具で、アプリの画面ではありません。そのため文言は日本語で直接書いています（アプリの多言語化のルールの対象外）。
- 見た目は開発者が触って決めるためのものです。ここで決まった対応は、`04_decisions.md` に記録してから本番の設計に入れます。

## 実データタブ（2026-12-14、計画 06 の 5-1・フェーズ7）

本物の星を、本番の対応で並べて「偏っていないか」「単調でないか」を見るタブです。

- データを作る（API は使わない）: `.venv/bin/python contents_generation/test_codes/learning_galaxy/experiments/2026-11-24_star_visual_tool/export_real.py`
  → `data/real_persona.json`（みお、作り物）と `data/real_dev.json`（開発者本人）。`data/` は git に入れない。
- 開く: ローカルサーバーで `http://localhost:8765/?real=persona`（または `?real=dev`）。`file://` で開いたときは「ファイルから…」で選ぶ。
- 対応（チェックで1つずつ外せる）:
  - 土台: `hash(id)` でプリセットを重み付きで選び、つまみを揺らす。光条の本数・向き・自転・模様の細かさはランダム。
  - 子 → 伴星: 数は1対1、大きさ＝強さ（weak/medium/strong）、色＝種類（7種で色相をずらす）。講義の子は中くらいで、親の色に近い。
  - 強さ → 明るさ・光条の本数（2026-12-14 開発者）: チャットはいちばん強い子の強さ（弱 0〜2本 / 中 4本 / 強 6〜8本、強いほど明るい）。講義の星には強さがないので、弱いチャットの星くらいに控えめ。
  - 子の数 → 大きさ: 出どころ（講義・チャット）の中での順位。講義はトピックが多いので、数のままだと講義だけが大きくなるため。
  - embedding の向き → 色温度: 出どころごとの平均を引いてから、その人の星の主な軸2本（主成分）に投影した角度の、その人の星の中での順位。似た星が似た色になる（みおの星座の星は色の輪の13〜21%に収まる。固定のランダムな軸では38〜65%）。本番では星が増えると軸が動くので、色は星が生まれたときに決めて保存する。
  - 星座の星はよく光る（光の広がり・光条）、星雲の星は少し光る。
  - 7日以内は生まれたて（瞬き＋うっすらリング、日がたつと消える）。「今日」はファイルの最後の星の日。
- パネルに、色温度と明るさの分布（出どころ別）と、プリセットの内訳を出す。
