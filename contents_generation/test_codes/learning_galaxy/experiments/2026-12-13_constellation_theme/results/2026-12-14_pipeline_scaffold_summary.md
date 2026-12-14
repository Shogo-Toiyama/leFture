# 星座を最初から最後まで通す（足場座）— 2026-12-14

Persona: Mio (fictional). One constellation goes through all four stages.

| Stage | Model | Input → output | Latency | in/out | Cost |
|---|---|---|---|---|---|
| Find | gpt-6-luna | `20261213_211947_find_v2_persona_gpt-6-luna.json`, constellation 2: 7 stars (S10, S25, S43, S50, S62, S31, S69), main star S62 | — | — | (already run) |
| Shape (v4) | gpt-6-luna | `20261214_033402_shape_v4_gpt-6-luna.json`, case K2 → 足場座, story, motif_en | 6.92s | 1806/703 | $0.000651 (already run) |
| Draw | gpt-6.1-terra | motif_en as MOTIF, 7 stars → `../2026-12-12_constellation_draw/results/20261214_034306_live_scaffold_gpt-6.1-terra.{json,png}` | 23.68s | 1581/1698 | $0.010071 |
| Place (v3) | gpt-6-luna | the drawing, motif "a construction scaffold", 7 stars → `../2026-12-12_constellation_draw/results/20261214_034336_place_v3_scaffold_gpt-6-luna{,_stars_only}.png` | 8.26s | 2082/1141 | $0.000779 |

Cost of this test (draw + place): $0.010850. Whole constellation including shape: about $0.0115. Find is shared across one week of stars.

Scripts: `run.py` (drawing) already took `--motif/--count/--name`. `place.py` gained `--art/--motif/--count/--name` for one custom case. Both run in `../2026-12-12_constellation_draw/`.

## What came out
- Art: a clean scaffold in three-quarter view: three uprights, a top and a platform level, X braces and base plates. Plain and technical; it reads as a scaffold at once.
- Placement: luna put the 7 stars on the joints (top corners, platform corners, one foot). The lines trace the uprights and the ledgers. It left the braces out on purpose ("kept the main frame simple"). All machine checks pass.
- Stars only: a box with a side face and one long leg. **It reads as "a frame or box on a pole", not clearly as a scaffold.** With 7 stars, the two features that say "scaffold" (X braces, several legs standing on the ground) are lost.
- The main star is the topmost point. Code picks it for now (provisional, 7-4), not by meaning.

## Notes for next
- The art and the story fit each other. The weak point is the star pattern alone at 7 stars.
- An idea, not yet tried: tell the placer to keep the one feature that names the object (for a scaffold, a brace or standing legs) before rectangle corners.

## Developer's verdict (2026-12-14)
OK as it is. Real constellations are like this: nobody can tell the object from the stars and lines alone. The
star-only shape does not need to name the object. No change to the place prompt.

## Growth: 7 → 9 stars (plan 7-6), 2026-12-14
The art stays the same; luna places the stars again with the previous stars and lines given (PREVIOUS).
- Prompt: place v3 + `constellation_place_grow_addon_v1.txt` (keep previous stars and names, add only the new ones, keep the lines, split a line only when a new star sits on it). `place.py --prev <place json>` adds it.
- Run `../2026-12-12_constellation_draw/results/20261214_035021_place_v3_grow_scaffold_gpt-6-luna{,_stars_only}.png`: 8.07s, in 2426 / out 950, $0.000718. All machine checks pass.
- **All 7 previous stars stayed exactly in place (moved 0.0), and all 8 previous lines were kept.** The 2 new stars became the front-right foot and the rear foot, joined by the two lower uprights and the bottom ledgers. The figure is now a two-level frame standing on the ground, which reads more like a scaffold than the 7-star version.
- Note: the picture labels (1*, 2, …) come from the renderer's own order, not from n. The main star is still the topmost point.

