# v3 + keyword names only, Rust trait slice — result (2026-12-05)

Run: `results/20261205_210621_run_v3_kwnames_trait` — 1 call, Haiku 5.5, reasoning low, finish=stop.
Input 8,554 / output 3,283 tokens / $0.002497 / 15.1 s. 2,900 chars (v1 1,958 / v2 2,182 / v2-kw 2,572).
Experiment total: $0.009054 (4 calls).

## Root-cause check (content simplification)
- Three options (interface / subclass / implementation, s268-269) restored — absent in all 3 runs of v1-v2.
- "exposes the same interface" distinction restored (ポイント box, takeaway).
- Dog name/stomach/bark/ingest, Fido (grass, toilet water), build order all present. Citations for s248-267 verified.
Consistent with the hypothesis (n=1).

## Regressions
- All H2 headings in English (e.g. "Before We Classify: Why the Type Matters"). Cause unknown; heading examples in
  the prompt were English in every version, earlier outputs had Japanese headings.
- Fewer understanding aids than v2: no 「要件表」 comparison, no struct/impl explanation, no 「ここで初めて」;
  s278-280 again restated nearly literally (「何も知らない…書く必要すらありません」). Mini-summary has an unclear
  phrase 「ある程度の型をまとめて扱うプログラムを題材に」. Hypothesis (unverified): the new FINAL CHECK only checks
  content fidelity, so the last instruction pulls a low-reasoning pass toward transcript-like wording.
- Mild meta remains: 「前の内容の続きとして」, 「ここでは説明用に作った簡単なコードです」.
- 「Rust Is Not Classic Subclassing … ひとつの基底クラスを直接継承する形とは違う」: not stated in the lecture (mild).

## Correction to the v2 report
v2's 「子の型は親のメソッドを必ず使えるとは限りません」 is close to the lecturer's own words (s250-251 "doesn't support
necessarily any methods of the base class"). It blurs "use internally" vs "expose", but "wrong" overstated it.
