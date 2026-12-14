# 設計: 星雲・星座を Supabase に保存し、Web と Flutter の星空View に出す（2026-12-14）

前提: 計画 `06_space_view_plan.md` の 4-2（置き方）・6（星雲）・7（星座）・8（データの持ち方の案）。この文書は 8 を実装できる形に詰めたもの。
最初に入れるのは開発者のアカウントの2つ（星雲「ものを作る喜び」、星座「橋座」）。後で本番の処理（フェーズ11・12）が同じテーブルに書く。

## 0. 決めること（開発者）
| # | 問い | 推奨 |
|---|---|---|
| D1 | 星座の星がゴミ箱に入ったときの扱い（9-1 では「いったん消す」） | 行は消さず、**読むときに隠す**（星が戻れば星座も戻る）。2-3 |
| D2 | 星雲・星座の場所（4-2 では「id から決める」） | id の並び順ではなく、**生まれた順の番号 `slot` を保存**して、そこから決める。後から増えても前のものが動かない。4-1 |
| D3 | 手で作った星座（今回の橋座）を本番のデータと区別するか | `origin = 'manual'` を残す（表示は同じ）。後で消したり作り直したりするときに見分けられる |
| D4 | Flutter の順番 | ピッチの後。Flutter にはまだ星空View（星だけ）も無いので、星空View の移植と一緒に入れる。5 |

## 1. テーブル（migration 1本: `supabase/migrations/20261215000000_galaxy_groups.sql`）
`galaxy_stars` は変えない（「星は変わらない」）。

```
galaxy_groups
  id uuid pk, user_id uuid fk auth.users on delete cascade,
  kind text check (kind in ('nebula','constellation')),
  slot int not null,                 -- その人の中で生まれた順（kind ごと、0,1,2,…）。場所はここから決める（4-1）
  name text not null,                -- 星雲: 「ものを作る喜び」 / 星座: 「橋座」
  summary text not null default '',  -- 星雲: 一文 / 星座: 見つける段の一文（動き方）
  story text,                        -- 星座: 物語（本人に見せる）
  shape text, motif_en text,         -- 星座: 形（「橋」）と作画への指示
  art jsonb,                         -- 星座: 作画 {art:[{d,w,dash,fill}], dots:[{x,y,r}]}（1000×1000、y 下向き）
  layout jsonb,                      -- 星座: 配置 {points:[{star_id,name,x,y}], lines:[{a,b,part}]}（a,b は star_id）
  layout_version int not null default 1,  -- 星が増えて配置をやり直すたびに +1
  attrs jsonb not null default '{}', -- 種類ごとの細かい値。星座: {kind:'how', center:'love_of_thing', distance:2, scenes:[…]}
                                     --   星雲: {color: 0..1}（任意。無ければ id から）
  origin text not null default 'pipeline' check (origin in ('pipeline','manual')),
  born_at timestamptz not null,      -- 生まれた日（演出・並び順）
  deleted_at timestamptz, created_at, updated_at
  unique (user_id, kind, slot)

galaxy_group_members
  group_id uuid fk galaxy_groups on delete cascade,
  star_id uuid fk galaxy_stars on delete cascade,
  user_id uuid,                      -- RLS 用（galaxy_groups と同じ）
  kind text,                         -- galaxy_groups.kind の写し（下の一意制約に使う）
  role text check (role in ('member','core','turn')),  -- core = 星座の主星 / turn = 転機の星
  joined_at timestamptz not null default now(),
  primary key (group_id, star_id)
  unique (star_id, kind)             -- 1つの星は星雲1つ・星座1つまで（星雲と星座の両方には入れる。7-6）

galaxy_group_runs                    -- 処理の記録（いつ・どのモデル・費用・結果）。今回の取り込みもここに1行残す
  id, user_id, kind ('nebula_step'|'constellation_find'|'constellation_shape'|'constellation_draw'|'constellation_place'|'manual_import'),
  model text, prompt_version text, cost_usd numeric, result jsonb, created_at
```

- RLS: 3つとも「本人は読める（`user_id = auth.uid()`）、書くのは service_role だけ」。`galaxy_stars` と同じ。`galaxy_group_runs` は本人にも見せない（RLS で select なし）。
- 注意（フェーズ11で対応）: 講義の星は再分析のたびに `replace_lecture_stars()` で消して作り直すので、`galaxy_group_members.star_id` の外部キー（on delete cascade）で、講義の星のメンバーが外れる。刺さった講義を星雲・星座に入れるときに、作り直しの後でメンバーを付け直す（トピック番号で対応を取る）。今回の2つはチャットの星だけなので影響しない。
- `art` は1星座 約10〜30KB（実験の出力）。1人に星座が数十個でも数百KB なので、jsonb のままでよい。

## 2. 読み方
### 2-1. クライアントが読むもの
今の Web の星の読み方（`galaxyStarList.ts`: RLS つきの select）に合わせ、RPC は作らない。
1. `galaxy_groups`（自分の、`deleted_at is null`）: 全部の列。
2. `galaxy_group_members`（自分の）: `group_id, star_id, role`。
星の一覧はすでに読んでいるので、メンバーは星の id で結ぶだけ。

