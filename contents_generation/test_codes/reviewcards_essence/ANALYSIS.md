# Review Cards: why recent cards are hard to follow — analysis before any run (2026-12-05)

Cards read: PL course, lecture 2026-12-01 (topics 1-5, Prolog excluded) and 2026-11-25 (topics 1-5), 40 cards.
Both were generated 2026-12-02, i.e. with the temporary model gemini/gemini-4-hydrogen (production returns to
Haiku 5.5 later). No API calls made for this analysis.

## How the input is passed (review_card_generation.py)
- One call per ACADEMIC topic. system = fixed prompt (cached); user = next-topic title + key-term names,
  current key-term names, transcript of the topic range only (no ±20 context; same probability filter as Deep
  Notes), previous lecture topics+summaries (first topic only), all topic titles (final topic only).
- JSON schema: topic_evaluation (3-5 micro_topics, card_mapping_strategy, core_concept_identified) then exactly
  4 cards: hook, core_why, gotcha, next_action. reasoning low.

## Symptoms → suspected causes (with evidence)
1. Too many concepts per card (12/1 T1 core_why: generator, closure, iterable, iterator, JS, Kotlin, one-way
   iteration, C++, higher-order function, forEach; title says "2 methods", body has 3).
   - Prompt: "fit this entire segment into 4 Review Cards" + "map the micro_topics into the 4 cards"; omission
     is framed as "dense materials (math proofs, minor caveats, tangential anecdotes, tedious steps)", so
     sub-concepts never qualify. Contradicts CARD TYPES "focus on the primary mental model".
   - Evidence: 11/25 T1 strategy (R2 pipeline_logs/review_cards.json): "Micro-topic 2・3・4をCore Whyにまとめて"
     → one core_why with dynamic dispatch, vTable, static dispatch, per-object vTables.
   - Key Terms rule ("use that exact term ... explanation the first time") + 5-6 key terms per topic.
2. Examples explained without being shown (12/1 T1 gotcha PHP `$pos`, 12/1 T5 gotcha 「教授の夕食準備の問題」,
   11/25 T1 gotcha Geek/TickleMe).
   - Prompt asks for "concrete examples (ideally the ones the professor used)" but has no rule that an example
     must be shown on the card, and no permission to reconstruct code.
   - The professor's code is on slides, not in the transcript: s000214 "you can take a look at that" (PHP class).
   - Same failure as Deep Notes (Self-Contained Notes).
3. Unknown words explained with other unknown words; many 「（English term）」 tags.
   - Bilingual gloss instruction (original term in parentheses on first mention) × 5-6 key terms per card set.
   - VOICE says "beginner", but there is no calibration like Deep Notes READER ("you overestimate clarity").
4. Space spent on energy instead of the essence (「すごい仕組みだよね！」「スッキリしたかな？」).
   - VOICE: "Every card should have at least one moment of real emotional lift", "not be stingy with exclamation
     marks", "Be generous, not terse", Personification. On a tiny card these compete with the one idea.
   - Deliberate design from the tone experiment (haiku_migration_tone) — a decision for the developer.
5. next_action mostly a list of "not on these cards" items.
   - Strategy step starts from "You CANNOT fit every detail"; the 3-part structure makes the list the default.
6. gotcha becomes a second core card with several items (12/1 T1 gotcha: 3 pitfalls).
   - gotcha definition is broad: mechanism, "Secret Sauce", nuance, hints, deep-dives, pitfalls.

## Unknown / data missing
- Haiku 5.5 behaviour on the current prompt (these cards are Hydrogen).
- 12/1 lecture: no review_cards log in R2, so its card_mapping_strategy cannot be inspected.
- Accuracy of card content against the transcript: not checked yet (this analysis is about followability).

## Goal (developer, 2026-12-05)
- Cards are not a complete review resource. They are a light review right after class, preparation so the
  student keeps up with the next class, and a map of the especially important key points of the whole.
- Aim: the important parts of the topic stick in the head, even as a loose nuance. Core ideas should land for a
  first-time learner; there may be more than one.
- Keep the lively tone. 「すごい仕組みだよね！」 is fine; 「スッキリしたかな？」 feels off.
- The "not on these cards" list exists to say "this is not everything; review fully in Deep Notes", but it is
  not useful in practice, and the developer skips the next_action card every time.

## Deeper observation after v1-v3 (2026-12-05, no API calls)
Data: 4 runs (v1, v2 low, v2 medium, v3) on 12/01 topic 1, their topic_evaluation and Map, and the transcript.

1. The same choice every run. Micro-topics are stable (generators s27-59, Kotlin 61-95, one-way 96-120,
   first-class functions / forEach 121-172, mutation and nested loops 173-241). In 4/4 runs the hook is an
   analogy for generators, core_concept_identified is generator-centred, core_why explains "what a generator
   is", and forEach is never explained on a card — but 4/4 Maps mention forEach. Low and medium behave the same.
2. What the segment actually teaches (transcript): it opens with "last time ... we were talking about generators
   ... to refresh your memory" (s26-28): generators are a recap of the previous lecture. The new material is
   "another way to do iteration ... first class functions" (s121) and the professor's in-class challenges:
   class-based iterator vs generator (s96-100), pros/cons of forEach vs iterator and deleting while iterating
   (s173-176), nested loops (s204-210), a container that is its own iterator cannot nest (s218-237).
   The shape is a comparison of iteration approaches and their trade-offs, not "one concept to explain".
