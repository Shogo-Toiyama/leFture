# v10 — topic 1 ジェネレーター、イテレーター、関数による反復処理

STRATEGY: Shape: a set of parallel ways to iterate, compared by their strengths and limits. Key points: (1) a generator is a lazy, one-way sequence that yields values on demand (generators are the recap but are taught again with the JavaScript/Kotlin comparison and the one-way limit), (2) forEach passes a function to the collection, which does the looping itself, (3) the limits: changing a collection during iteration can break the iterator, and an iterator shared in one object cannot do nested loops. Hook: a vending-machine picture for lazy one-at-a-time values versus a collection that walks itself. Core Why: key points 1 and the forEach idea. Gotcha: the one-way limit, the forEach-versus-iterator trade-off, mutation danger, and nested loop problem. Emphasis: none (the professor did not explicitly say these are important or on the test). Left out: PHP vulnerability aside, Ruby syntax details, Haskell take origin, Python comprehension implementation, C++ bidirectional iterator details.


## [hook] 🎁 自販機とお任せ係

[paragraph] 前回は反復可能オブジェクトと反復子、そしてジェネレーターの「必要になった分だけ値を作る」仕組みを学びましたね。今日はその続きで、値を取り出すやり方そのものを比べていきます！

[quote] ジェネレーターは**ボタンを押すたびに一個ずつ出てくる自販機**、関数渡しは**お店の人が全部まとめて順番に配ってくれるお任せ係**みたいなもの！どちらも同じ飲み物を届けますが、働き方がまったく違うんです。


## [core_why] ⏸️ 止まって、再開する魔法の関数

[paragraph] ジェネレーター（generator）は、**星印のついた関数**で作られ、**yield**と書かれたところで一時停止して値を返す関数です。JavaScriptでもKotlinでも、呼ぶと値を一個ずつ返し、次の要求で続きから再開します。⟦s000032⟧⟦s000034⟧

[paragraph] ここがポイント！ジェネレーターを呼んだ瞬間には中の処理は走らず、**必要になった分だけ計算が進む**んです。だから、Kotlinの例のように終わりのない無限の列も、丸ごと保存せずに扱えます。⟦s000036⟧⟦s000066⟧

[callout/info] Kotlinでは同じ仕組みを**シーケンス**と呼びます。無限に続くものは、**take**で先頭の何個かだけ取り出して使うのがコツです！⟦s000090⟧⟦s000096⟧

```kotlin
val numbers = generateSequence(7) { it + 1 }
val first5 = numbers.take(5)
for (n in first5) println(n) // 7, 8, 9, 10, 11
```
終わりのない列から、最初の5個だけを取り出して順に表示する例です。⟦s000089⟧⟦s000091⟧

[paragraph] さらに、ループの中の値を取り出す場面にも注目しましょう。forEachに渡すのではなく、**for文で直接ループを回せる**のがジェネレーターの便利なところです。⟦s000057⟧⟦s000059⟧


## [gotcha] 💥 一方通行と、ぶつかる落とし穴

[callout/warning] ジェネレーターは**一方向にしか進めません**。次の値は出せても、一つ前に戻ることはできないんです。⟦s000107⟧⟦s000111⟧

[paragraph] 一方、C++のイテレーターは前にも後ろにも動けるので、この点が大きな違いになります。ジェネレーターは「値の列を一回だけ流す」ための道具だと思うと分かりやすいですよ！⟦s000110⟧⟦s000113⟧

[paragraph] 次に、**forEach**という別のやり方です。ここでは外から回すのではなく、コンテナ自身が要素を一つずつ取り出して、渡された関数に順番に渡してくれます。ラムダ（無名関数）を渡すと、中身の並べ方を知らなくても処理できるのが魅力です。⟦s000136⟧⟦s000161⟧

[callout/error] 反復中にコンテナの要素を**追加・削除すると、イテレーターが無効になって大混乱**の原因になります。⟦s000196⟧⟦s000199⟧

[paragraph] ただし、forEachは**ネストしたループ（nested iteration）が苦手**です。外側と内側で別々の位置を持つ仕組みがないため、二重ループでi番目とj番目を比べるのが難しいんです。イテレーターなら、二つの位置を別々に持てるので簡単に書けます。⟦s000207⟧⟦s000210⟧


## [next_action] 🚀 まとめと次への橋渡し

- ジェネレーターは**値を必要な時だけ作る一方向の列**で、無限列も扱える。
- forEachは**コンテナ自身が走査し、関数に要素を渡す**やり方で、ネストは苦手。
- 反復中の**要素の追加・削除**は危険、イテレーターの位置がずれてしまう。

[paragraph] 次は、並行処理（concurrency）や非同期ランタイムの話に進みます。今日見た「順番に処理を進める」仕組みが、複数の仕事をどう同時に回すかにつながっていくので、楽しみにしていてください！

[paragraph] このカードは要点だけを集めたものです。詳しい全体像は、きっちり書かれた詳細ノート（Deep Notes）で確認してください。
