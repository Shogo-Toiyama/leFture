# v9 — topic 1 ジェネレーター、イテレーター、関数による反復処理

STRATEGY: Shape: a set of parallel ideas comparing three ways to iterate (generator, class-based iterator, first-class function forEach) and their limits. Key points: (1) generators produce values lazily and are one-way (next only); (2) forEach hands the looping to the collection and passes it a function; (3) the one-position iterator cannot do nested loops and changing a collection mid-iteration is dangerous. Hook: the picture of a vending machine that gives one item at a time versus a shopkeeper who hands out everything. Core Why: key points 1 and 2 (generator and forEach). Gotcha: key point 3 (one-way limits, nested loops, mutation). Emphasis: the professor asked the class to think about deleting items during iteration and said it can invalidate iterators; no explicit test claim, so none. Left out: PHP vulnerability aside, Ruby block syntax details, Python list comprehension implementation trivia, and C++ set/map specifics.


## [hook] 🍬 一個ずつ出てくる自販機

[paragraph] 前回は、反復可能オブジェクトと反復子が値の列をどうたどるのかを学びましたよね。今日はその続きで、値を必要な分だけ少しずつ出してくれる仕組みを覗いてみましょう！

[quote] ジェネレーターは、**ボタンを押すたびに一個ずつ出てくる自販機**みたいなものなんです！ 全部を一度に山積みにはしないのがミソですよ。

[paragraph] 普通のリストは、最初からお菓子を全部テーブルに並べておくようなもの。でもジェネレーターは、お客さんが欲しいと言った時だけ次の一個を用意してくれます。


## [core_why] ⚡ 必要な時だけ値を作る魔法

[paragraph] ジェネレーターは、**値の列を作る関数**です。JavaScriptでは関数名の前に星印を付けて、ジェネレーターだと示します。 ⟦s000032⟧⟦s000034⟧

[paragraph] ここが面白いところ！ 関数を呼んだだけでは中身は動かず、`g.next()` を呼ぶたびに **yieldという合図まで走って、値を一つ返して止まる** んです。 ⟦s000036⟧⟦s000040⟧

```javascript
for (let word of gen(3)) { console.log(word); }
```
ループは次の値を自動で取り出し、ジェネレーターが終わるまで回ってくれます。 ⟦s000057⟧⟦s000058⟧

[paragraph] Kotlinでは同じ仕組みを**シーケンス**と呼びます。 無限に続く列も作れて、必要な分だけ取り出せるのが大きな強みです。 ⟦s000063⟧⟦s000070⟧

[callout/info] ジェネレーターは、**値を要求されたときにだけ計算を進める**のが本質です。 ⟦s000040⟧


## [gotcha] 🔁 一方向だけ、そして変更は危険！

[paragraph] ジェネレーターは次の値だけを返す**一方向**の仕組みです。 C++のイテレーターのように前後へ行ったり戻ったりはできません。 ⟦s000107⟧⟦s000111⟧

[paragraph] もう一つの落とし穴は、要素の**forEach**という関数渡しの書き方です。 コレクションが中で順番に回ってくれて、渡された関数を各要素に適用します。 ⟦s000149⟧⟦s000152⟧

[callout/warning] 反復の途中で要素を追加や削除すると、**イテレーターが無効になって大混乱**のおそれがあります。 ⟦s000196⟧⟦s000199⟧

[paragraph] さらに、位置を一つしか持たないイテレーターでは、二重ループ（入れ子ループ）がうまく動きません。 内側のループが同じ位置を共有してしまうからです。 ⟦s000231⟧⟦s000235⟧


## [next_action] 🚀 地図で整理しよう

- ジェネレーターは値を必要な時だけ一つずつ生成する。
- forEachはコレクションに反復を任せ、関数を各要素に適用する。
- 反復の途中の変更や一つの位置だけのイテレーターは、入れ子ループや安全性で問題を起こしやすい。

[paragraph] 次は並行処理モデルと非同期ランタイムに進みます。ここまでの「順番に値を取り出す」考え方が、複数の仕事をどう並べるかにどうつながるのか、楽しみにしていてくださいね！

[paragraph] このカードは要点だけを集めたものなので、詳しい全体像は Deep Notes で確認してください。
