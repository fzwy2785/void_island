# Development log — Void Island

All entries were verified the same way: programmatic self-tests plus a live
in-engine run with screenshot evidence. "Written" never counts as "done".

## 2026-11-17 — P1 core loop, first release

- Single formal project established (Godot 4.7.2, pure GDScript, no exports).
- Full loop play-tested end to end in a real window:
  island gathering → walk off the edge → fall to the crystal wasteland →
  harvest 2 crystals → portal home → create 1 tile of new land.
- Logic self-tests **7/7 PASS**, zero script errors.
- Audio integrated: home BGM (looping, playback position verified advancing),
  10 SFX loaded and mapped.
- Asset pack assembled and validated file-by-file: 4,740 PNG + 17 WAV,
  0 corrupt, 0 empty.

## 2026-11-18 — P1.6 naturalisation & systems

- Ground: multi-variant noise tiles; scatter raised to ~28 props / 100 tiles
  in manifest proportions (grass, flowers, rubble, berries, mushrooms,
  twigs, stumps, bones); 5 tree species + 2 oversized landmark trees;
  sand autotile shore ring.
- Height system: raise terrain for 8 energy/level (max 2), cliff faces,
  height difference ≥2 blocks movement, heights stored in the save.
- Home-core skeleton: island core + home panel (territory / development /
  fertility / happiness / island level) + 4 placeable items.
- Growth axis: crystal cores convert to energy or are absorbed for
  permanent Might / Dexterity / Perception growth, effects verified live.
- Logic self-tests **12/12 PASS** (7 original, no regressions, + 5 new).

## 2026-11-18 — P1.65 ground texture

- Wave-pattern ground replaced with a grain texture: measured grid-period
  amplitude ratio 0.09, no sharp peaks — passes the "squint, no grid" bar.
- 82 micro-decals placed inside clusters only (soil edges / shores /
  woodland), never uniformly scattered.
- Self-tests **16/16**, no regressions to P1.6 systems or P2 hooks.

## 2026-11-18 — P1.7 texture integration, P2 farming

- P1.7 texture set integrated into the formal project and re-verified
  in-engine (home close-ups and before/after comparisons reviewed).
- P2 farming completed: fields, planting, growth, watering and harvest
  loop running on the island (farm and harvest screenshots verified).

## 2026-11-18 — P3 building & furniture

- Building phase completed on top of P1.7 + P2: placeable structures and
  furniture in the home area, day/night house screenshots verified
  (interior and exterior, lighting at night / dusk).
- Next phase queued: **P4 crafting & cooking** (recipes, facility chain,
  tool tiers, food buffs — spec in `ROADMAP.md`).

## Notes on process

- The project is maintained solo. Every phase above went through the same
  gate: spec written first → implementation → headless self-tests →
  live screenshot verification → log entry.
- The Windows workstation that held the newest (post-P1.6) working tree
  later failed; this repository preserves the P1.6 code snapshot and the
  complete design/devlog record, and is where development resumes.
