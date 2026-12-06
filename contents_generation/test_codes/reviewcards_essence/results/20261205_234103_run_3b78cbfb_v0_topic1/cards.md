# v0 — topic 1 ジェネレーター、イテレーター、関数による反復処理

STRATEGY: Micro-topics 1 and 2 are combined into the core_why, which explains that generators are lazy and that an iterable can also act as an iterator. Micro-topic 3 and the nested-iteration part of 5 form the gotcha: one-way iteration, mutation during iteration, and why a single shared position breaks nested loops. The forEach mechanism from micro-topic 4 is introduced in the hook and the core_why briefly. Omitted for the next_action Uncovered list: the detailed JavaScript syntax comparison, the PHP segment at the end, and the Python list comprehension remark, which are tangential or dense.


## [hook] 🎁 開けるまで中身がわからない箱

[paragraph] 前回は、ポリモーフィズムや動的ディスパッチのように、実行時に『どの処理を呼ぶか』を決める仕組みを見ましたよね。今日はその延長で、値の列をどう順番に取り出すかを見ていきます！

[quote] ジェネレーターは、全部のプレゼントを倉庫に並べておく代わりに、『次が欲しい！』と言われたときだけ一個ずつ箱を開けて渡してくれる、気の利いた配達員みたいなものなんです！

[paragraph] 普通に全部用意しておくと、無限に続く列なんて絶対に保存できませんよね。でもジェネレーターなら、必要になった分だけ作るので、無限の列だって平気なんです。ちょっと不思議でワクワクしませんか？


## [core_why] 🔁 ジェネレーターは『呼ばれるまで止まる』関数

[paragraph] ジェネレーター（Generator）は、クロージャーのような関数で、値の列を作る役目を持っています。ここが一番大事なポイントなのですが、ジェネレーターを呼び出しても、中身はすぐには実行されないんです！⟦s000028⟧⟦s000036⟧

[paragraph] ここで**yield**が登場します。yieldは『ここで一旦止まって値を返すよ、次に呼ばれたら続きからね』という合図です。JavaScriptでは関数名の前にアスタリスクを付けるだけで、ジェネレーターだと示せます。⟦s000032⟧⟦s000034⟧⟦s000035⟧

[paragraph] さらに面白いのは、JavaScriptのジェネレーターは、呼び出した時点でイテレーター（Iterator）であり、イテラブル（Iterable）でもあるという点です。つまり、普通は『コンテナからイテレーターを取り出す』という二段階の手順が、一気に済んでしまうんですね。⟦s000038⟧⟦s000054⟧

```javascript
for (const word of gen(3)) { console.log(word); }
```
ループに渡すだけで、ジェネレーターが次々に値を返してくれます。⟦s000057⟧⟦s000058⟧

[paragraph] 一方、Kotlinではこの二つは別物として扱われ、Kotlinではジェネレーターのことをシーケンス（sequence）と呼びます。呼び出すとイテラブルが返り、そこからイテレーターを明示的に取り出す必要があります。Kotlinの無限シーケンスは、take関数で最初の数個だけ取り出すのがお約束です。⟦s000063⟧⟦s000069⟧⟦s000077⟧⟦s000088⟧⟦s000092⟧


## [gotcha] 💥 一方通行と『途中で荷物を入れ替える』危険

[callout/warning] ジェネレーターは一方向にしか進めません。C++のイテレーターのように、前に戻ったり、後ろに進んだりはできないんです。だから『次の値』を出すだけの道具だと覚えてください！⟦s000105⟧⟦s000110⟧⟦s000111⟧⟦s000112⟧

[paragraph] もう一つの大きな落とし穴が、反復の途中でコレクションを書き換えることです。たとえば、ループを回しながら要素を追加したり削除したりすると、イテレーターが指していた位置がズレてしまい、とんでもないバグにつながります。⟦s000196⟧⟦s000197⟧⟦s000198⟧⟦s000199⟧

[paragraph] さらに、ネストしたループには大きな壁があります。内側と外側のループが、同じコレクションの『同じ位置カーソル』を共有してしまうと、内側ループが動くたびに外側の位置まで壊れてしまいます。だから、二つの独立したイテレーターを持てる設計でないと、ネストした反復はうまくいかないんです。⟦s000229⟧⟦s000231⟧⟦s000233⟧⟦s000235⟧⟦s000210⟧

[callout/info] 教授の結論はシンプルです。『反復している最中に、そのコレクションを変更してはいけない』。そしてイテレーターを使えば、同じコレクションに複数の位置を持たせて、ネストした比較もスムーズにできます。⟦s000197⟧⟦s000209⟧⟦s000210⟧


## [next_action] 🚀 反復の仕組みを押さえよう

[paragraph] 今回は、ジェネレーターが必要な分だけ値を返す遅延的な仕組みを学びました。さらに、Kotlinのシーケンスや、関数を渡すforEachによる反復、そして一方通行や変更時の危険、ネストした反復の難しさまで見てきました。

[paragraph] ここからは、まだ紹介しきれなかった細部を、自分でも確認してみてください。

- JavaScriptでジェネレーターの戻り値がnextとdoneを持つ仕組みの詳細 ⟦s000040⟧⟦s000044⟧
- Pythonのリスト内包表記がジェネレーターのような関数で実装される話 ⟦s000117⟧⟦s000119⟧
- PHPの脆弱性の例 ⟦s000245⟧⟦s000247⟧

[paragraph] さて、ここまでで『値を順番に取り出す』仕組みが見えてきました。では、その値を取り出す処理そのものを、もっと効率よく、同時に進めるにはどうすればいいのでしょう？次回は並行処理と非同期ランタイムの世界へ入っていきます。ここからが本当に面白いところですよ！