3. The template assumes "one concept to explain": hook = "an everyday analogy or a punchy one-liner defining
   the concept", core_concept_identified = one "North Star" phrase, core_why = how/why of the concept. A
   comparison/trade-off segment does not fit, so the model picks the most concept-like item (generators — the
   recap) for the cards, while the Map ("key points of this topic", whole-topic wording) recovers the real
   content (forEach). The card/Map mismatch is two selection logics, not a reasoning failure.
   v0 avoided this by cramming everything into core_why ("データをたどる2つの方法" incl. forEach); v1-v3 stopped
   the cramming, which exposed that the selection criterion follows the template, not the lecture.
4. Input bug: the "previous lecture" is the wrong one. _get_previous_lecture_id → _find_previous_lecture_id_sync
   orders by lectures.created_at. The 11/25 lecture (lecture_datetime 11-25, sort_order 21) was created on
   12-02, after the 12/01 lecture (sort_order 22), so the 12/01 cards get the 11/19 lecture (inheritance) as
   "last time". All 4 hooks say 「前回は継承…」 while the professor says last time was generators. The model also
   gets no signal that generators are a recap.
5. Lower-level, likely downstream: invalid code fragment, a Map line losing its condition, a forced next-topic
   link (next-topic input is only a title + keywords).

## Production check: invented professor emphasis (v0 prompt), 2026-12-05
Scope: the developer's 40 lectures since 2026-10-01, 848 cards; regex for テスト/試験/クイズ…出る/狙われる,
教授が…強調/重要/注意, ここ(超)重要; each hit checked against the topic transcript (keywords, then the cited sids).
- 12/01 lecture: no such claim on the production cards.
- Claims attributed to the professor (7):
  - false: 11/25 dynamic dispatch T1 「テストでめちゃくちゃ引っかかりやすい」 (no test remark in s1-432; already
    replaced by v5); 11/25 iterators T3 「教授が『ここ超重要！』と問いかけた」 (s878-902: a question, no "important").
  - unsupported: 11/06 T5 「教授が強調した落とし穴」 (s612-620 is a walkthrough of what goes wrong);
    11/25 network T2 「教授が強調していたのは…2点だけ」 (no citation; not verified).
  - partly supported / overstated: 11/06 T1 「教授が特に強調した」 (s111 "There's a bigger problem");
    11/10 T5 「試験でも狙われる最大のポイント」 (s1460-1462 a test remark exists; "最大" overstated).
  - supported: 10/13 T6 「教授が強調したように…効率性」 (s1610-1613 "a big idea ... It's the efficiency").
- 「ここが重要！」 in the card's own voice (4): not a claim about the professor; topics do contain "important".
- Both Haiku-era (10/13, 11/06, 11/10) and Hydrogen-era (11/25) cards do it → prompt-driven: v0 gotcha
  "the professor yelled 'Pay attention to this!'", "Highlight the professor's absolute core message",
  "If a test pitfall was mentioned, include it", callout "Professor's Pro-Tip". v5 removes these and requires
  explicit transcript evidence. Limit: the regex may miss other phrasings.

## How Hydrogen creates excitement vs. Haiku (same v0 prompt), 2026-12-05
Sample: 4 hook / 4 core_why / 4 gotcha cards each from production Hydrogen (11/24-12/05, 120 cards) and Haiku
(11/05-11/23, 232 cards); scratchpad tone_samples.txt. Core difference: Hydrogen creates excitement from the
content (build a tension, then release); Haiku announces it (「ワクワクしませんか？」「ワクワクしますよね！」 appended to
a flat explanation; callouts like 「ポイントは〜です」「教授の一番の警告はこれです！」).
Hydrogen techniques observed:
- Paradox as a punchline: 「通信速度が10倍になったのに、ケーブルを伸ばせる距離は10分の1に縮んじゃう」.
- Voicing the reader's objection (tsukkomi) then the reveal: 「『なんでそんな面倒なルールがあるの！？』とツッコミたくなる…
  でも実は…超合理的な理由が隠れているんです！」, 「ちょっと待ってください。…それなら、なぜ…？」→「理由はここです」.
- Characters with lines: Prolog = 「知ったかぶり博士」 saying 「俺が知らないってことは、そんな事実は存在しないってことだ！」;
  a bridge thinking 「おっ、引っ越したな」; named people (Xさん, Yさん, アリス).
- Stakes: 「大惨事」「バグの温床」「ここからが面白くてちょっと怖いところ！」「大逆転が起きます！」.
- Story: 「昔は…しかし…そこで登場したのが…です！」.
- Concrete scale: 「1本の太い回線（20Gbps）があるかのように」「スレッドのおよそ10分の1から100分の1」「何千もの接続」.
- Twist stated plainly: 「…『アリスはマジメである！』と判定されちゃうんです！」.
- Intensifiers and casual endings: 超, 圧倒的, 超パワーアップ版, みんな大好き, 〜ちゃう; bold in most paragraphs.
