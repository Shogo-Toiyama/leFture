# v5 on a different case: lecture 2026-11-25 topic 1 「サブタイプ多相性と動的ディスパッチ」 (reasoning low)

Run: `results/*_run_a60ab00c_v5_topic1` — input 21,329 / output 2,237 tokens / $0.003500 / 11.3 s, valid JSON.
Review-cards experiment total: $0.017637 (6 calls).
v5 = v4 + key points ordered by centrality (not lecture order), hook = central theme (not the first idea),
emphasis only when the transcript shows it ("none" otherwise), FINAL CHECK "no invented emphasis".
Reference: production cards (Hydrogen, v0).

## Better than production
- Story shape: core_why = the problem (a `person` variable may hold a student or a professor, so the compiler
  cannot know which `talk` to call) → gotcha = the solution (vTable lookup) + contrast with static dispatch.
- Recap handled as context: micro-topic 1 「サブタイプ多相性の復習」; hook callback correct (11/19 lecture) and bridges
  into today's question.
- Emphasis "none" — correct: the transcript has no "test/exam/important" in s1-432 (only s400 "this one's tricky").
  Production's 「ここ、テストでめちゃくちゃ引っかかりやすいポイントだよ！」 was invented (v0 prompt).
- Map = the 3 planned key points, lines true; natural tease; Deep Notes pointer; no reader-state emotion;
  the unexplained Geek/TickleMe example from production is gone.
- The "recap becomes the main character" problem of 12/01 topic 1 did not occur → that case was special
  (title, first keyword and previous topic all led with the recap).

## Still failing
1. Unseen example: `C.speedUp();` and `get_license_plate` appear without the car/Prius example (s160-182).
2. Dynamic languages (per-object vTables, duck typing; micro-topic 5 = s226-431, about half the segment) are only
   in the plan and the Map line 「オブジェクトごとの vTable」, never explained on a card.
3. Hook metaphor is muddled (「信号が変わるまで待たず、現場を見てから行き先を決める運転手」).
