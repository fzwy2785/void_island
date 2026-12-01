# Assets

The playable build of Void Island uses a locally held art/audio asset pack
(~100 MB, thousands of sprites and sound files) that was licensed for the
maintainer's own development use and **may not be redistributed**.

For that reason this repository intentionally contains:

- ✅ all original game code (`src/`)
- ✅ the Godot project configuration
- ✅ all original design documents, roadmap and devlog (`docs/`)

… and does **not** contain the art/audio pack itself. The code loads the
pack from a local `asset_pack/` directory (see `_load_assets()` in
`src/main.gd`); without it, the project still parses and the headless logic
tests describe the core loop, but the full visual build requires the
maintainer's local pack.

No third-party assets are covered by this repository's MIT license.
