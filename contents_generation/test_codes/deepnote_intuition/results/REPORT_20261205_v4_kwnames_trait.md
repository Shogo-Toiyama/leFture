# v4 + keyword names only, Rust trait slice — result (2026-12-05)

Run: `results/20261205_211025_run_v4_kwnames_trait` — 1 call, Haiku 5.5, reasoning low, finish=stop.
Input 8,677 / output 3,486 tokens / $0.002611 / 16.1 s. Experiment total: $0.011665 (5 calls).
v4 = v3 + FINAL CHECK on both goals (content intact / followable by a first-time reader) + headings in output language.

## Better
- Headings Japanese again (except 「Key Takeaway」, same as production).
- Most understanding aids so far: subtype defined in plain words (「親が使えるところなら、どこでも子を使える関係」);
  why-it-matters reasoning spelled out (「呼ばれるはずのメソッドが無い可能性があります」); ingest =
  「体に入れる動作をまとめて」; 「後からトレイトを実装する形で、つながりを足せるのです」; 「impl Ingest for Dog で初めて犬と結びつきます」.
- Citations split by source almost everywhere; Fido, stomach, bark, prototype all present.

## Worse / not fixed
- Three options (s268) dropped again. Across runs: v0 kept, v1/v2/v2-kw dropped, v3 kept, v4 dropped.
- 「犬の代わりに『犬として』食べる・飲むの処理を書くイメージです」 — the "on behalf of" mistranslation is back
  (v0 had it; v1-v3 did not. v2-kw's 「代わりに」 is a different, correct use: "instead").
- Broken grammar: 「親が持つメソッドを必ずしもすべて対応しているとは限りません」.
- Mild meta: 「このトピックでは」「今回の例は」「（説明のために作った簡単な例です）」.

## Analysis
- Run-to-run variation is large: production code notes Haiku 5.5 ignores temperature (dropped by litellm), and
  items flip between runs (three options, 代わりに, v2's "使える" sentence). n=1 per version cannot separate small
  prompt effects from noise; only systematic effects (e.g. 「講義では」 copied from definitions) are reliable.
- Three options: s268 (CONTENT, 0.9995) states them as a question to the class; the answer is in s269-271
  (INTERACTION). Hypothesis: "No Meta-Language — never describe the classroom event" + INTERACTION being secondary
  lead the model to treat the quiz framing as classroom event and drop it, keeping only the answer. A general fix:
  content delivered as a question/quiz/exchange is still content and is taught as a statement.
