# v8 — topic 1 ジェネレーター、イテレーター、関数による反復処理

STRATEGY: Shape: a set of parallel approaches compared by their strengths and limits (ジェネレーター/イテレーター, 関数を渡すforEach). Key points: (1) the generator is a function that hands out values one at a time and resumes when asked, and it only goes one way; (2) forEach lets the collection drive the loop by taking a function, which makes nested loops hard, while an iterator with two positions handles them easily. Also the rule of not changing a collection while iterating over it. Hook: a vending-machine or one-item-at-a-time picture for choosing how to walk through items. Core Why: key point 1 (generator). Gotcha: key point 2 (forEach vs iterator, nested loops, and the change-while-iterating warning). Emphasis: none (the professor did not explicitly say it is on the test). Left out: Kotlin sequence take function details, Ruby syntax, PHP, Python comprehension internals, and the class code in the JavaScript and Kotlin examples.


## [hook] 🍬 一個ずつ出てくる自動販売機

[paragraph] 前回は反復可能オブジェクトと反復子の基礎を学びましたね。今日は、その続きとして「どうやって値を一つずつ取り出すか」を見ていきます！

[quote] **ボタンを押すたびに一個ずつ出てくる自動販売機**を想像してください。全部を一度に袋に詰めるのではなく、欲しいときに一個だけ出す。今日の主役はそんな仕組みです！


## [core_why] ⚙️ 止まっては再開する関数

[paragraph] まずは**ジェネレーター (generator)** から。これは値を要求されたときだけ計算を進める関数です。値を返すときに **yield** で一時停止し、次の要求で続きから再開します。⟦s000028-s000029⟧

[paragraph] ポイントは、関数の中で何を計算しているかを全部覚えておく必要がないことです。「次の一個をください」と言われるたびに、止まっていた場所から動き出します。⟦s000040⟧

[callout/info] ジェネレーターは、中身がたとえ無限に続く列でも、**必要な値だけを順番に作る**ことができます。Kotlinでは同じ仕組みを sequence と呼びます。⟦s000069-s000070⟧

```javascript
for (word of gen(3)) { console.log(word); }
```
JavaScriptでは、ジェネレーターを普通のループで一つずつ取り出せます。⟦s000057-s000058⟧


## [gotcha] 🔁 一方向か、ループの仕組みか

[callout/warning] ジェネレーターは**一方向にしか進めません**。次の値を出すことはできても、前の値に戻ることはできないのです。⟦s000105-s000112⟧

[paragraph] 次は関数を渡す方法です。forEach のようなメソッドにラムダ関数を渡すと、コレクション自身が中身を順番にたどり、一つずつ関数に渡してくれます。つまり、ループを書くのは**コレクションの側**なのです。⟦s000134-s000139⟧

[paragraph] ところが、この方法では**二重ループ (nested loop)** が書きにくいという弱点があります。外側と内側で同じ位置を共有してしまうからです。一方、反復子を二つ用意すれば、それぞれ別の位置を指せるので、item i と item j を簡単に比べられます。⟦s000207-s000210⟧

[callout/error] 反復の途中で要素を追加・削除するのは危険です。反復子が壊れて、思わぬ問題が起きるかもしれません。⟦s000196-s000199⟧


## [next_action] 🚀 反復の地図を持ち帰ろう

- ジェネレーターは値を要求されるたびに一つずつ出し、一方向にしか進めない
- forEach はコレクションが反復を担当し、関数を一つずつ渡す
- 二重ループには反復子を二つ使うと書きやすい
- 反復の途中で要素を変えると反復子が壊れるかもしれない

[paragraph] 次は、**並行処理 (Concurrency)** と**非同期ランタイム (Asynchronous runtime)** に進みます。待ち時間をどう使うかという話になり、今日の「値を待って取り出す」という考え方がそのまま役立つはずです。

[paragraph] ここにあるカードは大事なポイントだけをまとめたものです。全体の流れや細かい例は、詳しい講義ノート（Deep Notes）にすべて載っています。