## Place prompt v4: "the whole before the detail" (2026-12-14)
v4 = v3 + one paragraph in guideline 2: the stars together span the whole subject (top to what it stands on, out
to its far parts). A star may sit anywhere inside the subject near the place it names, not exactly on a stroke. Never
spend several stars on one part while a main part of the frame has none.
- Run `../2026-12-12_constellation_draw/results/20261214_035136_place_v4_scaffold_gpt-6-luna{,_stars_only}.png`, 7 stars: 9.37s, in 2193 / out 1094, $0.000766. All machine checks pass.
- **Almost the same as v3**: the same 6 joints (tops and platform corners). Only the foot moved from the front-left post to the central post. The check says "I kept the points on the main post and rail junctions so the frame reads clearly".
- Reading: with 7 stars, this scaffold has 6 obvious joints and one foot. v3 already spanned top to bottom, so the case does not separate v3 and v4. One case is not enough to judge the new paragraph.

### v4 on the three earlier drawings (compared with v3 run `20261213_092116_place_v3_*`)
Sheet: `../2026-12-12_constellation_draw/results/2026-12-14_place_v3_vs_v4_sheet.png` (columns: v3, v3 stars, v4, v4 stars).
Runs `20261214_035313_place_v4_{bicycle,fox,reader}_gpt-6-luna`: in total $0.002669; 10.27s / 8.61s / 12.85s.

| Drawing | v3 | v4 | Verdict |
|---|---|---|---|
| Bicycle (9) | hubs, wheel tops, frame, saddle, handlebar | almost the same; the rear frame triangle is now closed | same, slightly better |
| Fox (7) | tail, body, shoulder, one hind leg, one foreleg, ear, muzzle: a standing animal | tail, haunch, torso, shoulder, ear, head, muzzle: **no legs**, one chain along the back | **worse**: three stars on the head, the frame lost what it stands on; v4's own rule is broken |
| Reader (10) | head, book, elbows, knees, two chair points: reads as a "W" | a clear stick person (head, book, hands, lap, two feet) plus chair back and arms; one chair line crosses the body | person better; machine check fails on a crossing |

Machine-check fails in v4 (bicycle: narrow angle, cover; fox: cover, on art; reader: crossing, narrow angle, on art) include the checks that the plan says not to use in production ("on art", "cover").

Conclusion: mixed (1 better, 1 same, 1 worse). The new paragraph does not reliably make the stars cover the whole; on the fox it did the opposite. **Keep v3.** Not adopted.

### Developer's view of v4, and place v5: lines never cross (2026-12-14)
The developer said the v4 fox is fine ("real constellations are like this"). The v4 reader is not: one line, from the chair back to the far chair arm, crosses the body.
Root cause: the rule "No two lines cross" was there, but guideline 5 said a line "may cross the inside of the figure", which can be read as permission. And step 6 had no crossing check.
v5 = v4 plus three changes:
- guideline 5: a line may pass over strokes of the drawing, but never crosses another line;
- step 6: first check every pair of lines; a long line that jumps across the figure is the usual cause, so join that star to a nearer star on its own side;
- rules: "two lines meet only at a star they share".

Runs `../2026-12-12_constellation_draw/results/20261214_035707_place_v5_*`, $0.002846 in total (9.92s / 7.43s / 9.62s). Sheet: `../2026-12-12_constellation_draw/results/2026-12-14_place_v4_vs_v5_sheet.png`.

| Drawing | Line crossings | What changed |
|---|---|---|
| Bicycle (9) | 0 | frame triangle, fork, stays, saddle, handlebar; no wheel-top stars, so the wheels show only as hubs |
| Fox (7) | 0 | tail, rump, body, shoulder, head, plus one foreleg and one hind leg again |
| Reader (10) | 0 | a clean stick person (head, book, two hands, lap, two lower legs); the chair is a side chain (back, right arm, seat) joined to the lap; no line crosses the body |

Remaining machine-check fails are only "cover", "on art" (not used in production) and one narrow angle on the reader.
