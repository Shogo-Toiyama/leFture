# v2 + keyword names only, Rust trait slice — result (2026-12-05)

Run: `results/20261205_203335_run_v2_kwnames_trait` — 1 call, Haiku 5.5, reasoning low, finish=stop.
Only difference from the v2 run: topic keywords passed as names only (no definitions). Prompt v2 unchanged.
Input 8,426 tokens / output 2,739 tokens / $0.002212 / 14.0 s.
Experiment total: v1 $0.001997 + v2 $0.002348 + v2-kwnames $0.002212 = $0.006557 (3 calls).

## Meta-language
| run | 「講義では」-type references | other meta |
|---|---|---|
| v2 (definitions in input) | 3 (「講義では…考えました」「講義では…呼んでいました」「講義の内容とは関係のない例です」) | — |
| v2 + names only | 0 | 「この話題では…理解していきます」, 「この話題では…自分で考えることから始めます」, 「（説明のための簡単な例です）」 |
The lecture-referencing phrasing disappeared, consistent with the hypothesis that it was copied from the keyword
definitions (22/23 contain 「講義では」「示された」). n=1 each, but the v2 leaks mirrored the definitions' wording.
Softer meta (「この話題では」, invented-example disclaimer) remains; production also had 「私の例です」.

Scope: definitions are only generated for plans with FEATURE_KEYWORD_EXTRACTION_SUBSCRIBER
(core_extraction_prompt IF:keyword_extraction_subscriber); other plans already send names only.

## Accuracy / removal test
- Classification reduced to two options: 「中身を持つ親から引き継ぐ場合は、実装継承」. The transcript (s268) gives three
  options; subclass inheritance also inherits bodies. Concept-level distortion (same kind as v2's 「実装継承＝実装と近い」).
- 「同じ約束を守っていれば…入れ替えて使える」 uncited and not stated in s268-288 (same as v2's extra claim).
- v2's error 「子の型は親のメソッドを必ず使えるとは限りません」 did not recur; wording now matches production
  (「基底クラスのメソッドを必ずしも持たない」). Run-to-run variation, not attributable to the keyword change.

## Readability / coverage
- Similar to v2: classification test first, Dog example in prose with name/stomach/bark/ingest, Fido (grass,
  toilet water) restored with citations, 「犬のためにトレイトの関数を実装します」 (correct "for").
- Added a diagram placeholder (Dog → Ingest via impl). Allowed by the prompt; would trigger figure generation.
- Uncited teaching sentences: 「トレイトとの結びつきは、後から impl Ingest for Dog で作ります」, the first paragraph of
  the contrast section, the 「入れ替えて使える」 paragraph.
