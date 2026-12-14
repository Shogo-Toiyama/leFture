# 形にする段 v1（gpt-6-luna）まとめ — 2026-12-14

Run: `20261214_032406_shape_v1_gpt-6-luna.md/json`. Input is the find v2 result `20261213_211947_find_v2_persona_gpt-6-luna.json`.
Persona: Mio (fictional).

| Case | Used shapes | Result | Kept the proposed shape | Distance (self-reported) | Latency | in/out | Cost |
|---|---|---|---|---|---|---|---|
| K1 | — | ハンモック座 | yes | 2 | 5.82s | 1434/415 | $0.000558 |
| K2 | ハンモック | 足場座 | yes | 2 | 6.05s | 1456/554 | $0.000640 |
| K2_used | ハンモック, 足場 | チェックリスト座 | no (足場 was used) | 2 | 5.68s | 1459/541 | $0.000623 |

Total: $0.001821 (about 0.18 cent; estimated about 0.1 cent, so it went over).

## Grading
- **K1 ◎**: keeps the hammock. The story uses two scenes (the walk by the river, lying down in the park) in plain words, with no advice and no praise. motif_en is usable as is.
- **K2 ◎**: keeps the scaffold. The story tells how the shape works, then gives two scenes (the notes for the hospital phone call, the cards of likely questions). motif_en is concrete (uprights, braces, platform).
- **K2_used △**: the used-shapes rule works (it avoided 足場 and gave the reason). But **チェックリスト is almost what the student actually did** (writing down what to say, splitting questions onto cards), so its real distance is 0–1, not 2. The shapes in the ground truth (はしご, 命綱, 地図) were not chosen. The story also never says how a checklist works; it only retells the scenes, so the "same sentence explains the object" link is weak.

## Root cause (K2_used)
The distance scale is defined against the student's *topics* (instrument, app), not against the *means the student used inside the stars*. Nothing says "an object that the stars themselves already use is distance 0". So a literal tool from the stars passes as distance 2.

## Fix candidate (v2, not run)
In the distance check, add: an object that appears in the stars as the student's own tool or method (notes, lists, cards) counts as 0, not 2. One run on K2_used only (about 0.06 cent).

## v2 (2026-12-14, after the developer's feedback)
The developer said: the main check is whether the shape captures the person's essence. A literal object is fine
only when it is part of who they are, as with nature or a CPU the person loves. A tool they merely used is not.

Prompt v2 (`constellation_shape_prompt_v2.txt`):
- adds "First and most important: the object captures who this student is";
- distance 0 now also covers a tool or method that appears in the stars, allowed only when it is part of who they
  are (love_of_thing), otherwise "do not draw the tool itself";
- the story first tells how the object itself works.

Run `20261214_032922_shape_v2_gpt-6-luna.md`, K2_used only: **踏み石座** (stepping stones), distance 2, 5.31s,
in 1603 / out 637, $0.000673. It avoids 足場 and the literal checklist. The story first says how stepping stones work
(a place for each step, so you can cross), then gives the two scenes. Grade ○: it captures "small steps forward",
but carries less of "preparing in advance" than はしご, 命綱 or 地図 from the ground truth.
K1 and K2 were not rerun on v2.

## v3 (2026-12-14): the story is written for the student to read
The developer confirmed that the story is shown to the student. From it the student should learn why the shape was
chosen and what trait it shows, including the inner side. The story section was rewritten as 4–6 sentences:
how the object works, then 2–3 scenes with the feeling before and after, then the feeling or need under the move,
said as a fair description of a trait. Every claim must come from the stars.

Run `20261214_033220_shape_v3_gpt-6-luna.md`, all 3 cases, $0.001987 in total:

| Case | Result | Latency | in/out | Cost |
|---|---|---|---|---|
| K1 | ハンモック座 (kept) | 6.89s | 1735/668 | $0.000754 |
| K2 | 足場座 (kept) | 5.25s | 1757/560 | $0.000529 |
| K2_used | 橋座 (足場 avoided) | 6.81s | 1760/816 | $0.000704 |

- No regression: K1 and K2 keep their shapes.
- The stories now have 3–4 scenes and end with a trait sentence, for example "不安の中でも、見通しや準備を小さな支えに変えて、動き出せる形を作る人です".
- Issue: the speech style is mixed. K1 switches between casual and polite endings (〜んだね / 〜しています / 〜伝えているよ), and K2 mixes plain and polite endings. The prompt says nothing about speech style.
- Issue: the "need underneath" is thin. The stories name the feeling before (不安), but say little of what the move gives the student (安心, 見通し).
- K2_used gives a different shape each run (v2 踏み石, v3 橋). Both are fine; neither is a near twin of 足場.

## v4 (2026-12-14): soft polite style, and what the move gives
Changes from v3:
- Speech style: soft polite, the same in every sentence (the developer chose this).
- The trait sentence names both the feeling before the move and what the move gives the student.

Run `20261214_033402_shape_v4_gpt-6-luna.md`, all 3 cases, $0.002002 in total:

| Case | Result | Latency | in/out | Cost |
|---|---|---|---|---|
| K1 | ハンモック座 (kept) | 6.57s | 1784/630 | $0.000731 |
| K2 | 足場座 (kept) | 6.92s | 1806/703 | $0.000651 |
| K2_used | 階段座 (足場 avoided) | 6.22s | 1809/682 | $0.000620 |

- All three stories stay in the polite です/ます form; the mixing is gone.
- K2 and K2_used now name both sides of the move: "不安や緊張が先にあっても … 落ち着きや「最後までできる」という手応えへ" and "… 動ける安心へと変えていく人です".
- K1 is a little clumsy in one sentence ("気持ちが詰まりやすいとき、…"), and it ends on what the student does, not on a trait sentence.
- Shapes are stable: no regression on K1 and K2.
- Adopted: **v4**.
