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
