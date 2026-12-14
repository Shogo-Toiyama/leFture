# Deep Notes: intuitive explanation without leaving the lecture (2026-12-06)

## Problem
Lecture L17 (0c4e572b), topic 2, Rust trait passage (s000268-s000288). The production note restates the
spoken transcript almost sentence by sentence:
- s000278-s000280 "knows nothing about the trait / don't have to specify / doesn't have to say anything"
  -> 「何も書いていない」「一切知らなくてもよい」
- s000282 "We implement eat and drink on behalf of the dog" -> 「犬の代わりに実装される」 (mistranslation; `impl Ingest for Dog`)
- Code is described by where words appear (「struct Dog の定義がトレイトについて何も書いていない」), not by what happens.
The developer understood it instantly from the chat's one-liner (Dog first, then attach the skill later), which
restates s000278-s000281 with an image and adds no new claim.

## Suspected causes in the production prompt (v0_production.txt)
1. Evidence on (almost) every sentence + "Exhaustive Coverage (CRITICAL)" -> safest strategy is 1 transcript sentence = 1 note sentence.
2. Faithfulness rule covers how to explain as well as what to teach; "Bold analogies are not necessary here."
3. Code: "explain it line by line" -> describes text positions.
4. GOAL: "complete knowledge database", "without losing any technical density" outweigh "approachable".

## v1 changes (prompts/v1.txt)
- GOAL: understandable when read alone; every point kept, depth on core ideas, minor points brief.
- New "WHAT IS TAUGHT vs HOW IT IS EXPLAINED": claims only from the lecture; explanation re-told, not restated
  sentence by sentence; per-idea self-check with open-ended (non-checklist) devices; removal test.
- Evidence: a bracket covers the text since the previous bracket; new source -> new bracket (apple example);
  added explanation sits next to its lecture point and shares its bracket; every paragraph/list entry ends with a bracket.
- Code: explain what happens and why each part is there. Removed "Bold analogies are not necessary here."
- Deliberately NOT added: a rule to rewrite negations as positive statements (it is unknown whether negation
  itself hurt understanding; negation can be essential). Judge from the output first.

## Planned run (not executed yet)
- 1 call, Haiku 5.5, reasoning low, production code path, prompt v1.
- Input: topic 2 narrowed to s000268-s000288 plus the production ±20 context (60 lines, 3,492 chars).
- Baseline: production note in Supabase (no regeneration).
- Estimate: ~4.8k input tokens ($0.10/M) + ~2-4k output incl. thinking ($0.50/M) ≈ $0.0015-0.0025.
- Known limit: a small slice may make the model more elaborate than on a full topic.

## Pass criteria (judged by reading)
1. s000278-s000282 is explained by meaning, not restated sentence by sentence; no 「代わりに」 mistranslation.
2. At least the core idea is easy to picture; whatever device is used sits next to its point under that point's bracket.
3. No new claim fails the removal test (e.g. no unstated comparison with Java/Python, no unstated benefit).
4. All points of s000268-s000282 present: Dog has name/stomach/bark; Ingest has only declarations -> interface
   inheritance; Rust calls the interface a trait; Dog knows nothing of the trait when defined; impl links them later.
5. Brackets: each bracket points to the sentences behind the text it covers; no uncovered teaching paragraph.

## v2 changes (prompts/v2.txt), after the v1 trait run (results/REPORT_20261205_v1_trait.md)
Developer feedback: the reader knows nothing of the field; Haiku finds its own text clear, but students do not.
"Imaginable" is one means toward understanding, not a target or template.
- New READER section: first-time learner who does not know even "basic" terms; you overestimate clarity,
  so judge each sentence from the reader's side; simplest accurate words; no piling of new terms.
- "Make each core idea click" (with the "add nothing" exit) -> "Aim for Real Understanding": goal is actual
  understanding; devices listed as means, not requirements; no same pattern everywhere.
