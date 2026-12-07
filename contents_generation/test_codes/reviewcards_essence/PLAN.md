# Review Cards: a map of the key points (2026-12-05)

See ANALYSIS.md for symptoms, causes and the developer's goal. Option B chosen: prompt-only change; the
"this is not everything — see Deep Notes" message becomes one generated sentence on the last card (no app change).

## v1 changes (prompts/v1_system.txt, prompts/v1_user.txt; v0_* = production copies)
| cause (ANALYSIS.md) | change |
|---|---|
| purpose implied "cover the whole segment" | new WHAT THE CARDS ARE FOR: light review, prep for next class, map of the most important points; loose but correct sense is enough; one or several key ideas; select by importance, not coverage; simplified is fine, wrong is not |
| 1. strategy maps every micro-topic into 4 cards | strategy = pick key points (and why), one job per card, name what is left out (it stays in the notes, not on the cards); card-types intro says one job per card; core_why "do not squeeze other sub-topics in" |
| 2. examples explained without being shown | VOICE "Show what you talk about": every example/code/output referred to is shown on that or an earlier card; if the transcript refers to unseen code, write a short version or describe it |
| 3. unknown words explained with unknown words | VOICE "Judge clarity from the reader's side" (from Deep Notes READER); Key Terms: use only the terms the chosen key points need |
| 4. emotion aimed at the reader (「スッキリしたかな？」) | removed "relief when the idea finally clicks"; emotion is about the subject; never guess/check/praise the reader's state. Lively tone otherwise kept |
| 5. next_action = recap + "not covered" list | next_action = The Map (2-3 one-line key points) + What's Next (tease / closing reflection) + one sentence pointing to the detailed notes. Uncovered list, its rules and citation requirement removed; examples updated |
| 6. gotcha with several pitfalls | gotcha = the one point most likely to be misunderstood or that makes a key point click (at most two closely related) |
Also: duplicated "Example C" line in the user prompt removed; micro_topics (used by the Course Map) unchanged.

## Planned test (not run yet)
- 1 call, Haiku 5.5 (production will return to Haiku), reasoning low, production code path, prompt v1.
- Case: lecture 2026-12-01 topic 1 (generators/iterators/higher-order functions) — the worst cramming and the
  unseen PHP example. Whole topic (cards are generated per topic; a slice would change the task).
- Reference only: the current production cards (Hydrogen, v0). No Haiku v0 run unless the result needs it.
- Pass criteria (judged by reading):
  1. Each card has one job; core_why carries the key point(s) without a list of sub-topics.
  2. No example/code/output referred to without being shown.
  3. No emotion aimed at the reader's state; lively tone about the subject remains.
  4. Last card: 2-3 one-line key points, next-topic tease, one sentence pointing to the detailed notes; no "not covered" list.
  5. Nothing wrong against the transcript (simplification allowed).
  6. Japanese output, valid JSON with the 4 cards in order.
v1 result: results/REPORT_20261205_v1_topic1.md

## v2 (prompts/v2_*), after the v1 run
Developer: if the topic's message is several important concepts, explain each in a line; if one is main and the
rest are sub-topics, the main one is enough. No full coverage, but what is important must be covered.
- WHAT THE CARDS ARE FOR: parallel key ideas → each gets a short explanation; main + supporting → main only.
  Strategy step decides which shape the segment has first.
- Reader rules: technical terms in the form commonly used in the output language (not literal translations);
  code shown must be readable on its own.
- New FINAL CHECK: plan carried out (every key point explained in its assigned card; every Map point explained
  earlier), one job per card (gotcha one point), followable, correct, emotion about the subject.
- User prompt: instruction text refers to tags (<previous_lecture_context> etc.) instead of ${...}, which removes
  the duplicated content; the tease says the next topic is in the same lecture.
