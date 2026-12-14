# v2 on the Rust trait slice — result (2026-12-05)

Run: `results/20261205_191918_run_v2_trait` — 1 call, Haiku 5.5, reasoning low, finish=stop.
Input 8,737 tokens / output 2,948 tokens (incl. thinking) / $0.002348 / 15.4 s.
Experiment total so far: v1 $0.001997 + v2 $0.002348 = $0.004345 (2 calls).

## Pass criteria
| # | criterion | v1 | v2 |
|---|---|---|---|
| 1 | meaning, not sentence-by-sentence; no 「代わりに」 | partial | PASS — follows the arc (classify → Dog → trait → impl later → contrast); 「ここで初めて、犬が食べる・飲む操作を提供する形になります」 |
| 2 | a first-time learner can follow each sentence | fail | MOSTLY — classification rule given as a simple two-bullet test before the example; Rust syntax (`struct`, `impl`) explained; trait = 「要件表のようなもの」; heading 「後から実装を与える」. Still unexplained: インスタンス; some dry spots. |
| 3 | no new claim (removal test) | pass | FAIL — 「Dog型は…Ingestトレイトを必要とする場所で扱えます」 is not in s268-288 (cited s271, s273, which do not say it). |
| 4 | concepts present, examples kept by default | fail | PASS — stomach, bark, Fido (grass, drinking) restored. |
| 5 | brackets | partial | PARTIAL — classification bullets, `struct` explanation, Fido sentence uncovered. |

## Accuracy error introduced
「実装継承では、子の型は親のメソッドを必ず使えるとは限りません」 — wrong. In implementation inheritance the child CAN use
the parent's methods internally; what is not guaranteed is that it EXPOSES the same interface (s262-263, s266-267).
Simplification changed the meaning. Production said 「基底クラスのメソッドをすべて持っているとは限りません」 (closer).
Code comment 「（講義の内容とは関係のない例です）」 on `stomach` is also false: stomach is in s268/s276.

## Meta-language: likely input contamination (verified in data, effect not yet tested)
v2 still has 「講義では…考えました」「講義では…『ingest』と呼んでいました」 and the code comment above.
The topic JSON passed to Deep Notes includes core_extraction keyword definitions; 22 of 23 definitions in this
lecture contain 「講義では」「授業の例では」「示された」. The same input reaches production, so this also explains
production's leaks. The prompt wording alone cannot fully stop the model copying framing from its input.
(Not checked: whether current core_extraction still writes definitions for new lectures — its prompt has a
branch that skips definitions.)
