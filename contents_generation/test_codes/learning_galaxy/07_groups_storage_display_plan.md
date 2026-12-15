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

## 5. Flutter（D4、2026-12-15 見直し）
Web の星空View（`webapp/src/lib/space/` と `components/space/SpaceView.tsx`、約3,500行）を **Dart に書き直す**（`CustomPainter`。WebView は使わない）。作業は main で。

- **同じ場所・同じ見た目**: 星・星雲・星座の場所は id のハッシュと乱数から出す。Dart でも JS と同じ数を出す（32ビット整数の計算をそのまま再現）。最初に、node で出した値と Dart の値が一致するテストを作る。どうしても Dart で書きにくい計算があれば、JS 側を Dart に合わせて変えてよい（開発者、2026-12-15）。
- **恒星の細かい描画**: 工房の `drawStar`（`starForgeCore.js`、工房から自動生成）を Dart に手で移す。表面の模様の画像は星ごとに1回作って使い回す。重いときだけ `FragmentShader` を考える。工房を変えたら Dart も手で直す。近い星は光の玉から細かい見た目へ少しずつ移り変わる（Web の 7b05a854 と同じ）。
- **スマホの画面**: 索引（星座・星雲・星のタブ）と詳細カードは下から引き出すシート。操作は 1本指ドラッグで回す・2本指で拡大縮小・タップで選ぶ（Web のタッチと同じ）。
- **文言**: ARB（`app_en.arb` / `app_ja.arb`）に足す。

| 順 | 中身 | 確かめ方 |
|---|---|---|
| F1 | 読み込み（星・星雲と星座・仲間）と provider。ハッシュと乱数の一致テスト。ローカル保存（2026-12-15 追加: LocalGalaxyStars / LocalGalaxyGroups、スキーマ30。開いた瞬間はローカルで描き、裏で「id と updated_at だけ」を読んで差分を取り直す。完全削除・再分析で消えた星も消える。講義のゴミ箱は毎回調べて hidden に。embedding は持たない。容量は星1個あたり平均約 2.7 KB） | テスト、開発者の件数が Web と同じ |
| F2 | 星空の本体（星は光の玉だけ）: 投影・カメラ・操作・タップで飛ぶ・名札 | シミュレーターで Web と並べる |
| F3 | 恒星の細かい描画（`drawStar` の移植） | 工房と見比べる、手元の実機で重さを測る |
| F4 | 銀河ページからのワープの入口・出口 | 動かして確認 |
| F5 | 索引のシートと詳細カード、文言（2026-12-15: 星雲・星座のタブとカードも F5 で作った。F6 は空の中の霞・絵・線・名前だけ） | 画面を確認 |
| F6 | 星雲の霞・星座の絵と線、星雲・星座のカードとタブ（2026-12-15: 霞・絵・線・名前を移植。作り物データで Web と同じ絵になるのを確認。開発者の本物のデータではまだ描いて見ていない） | 開発者の星雲と橋座が Web と同じ場所・形で出る |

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

## 8. 本番の処理（フェーズ11・12、2026-12-14 決定）
6 の続き。中身（プロンプト・モデル・産む条件）は `06_space_view_plan.md` の 6・7 章と、実験の最新版（星雲 v9、見つける v4、形 v5、配置 v6）。ここは「本番でどう回すか」。

### 8-1. いつ回すか
- **1人1週間に1回**（設定値 `GALAXY_GROUPS_INTERVAL_DAYS = 7`。将来1日1回にするかもしれないので数字だけで変えられる形）。
- 回す人の条件（両方を満たす人）:
  1. 前回の実行（`galaxy_group_runs` の `nebula_step`）から7日以上たっている。初回はなし。
  2. その後に新しいチャットの星が **1個以上** ある。0個なら LLM を呼ばない。
- 巡回（Cloud Scheduler の patrol、毎時0分・30分の本チェック）が、上の人を **前回の実行が古い順** に選び、1人1件の Cloud Tasks に積む。1回に積む上限は設定値（既定50。プロフィールの `PROFILE_PATROL_MAX_THREADS` と同じ作り）。積めなかった人は次の巡回で拾う。
  - 上限 50 × 1日48回 = 1日2,400人、週約1.7万人。足りなくなったら上限を上げる。本当の限界は OpenAI の上限と Cloud Run の台数。
  - UUID から曜日を決める案は使わない（取りこぼしが週単位になる）。初回に全員が一度に対象になっても、上限で日がばらけ、その後はばらけたまま。
- 1件のタスクの中で **星雲 → 星座** の順に回す（星座の見つける段は星雲を使わないので、順番に意味はない）。

### 8-2. 作り始める条件
- **内面の子（trait / value / insight / aspiration）を持つチャットの星が15個以上、3日以上にわたる**まで、星雲も星座も LLM を呼ばない（設定値 `GALAXY_GROUPS_START_MIN_STARS = 15`、`..._MIN_DAYS = 3`）。
- 15 と多めなのは、チャットのオンボーディングを入れるとプロフィール＝星が最初に一気に増えるはずだから。入れた後のでき方を見て決め直す。
- ベクトルの塊を条件に使う案は採らない（12/13 の実験で、親の文のベクトルは内面ではなく話題・場面でまとまった。06 の 209 行）。

