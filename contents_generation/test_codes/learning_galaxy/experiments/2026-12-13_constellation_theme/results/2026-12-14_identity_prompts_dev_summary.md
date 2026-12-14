# Nebulae and constellations on the developer's own stars; "a thing that is part of who they are" (2026-12-14)

Data: the developer's stars (allowlisted), re-fetched read-only on 2026-12-14: 29 chat stars, 2026-11-29 .. 2026-12-10
(12 days), plus 51 lecture stars. All calls gpt-6-luna unless noted.

## 1. Old rules: nothing is born
- Nebula step v7 (8 stars, 3 weeks), 3 calls, $0.001920: no birth ("not enough repetition yet").
- Constellation find v2: span rule (21 days) cannot be met by 12 days of stars, so it was not run.
- Previews with gates relaxed (nebula 1 week; 5 stars + 1 week; one call with all stars and a "do not wait" addon;
  find with span 0, one-shot, with and without nebulae): one nebula only in the one-shot preview; no constellation.
  Cost of all previews: about $0.0074. Scripts gained `--min-weeks/--min-stars/--preview` (step.py) and
  `--min-span-days/--preview` (find.py) for this; production defaults unchanged.

## 2. Looser gates (developer agreed): nebula v8 (5 stars on 3+ days), find v3 (span 7 days, softer "wait")
- `20261214_045619_step_v8_dev`: 1 nebula 「使う人を思うものづくり」 (6). $0.002292.
- `20261214_045635_find_v3_dev`: no constellation ("the moves are in separate scenes"). $0.001996.

## 3. Root cause found with the developer: one scene was treated as weak evidence
The prompts asked for recurrence "across different topics and scenes" (nebula), "at least 3 different scenes, not one
scene told many times" and "no words of any topic" (find), and code checked 3 scenes. The developer's rule: when a thing
is part of the student's identity, its recurrence in one scene is a strong signal, not a reason to wait.
- Nebula v9 / find v4 / shape v5: a shared section "A thing that is part of who they are" (chosen and kept choosing,
  care, history, seeing other things through it) versus a topic they only have to deal with (class, exam, chore).
  Find v4 drops the scene count (code MIN_SCENES 1 for v4); stars cut from one event count as one.
- `20261214_050056_step_v9_dev`: 1 nebula 「ものを作る喜び」 (8), named through the thing itself. $0.002924.
- `20261214_050117_find_v4_dev`: still no constellation; now the reason is the 7-day span: the making stars sit on
  11-29, 11-30 (one conversation) and 12-02. $0.002139.
- Developer's decision: keep the span rule ("talking a lot at one time does not show the move holds in other scenes").
  Mio (persona) has not been re-run with v8/v9 and v3/v4 yet (about $0.018).

## 4. Exception for the developer's account: a hand-made constellation
`20261214_051000_find_byhand_dev.json` (written by Claude at the developer's request; K1: 5 action stars S04 S05 S06 S08
S09, main star S05), then the production stages:
- Shape v5: 橋座 (bridge, distance 2), story in soft polite Japanese. 8.91s, 1786/725, $0.000849.
- Draw (gpt-6.1-terra): `../../2026-12-12_constellation_draw/results/20261214_050455_live_dev_bridge_gpt-6.1-terra.*`,
  a stone arch bridge. 20.59s, $0.009219.
- Place v5: `../../2026-12-12_constellation_draw/results/20261214_050523_place_v5_dev_bridge_gpt-6-luna*`, deck + arch,
  no crossings; fails only "cover" and "on art" (not used in production). 6.32s, 2350/724, $0.000597.

Total cost of this session's runs on the developer's data: about $0.027.

## 5. Check on Mio (persona, 3 months, 74 chat stars) with nebula v9 and find v4
- Nebula v9 (`../../2026-12-13_nebula_cluster/results/20261214_050855_step_v9_persona_gpt-6-luna.md`), 8 calls, $0.007980:
  5 nebulae, every one pure (all members from one true theme): 自然の中でほどける時間 (T3, 13), 準備がくれる安心 (T1, 11,
  turn), 自分を大切にする安心 (T2, 6, turn), 比べずに自分を見る時間 (T4, 10, turn), 人の成長を喜ぶ気持ち (T2, 6).
  First birth 2026-10-08 (v7: 2-3 nebulae, first in early-mid November).
- Find v4 (`20261214_051021_find_v4_persona_gpt-6-luna.md`), 14 calls, $0.012069: 3 constellations, all pure:
  当て布座 (T2, 9, born 10-04), ベンチ座 (T3, 7, 10-25), はしご座 (T1, 7, 11-15). Action stars precision 0.96 / recall 0.96.
  v2 gave 2 (足場座, ハンモック座); T2 ("support") waited then because its moves were mixed.
- Reading: looser gates and the identity section did not make mixed or topic-only groups on Mio. More and earlier
  groups (5 + 3 in 3 months). Each constellation sits on the same theme as one nebula (feeling vs move), which the
  plan allows (7-6).
