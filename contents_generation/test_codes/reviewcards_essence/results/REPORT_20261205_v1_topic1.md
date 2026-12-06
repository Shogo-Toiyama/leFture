# v1, lecture 2026-12-01 topic 1 (generators / iterators / higher-order functions) — result

Run: `results/20261205_223342_run_v1_topic1` — 1 call, Haiku 5.5, reasoning low, finish=stop, valid JSON, 4 cards.
Input 17,211 / output 2,084 tokens / $0.002981 / 11.6 s. (Input estimate was ~10k tokens; actual 17k because
system+user are 42.7k chars. Total still inside the 0.25-0.35 cent estimate because the output was short.)
Reference: production cards (Hydrogen, v0).

## Pass criteria
| # | criterion | result |
|---|---|---|
| 1 | one job per card | core_why: PASS (generator only; production crammed ~10 concepts). gotcha: FAIL — two unrelated points (one-way iteration + mutation during iteration) |
| 2 | no unseen example | PHP left out (PASS). Partial: JS snippet is a fragment (`g = gen(10)` without `gen`; "星印" without showing `function*`) |
| 3 | no emotion aimed at the reader | PASS (「ここが面白いところです！」「さらに不思議なのは」) |
| 4 | last card = map + next + notes pointer, no list of left-out items | PASS in form; pointer 「詳細ノート（Deep Notes）」 good. But map item 2 (forEach vs external iterator, nested loops) is never explained on any card |
| 5 | nothing wrong | no contradiction found; 「閉包（closure）」 is an odd translation (usual: クロージャ); tease calls the next topic 「次回」 though it is in the same lecture |
| 6 | Japanese, valid JSON, 4 cards | PASS |

## Plan vs execution mismatch (main new issue)
Strategy: key point 2 = forEach / nested loops; gotcha = mutation + nested loops. Cards: forEach never explained,
nested loops absent, gotcha = one-way + mutation, and the map lists key point 2 anyway. The model plans, then does
not check the cards against the plan (no final check, reasoning low). Same pattern as Deep Notes before FINAL CHECK.

## Other observations
- The overview "three ways to iterate (generator, class iterator, higher-order function)" is gone; whether the
  map should show that landscape is a goal question for the developer.
- Pre-existing production issue: `${PREVIOUS_LECTURE_CONTEXT}` / `${NEXT_TOPIC_CONTEXT}` inside the instruction
  text are replaced with the full content, duplicating ~1.5k chars in the user message.