### 8-3. 星ごとに覚えるもの（`galaxy_stars.metadata`）
- `metadata.galaxy_groups.nebula = {"verdict": "not_inner", "at": "<日時>", "prompt": "v9"}`: 星雲で「内面ではない」と判定された星。以後は星雲に送らない。
- `metadata.galaxy_groups.constellation = {"verdict": "action" | "not_action", "at": ..., "prompt": "constellation_find_v4"}`: 見つける段に渡した星の判定。`not_action` の星は以後渡さない（開発者の判断 2026-12-15: 入力が減ってもふるまいは同じで、ノイズが減る分むしろ良い）。見つける段のプロンプトの入力の説明に「前の回で行動の星ではないと判定した星は除く」を足した。
- 「待ち」は書かない（メンバーでも not_* でもない星＝待ち）。
- 「新しい星」の判定: `metadata.galaxy_groups.nebula` が無く、どの星雲にも入っていない星（時刻では決めない。処理の途中に生まれた星も取りこぼさない）。手で入れた星雲の星には、最初の実行で `member` の印を付ける。

### 8-4. 費用
- 開発者持ち。ユーザーのクレジットからは引かない。`galaxy_group_runs.cost_usd` に1回ずつ残す。
- 目安（実験の実測）: 星雲1回 約0.1セント、星座の見つける段 約0.1セント、星座が1つ生まれると +約1.1セント（形 0.08、作画 0.92、配置 0.1）。

### 8-5. 配置の確認（配置 v6）
- 残すチェック（**全部プロンプトにも書く**。書かずに検査だけすると毎回同じ失敗になるため）:
  - 番号が正しい・全部の星に点が1つ・線の端が実在の星・同じ線の重複なし
  - 1つにつながっている
  - 線の本数が「星の数−1」〜「星の数+4」
  - 点が 40〜960 の内側
  - 星どうしの距離: 星8個まで100、12個まで80、16個まで60、それより多いと50（コードがその回の数字を `MIN STAR DISTANCE` としてプロンプトに入れる）
  - 線がほかの星の30以内を通らない
- 外すチェック: 交差ゼロ（プロンプトでは「なるべく避ける、本当に交わる軸はよい」に弱める）、線のなす角30°以上、星が絵の線から10以内、星の広がり6割。
- 作画（Terra）の確認は残す: 線25〜70本・SVG の書式・はみ出し・点16個以下（点の上限はプロンプトに足す）。
- **生まれるとき**: Terra が絵と星を1回で出す（作画＋配置 v2。8-8 の試しで、Terra は6枚とも決まりを守り、人の形は luna より良かった）。
- **育つとき**: 絵はそのままで、luna が置き直す（配置 v7＋育つときの追記）。
- **決まりに落ちたとき**: コードが違反をモデル自身の番号で文にして（「星1と4が71しか離れていない」など）、前の答えと一緒に luna に渡す。最大2回、毎回コードで測り直す（モデルは「直した」と言っても座標を変えないことがある）。それでもだめなら、その週は何も書かない（星は自由なままなので、次の週にまた提案される）。作画そのものが壊れていたらやり直さない。
- 見分けどころの一文（「骨組みに使う前に、いちばん大事な見分けどころに星を1つ取っておく」）を作画＋配置と配置の両方に入れた。橋では効かなかったが、害はないので本番に入れる（開発者の判断、2026-12-15）。

### 8-6. 最初の版に入れないもの
- 講義の星（刺さった印・上限、再分析で講義の星のメンバーが外れる問題）。
- 自分像のヒント（`profile_items`、6-4 案A。まだ試していない）。
- 誕生を知らせる専用の画面（星空に出るだけ）。
- 主星の割り当ては仮ルールのまま（主星＝いちばん上の点）。

### 8-7. 監視
- 待ちの星が100個に達したら、ログとメールで開発者に知らせる（TODO 19）。

### 8-8. 配置 v6 の試し（2026-12-14）
結果: `experiments/2026-12-12_constellation_draw/results/2026-12-14_place_v6_summary.md`。

### 8-9. 実装（2026-12-15）
| 場所 | 中身 |
|---|---|
| `lefture_backend/app/services/galaxy_groups.py` | 本体。`run_user`（1人分: 星雲 → 星座）、決まりの確認（`layout_problems` / `art_problems`）、生まれる条件の確認 |
| `lefture_backend/app/services/prompts/galaxy_*.txt` | 星雲 v9、見つける v4、形 v5、作画＋配置 v2、配置 v7、育つときの追記、やり直しの追記（実験のものをそのまま） |
| `supabase/migrations/20261216000000_galaxy_groups_pipeline.sql` | `list_users_due_galaxy_groups`（回す人を選ぶ）、`galaxy_mark_stars`（星ごとの判定を metadata に書く） |
| `lefture_backend/app/main.py` | patrol の `enqueue_galaxy_groups`、`/worker/galaxy-groups`、`enqueue_galaxy_groups_task` |
| `lefture_backend/app/services/helpers/llm_unified.py` | gpt-6.1-terra の価格（$1 / $5、キャッシュ読み $0.05）と推論の設定 |
| `lefture_backend/scripts/run_galaxy_groups.py` | 1人分を手で回す（既定は読むだけ、`--live` で本当に回す） |
| `lefture_backend/tests/test_galaxy_groups.py` | LLM・DB なしの確認 |

- スイッチ `GALAXY_GROUPS_ENABLED`（既定は止まっている）。migration を当ててから Cloud Run の環境変数で true にする。
- タスクの最初に `nebula_step` の実行記録を書く。失敗しても次は7日後（同じ失敗で LLM を何度も呼ばない）。
- 設定値: `GALAXY_GROUPS_INTERVAL_DAYS`=7、`_START_MIN_STARS`=15、`_START_MIN_DAYS`=3、`_PATROL_MAX_USERS`=50、`_WAITING_ALERT`=100、`_QUEUE_NAME`（既定は自分像プロフィールと同じキュー）、`_TASK_MAX_ATTEMPTS`=2。