### 2-2. いつ読むか
星空View に入ったとき、星と一緒に（今の星のキャッシュと同じ扱い）。

### 2-3. 見せないもの（D1）
- 星雲: ゴミ箱の星（講義・コースがゴミ箱、`deleted_at`）はメンバーから外して数える。星雲そのものは出す（0個になったら出さない）。
- 星座: メンバーに見えない星が1つでもあれば、その星座を出さない（線と絵がその星を前提にしているため）。星が戻れば出る。
- どちらも**行は書き換えない**（読むときに決める）。

## 3. 今回の2つの取り込み（1回だけのスクリプト）
`lefture_backend/scripts/import_galaxy_groups.py`（service_role）。
- 入力: 開発者の user_id、実験の結果ファイル
  - 星雲: `2026-12-13_nebula_cluster/results/20261214_050056_step_v9_dev_gpt-6-luna.json`（N1）
  - 星座: `results/20261214_051000_find_byhand_dev.json`（一文・星・主星）、`results/20261214_050448_shape_v5_dev_gpt-6-luna.json`（名前・物語・形）、`2026-12-12_constellation_draw/results/20261214_050455_live_dev_bridge_gpt-6.1-terra.json`（art）、`…/20261214_050523_place_v5_dev_bridge_gpt-6-luna.json`（points・lines）
- 実験の `S01…` は、`inputs/dev.json` のチャットの星を（日付, id）で並べた順の番号。これで本物の `galaxy_stars.id` に戻す。
- 配置の点 `n` → star_id: 実験と同じ規則（主星がいちばん上の点、残りは上から順）。主星 = S05（動画検索アプリを作った）。
- `--dry-run`（既定）: 書く内容を表示するだけ。対応が取れない星があれば止まる。`--write` で書く。同じものを二度書かない（user_id・kind・name が同じなら飛ばす）。
- **本番の DB に書く操作なので、`--write` の前に開発者に確認する。**

## 4. Web（`webapp/src/lib/space/`）
試作 `experiments/2026-12-12_space_view/index.html` にすでにある描き方を、`spaceEngine.ts` に移す。

### 4-1. 場所
- 中心: `slot` からフィボナッチ球の点（点の数は固定 64。試作は「まとまりの数＋2」で、増えると全部が動いたので直す）。半径は星雲 50〜63、星座 62（×WS）。
- 星雲の星: 中心のまわりに `hash(star_id)` で散らす。広がりは `cbrt(星の数/18)`。
- 星座の星: 板の上の `layout.points`。板の向きは中心を向く向きから 25〜70°、id から決める（7-4）。
- どこにも属さない星: 今のまま。

### 4-2. 描くもの
- 星雲: モヤ（試作の、メンバーの色から作る柔らかい雲）。メンバーの星は少し明るく（試作: 明るさ ×1.1）。
- 星座: 正面から見たときだけ、絵（太さごとに淡く）と線。メンバーの星は明るく、光条を最低4本（試作: ×1.3）。主星は名札に必ず出す。
- 名札: 星座名・星雲名を星の名札より優先する。

### 4-3. 図鑑と詳細カード
- タブ: 星座・星雲・星（数が0のタブは出さない。試作と同じ）。
- 星雲のカード: 名前、一文、星の一覧（押すとその星へ）。転機の星には印。
- 星座のカード: 名前、絵のサムネイル（`art` と線を小さく描く）、物語、一文、星の一覧（主星に印）。
- 選ぶと、そのまとまりが画面に収まる位置へ飛ぶ（星座は正面から）。
- 文字はすべて i18n（en・ja）。

## 5. Flutter（D4）
- いまの Flutter には星空View（星だけ）もまだ無い。順番は次のとおり。
  1. データ: `infrastructure/galaxy/galaxy_space_repository.dart`（星・まとまり・メンバーを読む）と provider。
  2. 星空View（星だけ）の移植: `CustomPainter`。恒星の詳細描画（`drawStar`）をどう作るかは 9-3 の宿題。
  3. 星雲・星座: Web の 4 と同じ規則（同じ式・同じ hash）。場所は同じ式から出るので、Web と同じ場所に出る。
- 2 が大きいので、ピッチの後に始める。

## 6. 本番の処理とのつながり（フェーズ11・12、今回は作らない）
- 星雲のステップ・星座の見つける段→形→作画→配置は、それぞれ `galaxy_groups` / `galaxy_group_members` に書き、`galaxy_group_runs` に記録する。
- 星座が育つとき: 新しい星を members に足し、配置をやり直して `layout` を上書き、`layout_version` を +1（前の配置は runs に残る）。
- 星雲の名前は変えない（6-2）。

## 7. 進め方
| 順 | 中身 | 確認 |
|---|---|---|
| 1 | migration を書く → ローカルで適用して確認 | 開発者が本番に適用（または許可） |
| 2 | 取り込みスクリプト `--dry-run` → 内容を見せる → `--write` | 書く前に開発者の確認 |
| 3 | Web: 読み込み・場所・描画・図鑑・カード | 型チェック・ビルド、開発者がブラウザで確認 |
| 4 | Flutter: 5 の順 | ピッチの後 |
