# v2, lecture 2026-12-01 topic 1 — reasoning low vs medium (2026-12-05)

| run | input | output (incl. thinking) | cost | time |
|---|---|---|---|---|
| v2 low | 16,808 | 2,125 | $0.002974 | 11.8 s |
| v2 medium | 16,808 | 2,441 | $0.002072 | 12.7 s |
The medium run was cheaper only because it reused the 5-minute prompt cache written by the low run (the system
prompt is sent with cache_control). Medium added ~300 output tokens here (≈ $0.00015 per call at $0.50/M).
Experiment total (review cards): v1 $0.002981 + v2 low $0.002974 + v2 medium $0.002072 = $0.008027.

## What v2 fixed (both runs)
- 「閉包」 gone; 「次回」 gone (next topic described as next); Deep Notes pointer present; no reader-state emotion.
- Medium explained iterable/iterator in plain words (「反復できる入れ物」「次を出す係」).
- Low explained the nested-loop problem correctly (a container that is its own iterator has one position).

## Still failing in BOTH runs (so not a reasoning-depth problem, n=1 each)
1. Key point 2 (forEach / higher-order function) is in the plan and in the Map, but no card explains it.
2. The gotcha holds two unrelated points (low: nested loop + mutation; medium: one-way + nested loop), and the
   executed gotcha differs from the planned one.
3. The JS snippet uses `gen` without showing it (explained in words next to it).
Medium also introduced a wrong picture: 「イテレーターは位置を一つしか持ちません…二重のforループで…i と j を同時に
扱うことはできない」 — the problem is only when the container is its own iterator (s218-237).

## Root cause (from the prompt)
v1/v2 contradict themselves: WHAT THE CARDS ARE FOR says parallel key ideas each get an explanation, but the only
card meant for explaining is core_why, and core_why says "Do not squeeze other sub-topics in" while the card-types
intro says "one job per card". With hook = analogy, gotcha = one pitfall, next_action = map, a second key point
has no card. The model resolves it by explaining key point 1 only and still listing key point 2 in the Map.
