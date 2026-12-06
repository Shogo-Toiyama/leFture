# v6 — topic 1 ジェネレーター、イテレーター、関数による反復処理

STRATEGY: Shape: a set of parallel ideas compared side by side (iterator-style iteration vs. first-class function style for-each), plus two pitfalls. Key points: (1) the iterator approach gives you control over the loop, and you can do nested loops with it; (2) for-each passes a function and the container runs the loop itself, which is simple but makes nested loops hard; (3) changing a container while iterating can break the iterator. Hook: a picture of a tour guide walking a group vs. a guide who hands out a tour script. Core Why: key points 1 and 2 (iterator vs. for-each). Gotcha: key point 3 (changing during iteration) and the nested-loop limitation of a container that is also its own iterator. Emphasis: the professor asked the class about pros and cons and said the nested-loop problem is a good answer to look for; no test claim is made. Left out: PHP vulnerability aside, Kotlin and JavaScript syntax details, Ruby block syntax, and the Haskell take reference.


## [hook] 🧭 ガイドの二つのやり方

[paragraph] 前回は、反復可能オブジェクトと反復子が、値の列をひとつずつたどる仕組みだと学びましたよね。今日はその続きで、同じ「列をたどる」を別の方法でやってみます！

[quote] 観光地を回るとき、ガイドに一人ずつ案内させるか、ツアーの台本をみんなに配って「次の場所へ進め」と指示するか。どちらでも全員が回れるけど、主導権の握り方がまるで違うんです！


## [core_why] 🔁 自分で回すか、任せるか

[paragraph] まずは反復子（イテレーター）のやり方です。反復子は「今どこにいるか」という位置を自分で持っていて、次の値を一つずつ取り出します。ループを書く側が主導権を持つイメージですね。⟦s000049-s000050⟧

[paragraph] ジェネレーターは値が要求されたときだけ計算を進める関数で、呼ぶたびに値を一つ返して、次の要求で続きから再開します。Kotlinでは、無限に続く数列も「必要な分だけ」取り出せるので、実はとても便利なんです。⟦s000070-s000072⟧

[callout/info] もう一つのやり方は、for eachです。ループを書く代わりに、要素ごとに呼んでほしい関数を渡すだけ。中の回し方は、コンテナ自身が決めてくれます。⟦s000129-s000133⟧

```kotlin
yummy.forEach { x -> println("I like $x") }
```
渡したラムダ式が、リストの要素を一つずつ受け取って処理してくれます。⟦s000154-s000155⟧


## [gotcha] 💥 ループの中でいじると危険！

[callout/warning] ループの途中で要素を追加・削除すると、反復子が無効になってしまい、思わぬトラブルの元になります。ループ中のコンテナはそっとしておきましょう！⟦s000197-s000199⟧

[paragraph] ところで、for eachには弱点があります。二重ループ（ネストしたループ）で、同じコンテナの要素iと要素jを比べたいとき、for eachだけではうまくいきません。渡された関数は、外側のループの位置を知らないからです。⟦s000204-s000208⟧

[paragraph] 一方、反復子を二つ用意すれば、iとjをそれぞれ別の位置に置けるので、ネストしたループも簡単に書けます。逆に、コンテナ自身が反復子も兼ねている場合は、位置が一つしかないので、外側と内側のループが同じ位置を取り合ってしまうんです。⟦s000231-s000237⟧


## [next_action] 🚀 地図を持ち帰ろう

- 反復子は、自分で位置を持って一つずつ値を取り出す方法です。
- for eachは、関数を渡すとコンテナが反復を代わりに行う方法です。
- ループの途中で要素を変えると反復子が壊れることがあります。
- 二重ループには、位置を別々に持てる反復子が向いています。

[paragraph] 次は、並行処理モデルと非同期ランタイムに進みます。ひとつのプログラムが複数の仕事を同時に進めるとき、CPUを使う仕事と待つ仕事をどう扱うのか、楽しみにしていてください！

[paragraph] このカードは要点だけをまとめたものです。詳しい全体像は、詳細ノート（Deep Notes）にしっかり書いてあるので、あわせて見てくださいね。
