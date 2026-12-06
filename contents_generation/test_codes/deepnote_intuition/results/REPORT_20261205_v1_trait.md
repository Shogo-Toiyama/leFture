# v1 on the Rust trait slice — result (2026-12-05)

Run: `results/20261205_190302_run_v1_trait` — 1 call, Haiku 5.5, reasoning low, finish=stop.
Input 8,335 tokens / output 2,326 tokens (incl. thinking) / $0.001997 / 11.6 s.
(Estimate was ~4.8k input tokens; actual 8.3k — the topic JSON keyword definitions in Japanese and the
tokenizer were underestimated. Total cost stayed inside the $0.0015-0.0025 estimate because output was short.)
Baseline: production note, L17 topic 2, trait section (Supabase, Haiku 5.5, v0 prompt, full topic).
Slice: s000268-s000288 + production ±20 context; topic keywords limited to interface inheritance / trait.

## Pass criteria (PLAN.md)
| # | criterion | result |
|---|---|---|
| 1 | explained by meaning, no 「代わりに」 | PARTIAL — 「代わりに」 gone; step 3 now 「犬に対して eat と drink の中身を書きます」. Step 1 still restates s278-280 as 「何も知らなくてかまいません」. Key line 「型の定義とトレイトの関係を後から結びつけられる点が特徴です」 exists but plain. |
| 2 | core idea easy to picture | FAIL — no image, analogy or "who does what when" for the core idea; the 3-step list was already in production. |
| 3 | no new claim (removal test) | PASS — no unstated benefit or comparison with other languages. |
| 4 | all points of s268-282 | FAIL (regression) — Dog's stomach and bark, and the Fido usage (barks, eats grass, drinks toilet water, s268) dropped; production had them. |
| 5 | brackets | PARTIAL — no merged-source brackets, but two teaching sentences are uncovered (the key 「後から結びつけられる」 line; the implementation-inheritance contrast paragraph). |

## New problem: meta-language increased
「講義では…と呼んでいました」, 「（講義で示されたコードそのものではありません）」, 「講義で扱ったこの例は…問題として出されました」,
「前の部分では…説明されていました」 — 4 in a short note. Production topic 2 had one similar leak (「私の例です」).
Hypothesis (unverified): the new WHAT/HOW section mentions "the lecture/lecturer" many times and the invented-code
bullet mentions slides, which primes the model to talk about the lecture and to disclaim invented code.

## Hypotheses for criterion 2 (unverified)
- The self-check gives an easy exit ("If yes ... add nothing"); with reasoning low the model judges everything clear.
- The devices are described abstractly; nothing shows what "click" looks like in a note.

## Hypothesis for criterion 4 (unverified)
- "Coverage does not mean equal length ... state minor points briefly" was read as permission to drop the concrete example.
