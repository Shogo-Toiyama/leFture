# v5 + keyword names only, Rust trait slice, 2 runs — variance check (2026-12-05)

Runs: A `20261205_211935_run_v5_kwnames_trait` ($0.002527, 15.4 s, out 3,279 tok),
      B `20261205_211957_run_v5_kwnames_trait` ($0.002684, 17.7 s, out 3,593 tok). Both finish=stop, input 8,873 tok.
Experiment total: $0.016876 (7 calls).

## Stable in both runs
- All headings in Japanese (「まとめ」) — heading-placeholder fix works 2/2 (production: 47/96 notes had English 「Key Takeaway」).
- Dog name/stomach/bark/ingest and Fido (grass, toilet water) present; build order present; 「後から実装」 point present.
- No 「犬の代わりに」 mistranslation (A: 「犬のために実装する」).

## Varies between runs
| item | A | B |
|---|---|---|
| three options (s268) | dropped; worse: states 「継承には…2種類があり」 (a new, wrong claim) | kept: 「3つの候補が挙がりました」 |
| meta-language | 「授業で扱ったプログラム」「(授業の例をもとに、ここで作ったものです)」「前のセクションで見たように」 | 「講義の例を…書き直すと」「講義では、Fidoという犬を例にしていました」「前の部分では…説明されていました」 |
| uncited teaching paragraphs | 2 + takeaways | 5 + takeaways |
| unstated claim | — | 「トレイトを期待する場所で…使える場所を保証するための仕組み」 |

## Analysis
- Three options: in every run that dropped them (v1, v2, v2-kw, v4, v5-A) the note builds its own two-way rule
  (has bodies → implementation inheritance / declarations only → interface inheritance) to explain the classification
  (the lecturer's reasoning in s271-273 only checks "does Ingest have bodies?"). The invented rule then replaces the
  lecture's three categories. So the drop is an explanation device turning into a claim — a removal-test failure
  the model does not catch. v5's "questions are content" rule did not prevent it (1/2).
- Unstated claims (「使える場所を保証」 etc.) recur across v2, v2-kw, v5-B: same mechanism.
- Meta-language is heavier in both v5 runs than in v2-kw/v3/v4. Hypothesis (unverified): the new content section
  talks about "the lecturer", "the class", "questions put to the class" several times and primes classroom framing.
- FINAL CHECK currently checks "everything present" and "followable" but not "nothing added (incl. my own rules or
  categories)" nor "no mention of the lecture".