Plan: 1 run with reasoning low on the same topic. If problems look like planning/checking failures, 1 run with
reasoning medium on the same topic (developer's plan).
v2 low/medium result: results/REPORT_20261205_v2_topic1_low_medium.md

## v3 (prompts/v3_*), after the v2 low/medium runs
Developer: gotcha need not be one pitfall. Ideally core_why → gotcha is a story (problem/key knowledge → solution/
application); when the lecture is parallel, gotcha just continues with the next key points. The professor's
strongest emphasis was why pitfalls went to gotcha; it should be highlighted, not be a card type.
- core_why + gotcha = one two-card explanation space; story shape preferred when the lecture has one, otherwise
  key points split in the lecture's order. Each card carries only its assigned key points.
- Strategy: choose the shape (story / parallel) and assign key points to the two cards; mark what the professor
  stressed most → `callout` on whichever card it belongs to (replaces "gotcha must use a callout").
- FINAL CHECK item 2 → only key points, in the chosen shape. Example strategy updated.
- App labels (ja): core_why 「重要ポイント」, gotcha 「ひらめき」 — consistent with the new roles.
Plan: 1 run, reasoning low, same topic.
v3 result: results/REPORT_20261205_v3_topic1.md

## v4 (prompts/v4_*), after the deeper observation (ANALYSIS.md)
Root causes: (A) the prompt assumes "one concept to explain" (hook analogy for the concept, one North Star,
core_why how/why), so a comparison/trade-off segment gets its most concept-like part (a recap) on the cards while
the Map picks up the real content; (B) the previous lecture was looked up by created_at (fixed in helpers.py:
now lecture_datetime, created_at only as fallback; 12/01 → 11/25 verified).
- Plan: find what is new (recap = context), see the segment's shape (one concept / comparison / problem→solution
  / procedure ...), use the professor's signals (explicitly "important" / "on the test", and the topic title; in-class
  questions are this professor's teaching style, not a signal — developer), then pick key points.