- WHAT/HOW section: states it never appears in the notes (no lecture/slide/invented-example mentions).
- Invented examples: "shown on a slide" -> "something the reader cannot see"; present as the notes' own.
- Coverage (revised after developer feedback): never drop a concept/rule/edge case; examples and small details
  (names, values, sample uses) are kept by default; they may be shortened, replaced or dropped only
  when they would make the notes harder to follow (omission is the exception). Same for "Use Concrete Examples Actively".
- Form of explanation is free: plain words, imagined situation, text diagram in a code block, or a figure placeholder.
Planned: same slice, 1 call (~$0.002). Same pass criteria, except: criterion 2 = "a first-time learner can follow each sentence" (not "has an image");
criterion 4 = every concept of s268-282 present; examples kept by default (dropping Dog's stomach/bark or the Fido
usage is acceptable only if keeping them would have made the note harder to follow).

## v3 (prompts/v3.txt), after the v2 runs
Problem: from v1 on, all 3 outputs dropped the lecture's three options (interface / subclass / implementation,
s268) and collapsed it to two; v2 also changed "does not expose" into "cannot use". Production kept "3 options".
Output length grew at the same time (1,738 → 1,958 / 2,182 / 2,572 chars), so this is content simplification,
not shortening.
Root cause (from the diffs): v1 removed the completeness anchor (Exhaustive Coverage CRITICAL, technical density)
and replaced it only with permissions ("minor points brief", "coverage does not mean equal length"); no rule said
that content is fixed and only the explanation is simplified. v2 added "rewrite it more simply" (ambiguous:
content or wording) and "not merely that the notes are correct" (de-prioritises exactness).
Goal: content = everything said, exact meaning, not a summary; easiness only by adding explanation → longer notes.
Changes: GOAL states "content fixed, explanation made easy; never remove/merge/loosen; usually longer";
READER "explain more simply — by adding explanation, not by saying less"; re-telling never changes content;
"exactly as the lecturer meant it" replaces "not merely correct"; Coverage restored to "everything, at the
lecturer's level of detail" (only a confusing example may be replaced or, last resort, dropped); new FINAL CHECK
against the [topic] lines. Test setup: keyword names only (meta-language fix confirmed in v2-kwnames).
v3 result: results/REPORT_20261205_v3_kwnames_trait.md — content restored; English headings and fewer
understanding aids. Proposed v4: FINAL CHECK covers both goals (content intact AND a first-time reader can
follow each sentence, fixing by adding explanation); headings in the output language.
v4 result: results/REPORT_20261205_v4_kwnames_trait.md

## v5 (prompts/v5.txt)
- Role Usage → "What Counts as Lecture Content": labels are automatic/rough; everything the lecturer presents is
  content in any form (questions to the class, quizzes, the lecturer's answers) and is taught as plain explanation
  with setup, options and answer; student-initiated exchanges are used only where the answer stays within the
  lecture's material. (Developer's intent for "INTERACTION = secondary": keep off-lecture student Q&A out.)
- Headings: example headings all made placeholders (「Key Takeaway」 was the only literal one and was copied:
  47 of the developer's 96 recent Japanese notes in production have the English heading 「## 🎯 Key Takeaway」);
  Language line says never copy an example heading.
v5 x2 result: results/REPORT_20261205_v5_kwnames_trait_x2.md

## v6 (prompts/v6.txt)
- FINAL CHECK = the four goals: content intact / nothing added (incl. own rules, categories, generalizations) /
  followable / self-contained (no lecture, class, speaker, earlier-session or example-origin mentions).
- v5's content section reworded without "lecturer/class/classroom" (suspected priming of meta-language).
Planned: 2 runs on the same slice to see variance.
v6 x2 result: results/REPORT_20261205_v6_kwnames_trait_x2.md
v6 topic4: results/REPORT_20261205_v6_kwnames_topic4.md
