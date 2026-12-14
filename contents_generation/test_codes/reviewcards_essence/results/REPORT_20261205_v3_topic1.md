# v3, lecture 2026-12-01 topic 1 — result (reasoning low)

Run: `results/*_run_v3_topic1` — input 16,990 / output 2,239 tokens / $0.003054 / 12.4 s, finish=stop, valid JSON.
Review-cards experiment total: $0.011081 (4 calls).

## Better
- Story shape works: plan chose "generator's mechanism → its limits". core_why = what a generator is (not run
  until asked, stops at yield, iterable + iterator); gotcha = the limits (one-way, mutation during iteration,
  nested loops) as one coherent chapter instead of two unrelated pitfalls.
- Nested-loop limit stated correctly on the card (「クラス自体がイテレーターを兼ねる設計では」).
- Emphasis marked with a callout; Fido-style everyday image (屋台の串) reused in gotcha to explain one-way.

## Still failing
1. The Map lists something no card explains: 「関数を渡すforEachは便利ですが…」 (3 of 3 runs since v1). The plan
   did not even include forEach as a key point this time.
2. Higher-order functions (third item of the topic title 「ジェネレーター、イテレーター、関数による反復処理」) are never
   explained; the plan called the segment "parallel" but still did not make the parallel items key points.
3. Code is invalid JS (`for word of gen(3) { … }`) and `gen` is not shown.
4. Map line 2 drops the condition and becomes wrong: 「イテレーターは一つの位置で進むため、変更や入れ子ループには注意」.
5. The next-topic tease forces a link that does not exist (「並べて比較するにはどうすればいいのか、次は並行処理…」); also
   in v2.

## Causes (from the prompt)
- Map: "the 2-3 key points of this topic" invites topic-wide points instead of the planned key points; FINAL CHECK
  item 1 is not enough to stop it.
- Key-point choice: nothing tells the model that the ideas named in the topic title are usually the key points.
- Tease: "Focus on the connection from this topic to that one" forces a connection even when there is none.
- Map line wording: no rule that a shortened line must keep the condition that makes it true.
