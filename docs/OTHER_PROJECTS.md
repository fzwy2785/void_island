# Sibling game projects by the same maintainer

These are separate game projects designed and built by the same maintainer
(fzwy2785). They are listed here because they share one design programme:
AI-assisted, test-first indie game development in Godot. Void Island is the
flagship and the subject of the repository; the others are summarised for
context.

## JapaneseRPG — pure-2D HD-2D town builder / JRPG

- Octopath-inspired HD-2D look achieved in pure 2D: depth-of-field blur,
  lantern glow, vignette over a hand-laid town (houses, road network,
  buildable plots).
- Town scenes iterated through multiple verified screenshot rounds
  (town_v2 → town_hd2d, 1280×720 captures reviewed frame by frame).
- Status: in active polishing — map detail, asset quality, road layout and
  a real "building" feel are the current work items; a batch of source
  art (8 buildings, 3 NPC walk cycles, stall / street-lamp variants) is
  queued for integration.

## Voidbound — void-island forest prototype

- An earlier 2D exploration prototype on the void-island theme: a forest
  island scene that fed directly into Void Island's art direction and
  scatter/naturalisation rules.
- Status: prototype complete, superseded by Void Island as the main line;
  kept as a design reference.

## dragon_isekai — 3D isekai world prototype

- A 3D world prototype (castle town, villages, forest, dungeon) exploring
  the opposite end of the presentation spectrum from the 2D lines.
- Status: frozen by the maintainer to concentrate resources on the 2D
  lines; not abandoned — retained as a technology reference.

## Shared design programme

- One maintainer across all four projects: concept, specs, acceptance
  criteria, and final visual sign-off.
- A strict quality bar for all of them: squint and see no tile grid;
  scatter clustered with real clearings; nothing reads as copy-pasted.
- AI coding agents do implementation under written specs; every delivery
  is gated on programmatic tests plus screenshot verification by the
  maintainer.
