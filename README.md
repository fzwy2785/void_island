# Void Island （虚空浮岛）

A creatable void-island sandbox built in **Godot 4.7.2 / GDScript**.

You wake on a small forest island — roughly 1,000 m² of floating land above an
endless void. Nothing in this world was placed by a level designer for long:
land itself is a resource. Jump off the edge, fall through the void into
other worlds, gather energy there, come back, and **spend that energy to
create new land — and eventually, anything else.**

> Design goal: first reach the sandbox depth of classic home-building
> survival games (farming, building, crafting, residents), then go past it —
> in those games the world is authored; here, the world is created by the player.

## Core loop (implemented and play-tested)

1. **Home island** — a 32×32 isometric forest island (64×48 diamond tiles,
   upright sprites with Y-sorting, cliff faces on the island rim, a
   follow camera). Chop trees, quarry stone.
2. **Fall into the void** — walk off the edge and drop into another world:
   a crystal-energy wasteland.
3. **Gather energy** — harvest crystals (+3 energy each).
4. **Return** — through the portal, back to the island.
5. **Create** — spend 5 energy per tile to create new land in the void;
   8 energy per level to raise terrain (height system with cliffs,
   height-difference movement blocking, heights persisted in the save).

Plus: HUD (energy / wood / stone), an island-core home panel
(territory, development, fertility, happiness, island level), a growth axis
(crystal cores can be converted to energy or absorbed for permanent
three-stat growth), dual-world BGM and SFX, and JSON save/load
(`user://save.json`).

## Development status

| Phase | Theme | Status |
|---|---|---|
| P1 | Core loop: island → void → other world → energy → create land | ✅ Done, self-tests 7/7 |
| P1.6 | Naturalisation: multi-variant ground, clustered scatter (~28 props/100 tiles), 5 tree species + landmark trees, sand autotile shores, height system, home-core skeleton | ✅ Done, self-tests 12/12 |
| P1.65 | Ground texture work — squint test: no visible tile grid, clustered scatter with real clearings | ✅ Done, self-tests 16/16 |
| P1.7 | Texture integration (grain / soil micro-detail) | ✅ Done |
| P2 | Farming: fields, crops, growth stages, watering, harvest | ✅ Done |
| P3 | Building & furniture: placeable fence / campfire / chest / workbench and more | ✅ Done |
| P4 | Crafting & cooking | 🔜 Next |
| P5–P8 | Residents & home management · more biomes · turn-based combat · deep creation (items → creatures → rules) | Planned — see `docs/ROADMAP.md` |

**About this repository snapshot:** the code in `src/` is the P1.6 snapshot
(2,044 lines of GDScript in a single-scene architecture, plus the logic
self-test suite). P1.7–P3 were developed afterwards on a Windows
workstation; their design and verification records are in
`docs/DEVLOG.md` and `docs/ROADMAP.md`. Development is ongoing.

## Visual quality bar

A phase does not pass because its numbers are met. It passes when:

- you squint and see **no tile grid**,
- scatter is **clustered, with real empty ground** between clusters,
- the same object never reads as copy-pasted across the screen.

Density targets alone do not count as "natural".

## Repository layout

```
project.godot        Godot 4.7 project (GL Compatibility, 1280×720)
Main.tscn            Main scene
src/main.gd          The whole game (isometric projection, world building,
                     gathering, falling/portal world-switching, creation,
                     height system, HUD & panels, audio, save/load)
src/test_logic.gd    Headless logic self-tests for the core loop
docs/ROADMAP.md      Full P1–P8 roadmap with per-phase specs & acceptance tests
docs/DEVLOG.md       Dated development log with test evidence
docs/OTHER_PROJECTS.md  Sibling game projects by the same maintainer
ASSETS.md            Why art/audio assets are not in this repo
```

## Running it

Open the project in Godot 4.7.2 and run `Main.tscn`. Note the asset note in
`ASSETS.md`: the playable build uses a locally held art/audio pack that is
not redistributed here, so this repo is published as the game's **source
code and design record**; the logic self-tests in `src/test_logic.gd`
exercise the core loop headlessly.

## Maintainer

Solo indie project by **fzwy2785 (ZHAO YANJIE)**, developed in Japan with an
AI-assisted, test-first workflow: every phase ships only after its
programmatic self-tests pass and a live in-engine run is screenshot-verified.
Issue triage, releases and roadmap decisions are all handled by the
maintainer.

## License

Code and documentation in this repository: MIT (see `LICENSE`).
Third-party art/audio assets are not included and are not covered by it.
