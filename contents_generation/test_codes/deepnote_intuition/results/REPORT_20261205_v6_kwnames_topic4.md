# v6 + keyword names only, L17 topic 4 (full topic) — generality check (2026-12-05)

Run: `results/20261205_213405_run_v6_kwnames_topic4` — 1 call, Haiku 5.5, reasoning low, finish=stop.
Topic 4 「基底メソッドの呼び出しと多重継承」 s000831-s001049 (+±20 context; 251 lines, 14,867 chars).
Input 14,406 / output 5,825 tokens / $0.004353 / 26.7 s. Experiment total: $0.026584 (10 calls).
Baseline: production note (Haiku 5.5, v0 prompt, keywords with definitions).

## Problems seen on the trait slice — do they recur here?
| problem | trait slice (v6) | topic 4 |
|---|---|---|
| model-made rule/category replacing the lecture's | fixed in v6 | none |
| context lines re-explained with distortion | 2/2 | none (s811-830 override context not used) → likely specific to the trait slice |
| mistranslated idiom (「代わりに」) | 1/2 | none |
| lecture/class mentions | 1 each | 2: 「授業で挙げられた可能性は次の三つです」, 「授業では、このやり方を『正しい方法』と呼んでいます」 |
| unsupported claim | 2/2 | mild: diamond name origin 「ひし形になることに由来します」 (true, not said; production says it too) |

## Accuracy (checked against transcript)
No meaning distortion found. super/::/Python, C++ two levels vs Java one level, Nerd→Person→Mammal reason, code
smell, Ruby implicit argument passing and output, Phone/Camera/Smartphone, diamond with Amy $1,000/$8,000,
language-dependent outcomes (compiler error / earliest / latest), Robot/Human/Cyborg — all correct.

## Readability vs production
- v6: less code, plainer; terms glossed (「コードのにおい（問題のサインになりやすい書き方）」, 「同じ関数の形（シグネチャ）」,
  interface = 「中身のない設計図のようなもの」); a text diagram of TA containing two CollegePerson parts with
  1,000 / 8,000 — a form the developer allowed; clear.
- Production: more code (C++/Java/Python/Ruby/diamond C++), virtual/override/protected appear without explanation;
  adds 「曖昧さ(ambiguity)」 (not said). Accurate, heavier for a first-time reader.
- v6 weaknesses: Ruby placed under 「何段上の親まで呼べるか」 (unrelated to levels); Python sentence
  「どちらを使っても、self を渡して Person 版の poop を呼べることが大切です」 is muddled (super() needs no explicit self);
  one duplicated sentence about when the diamond problem occurs; "anti-pattern" (s1016-1017) not mentioned
  (production neither).

## Pattern behind remaining meta-language (hypothesis)
Remaining mentions attribute the lecturer's own terms or judgments: 「授業では…『正しい方法』と呼んでいます」,
「講義では "subclassic inheritance" と呼ばれていました」, 「授業で挙げられた可能性」. The model reports judgments/terms
as "what was said" instead of stating them directly.