- core_concept_identified and the hook follow the shape (for a comparison: the comparison itself / choosing between ways).
- Map = the key points from the plan, no new ones; each line true as written. FINAL CHECK: Map lines true, code valid.
- Tease: show a natural connection if there is one, otherwise just say what comes next.
v5 on 11/25 topic 1: results/REPORT_20261205_v5_a60ab00c_topic1.md
v5 on 12/01 topic 1 (results/*_run_3b78cbfb_v5_topic1, $0.003030): callback treats generators as last time's
material, shape "comparison of iteration methods", emphasis none (correct), gotcha = forEach vs iterator
(nested loops: forEach hard, iterators can hold i and j). Reflected to production in place (backup in inputs/).
Remaining minor: invalid JS `for word of gen(3)`.
Haiku + v0 on 12/01 topic 1 (results/*_run_3b78cbfb_v0_topic1, $0.003478): requested by the developer to see the
original prompt on Haiku (previous-lecture fix active). Compared in the reply/report for tone and length.

## v6 (prompts/v6_*), after Haiku + v0 showed the flatness came from the prompt (1,580 → 802 chars, ！6 → 3, ？2 → 0)
Developer: do not restrict reader-directed lines at all (not bothersome; restrictions kill the fun). Add "narrow
the topics, not the explanation".
- Removed the "Point the emotion at the subject, not at the reader" rule and FINAL CHECK item; restored the
  original emotion line (incl. "relief when the idea finally clicks").
- New WHAT THE CARDS bullet: selecting key points limits which ideas appear, not how much is said; "loose" is
  about precision, not length. Be generous: fewer topics must not mean a shorter or flatter card.

## v7 (prompts/v7_*), after v6 (1,038 chars, ！4, ？0, no bold)
- Bold: Haiku ignores "bold ... if applicable" (production blocks with bold: Gemini 2.5 Flash 55%, Haiku 5.5 6%,
  Hydrogen 52%). Now: every paragraph/quote/callout bolds its 1-2 most important phrases.
- Excitement (developer): new VOICE bullet "Make the reader excited to read on" — build up to the idea
  (surprise, puzzle, the question the student wonders about then the reveal, why it is clever/useful/crazy,
  expectation vs. reality) as examples, not a checklist; "when unsure, choose the livelier version" to offset
  Haiku's restraint.

## v8 (prompts/v8_*): v7 + the articulated Hydrogen techniques (ANALYSIS.md) replacing the v7 excitement bullet:
"create excitement, don't announce it" — paradox up front, voice the objection then reveal, characters with a
line, stakes, story (hero arrives), concrete scale, the twist; examples, not a checklist. v7's content
regressions are treated as run-to-run variation and re-checked here.

## v9 (prompts/v9_*): v8 + FINAL CHECK item "Exciting, not flat" (each hook/core_why/gotcha has at least one
tension-and-release moment created from the content; flat cards are rewritten keeping the content).
Hypothesis: the FINAL CHECK (correctness/constraints only since v2) governs tone; v8's technique list alone did
nothing (！2, ？0). If v9 is livelier, the last check drives tone; if not, Haiku is near its ceiling for this prompt.

## v10 (prompts/v10_*): v9 minus every prohibition in the excitement guidance.
v9 result ($0.003295): ！4, ？0, emotion 3 — the FINAL CHECK item barely helped. Suspected cause: v8 said
"Tacking 'Isn't this exciting?' onto a flat explanation does not work", which forbade Haiku's own way of being
lively (the lines the developer liked in Haiku + v0) while Haiku did not adopt Hydrogen's techniques.
v10: simple open excitement is explicitly welcome; tension-and-release techniques are offered on top;
FINAL CHECK item 5 accepts any lively moment.
v10 result (results/*_run_3b78cbfb_v10_topic1, $0.003431): 1,302 chars, ！6 (= Haiku + v0), ？0, bold 15; hook
compares the two ways (vending machine vs. a clerk who hands out everything); content accurate. Developer: adopted.
v10 is now the production prompt; 12/01 topic 1 cards replaced with this output (backups in inputs/).
Lesson: adding tone instructions moved Haiku a little; prohibitions ("does not work", reader-state rule) removed the
liveliness it had.

## v11 (prompts/v11_*): v10 with technique 3 expanded (developer: Hydrogen's quoted dialogue makes ideas stick).
Data: 「」 per card Hydrogen 2.02 vs Haiku 0.88; speech lines (「…」と言う/聞く/思う) 0.19 vs 0.10; v10 on 12/01 T1:
0.75 and 0. Technique 3 now: personify the parts of a mechanism and write their exchange as a short dialogue
(who asks what, what the other answers), a concept's own voice, the reader's inner voice, named people;
playful lines are fine if they match what really happens. Shortened on request; example changed to a non-CS one (immune system) so it does not overlap the test topic. Not run yet.

## v11 adopted (2026-12-06)
v11 on 12/01 topic 1 ($0.003279): ！8, 「」1, no dialogue, bold 6, content accurate (nested-loop condition right).
v10 vs v11 on 12/01 topic 4 ($0.002846 / $0.001898 with cache): v10 918 chars ！3 ？0; v11 1,271 chars ！7 ？2,
personification (an operation "answers" pending; await "makes room"), hamburger example kept. Production
(Hydrogen + v0) 1,612 chars, crammed. Developer chose v11 as the production prompt; existing cards are not
regenerated (the developer has already studied them).
Review-cards experiment total: 16 calls, $0.048356.

## v12 (prompts/v12_*), developer request 2026-12-06
The developer does read the "not on these cards" list, and free-plan users have no Deep Notes, so the
pointer to Deep Notes is wrong for them. next_action back to 3 parts:
1. Takeaway — a 2-4 sentence paragraph of what to remember (planned key points as takeaways, true as written),
   not a recap of what the cards did; 2. Uncovered self-study list (grounded in "Name What You Leave Out",
   skip condition, own-words heading, citations required — as in v0, without any notes mention);
3. What's Next (tease or closing reflection). All Deep Notes / detailed-notes mentions removed from the prompt;
strategy "Name What You Leave Out" now feeds the list; Example A (no omissions) restored; FINAL CHECK updated.

## v13 (prompts/v13_*): v12 + the main example rewritten (developer: the example itself was not high-energy and
too thin; generic 🎯/🚀 emojis get copied). Example cards (branch prediction, English) now use the techniques:
gambler metaphor, voiced objection ("a computer that just guesses?!") then the twist, a BTB/gshare dialogue,
stakes ("ghost" instructions), a RAT snapshot speaking, bold in every block, slightly more text; emojis tied to
each card (🎲 🔮 👻 🛤️). New rule: each card's emoji fits that card's own content. Example A/B emojis →
placeholders.
v13 result (results/*_run_3b78cbfb_v13_topic1, $0.003353): next_action = takeaway ("覚えておきたいのは二つです…"),
self-study list of 6 cited items, tease; no notes mention; topic-specific emojis (🎟️🔁🪤🧭). Tone about the same
as v11 (！6, 1,002 chars): Haiku copies the example's structure but not its energy. Recurring minor error: forEach's
nested-loop weakness attributed to a shared position. Developer adopted v13 as the production prompt (2026-12-06).
Review-cards experiment total: 17 calls, $0.051709.
