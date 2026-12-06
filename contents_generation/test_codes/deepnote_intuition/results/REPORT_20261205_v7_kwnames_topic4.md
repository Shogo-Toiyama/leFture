# v7 + keyword names only, L17 topic 4 (2026-12-05)

Run: `results/*_run_v7_kwnames_topic4` — 1 call, Haiku 5.5, reasoning low, finish=stop.
Input 14,458 / output 6,619 tokens / $0.004755 / 30.2 s. Experiment total: $0.031339 (11 calls).
v7 = v6 + FINAL CHECK item 4 also requires every example/code/output referred to be shown in the notes
(the "Self-contained" name had been used only for meta-language in v6).

## Target (Ruby super described without code in v6)
Fixed: own section, Animal/Bird code shown, value flow explained (「Animal の move が distance（5）付きで実行」).

## Also better
- Lecture/class mentions 2 → 0. "anti-pattern" now included (missing in v6 and production).
- Language comparison table (C++/Java/Python), Java Cyborg code.

## Worse (decision: not adopted, production v6 note kept, per developer's rule)
- Distortion from a student Q&A (s860-872): 「Pythonでは self を渡さずに親のメソッドを呼ぶことも、理屈の上では可能です」 —
  the answer was the opposite ("as long as I passed in a self-parameter").
- Python code calls both `super().poop()` and `Person.poop(self)` in one method (looks like both are needed).
- No text diagram and no figure placeholder: the existing figure (topic 4, index 0) would no longer be shown.
n=1: these may be run-to-run variation rather than effects of the v7 change.
