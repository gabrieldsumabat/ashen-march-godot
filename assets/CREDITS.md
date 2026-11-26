# Third-party assets

## What the game ships with

| File | Made from | Licence |
|---|---|---|
| `rig/rig.tscn` | The skeleton of Quaternius, *Modular Character Outfits - Fantasy* (bones only, no meshes or textures) | CC0 1.0 |
| `rig/ual2_lib.res` | The clips of Quaternius, *Universal Animation Library 2* | CC0 1.0 |
| `anims/mixamo_lib.res` | Adobe Mixamo clips (*Sword And Shield Pack*, *Pro Melee Axe Pack*), retargeted onto the skeleton above | Mixamo terms: usable in games; keep this repository private, or remove this file before publishing |
| `anims/authored_lib.res`, `anims/fp_swings.json`, `anims/grip_spin.json` | Our own (hand-authored moves, baked swing paths) | ours |

Everything you see (block bodies, armour, weapons, terrain, trees, fire) is built in code.

CC0 1.0 is a public domain dedication (https://creativecommons.org/publicdomain/zero/1.0/): credit is
not required, but given here anyway.

## Source packs (on disk, not in git)

The bake tools read these. They are git-ignored, and the game never loads them.

| Folder | Source | Version | Downloaded |
|---|---|---|---|
| `quaternius/outfits_fantasy/` | Quaternius, *Modular Character Outfits - Fantasy* [Standard, free], https://quaternius.itch.io/modular-character-outfits-fantasy | v2.1 | 2026-11-25 |
| `quaternius/base_characters/` | Quaternius, *Universal Base Characters* [Standard, free], https://quaternius.itch.io/universal-base-characters | - | 2026-11-25 |
| `quaternius/animation_library_2/` | Quaternius, *Universal Animation Library 2* [Standard, free], https://quaternius.itch.io/universal-animation-library-2 | Jun 2026 | 2026-11-25 |
| `mixamo/` | Adobe Mixamo, *Sword And Shield Pack* and *Pro Melee Axe Pack* (free with an Adobe account; usable in games, but the raw files must not be redistributed) | 30 fps FBX | 2026-11-25 |

To rebuild from them: `tools/bake_rig.gd` (the skeleton and library), `tools/bake_mixamo.gd` (the Mixamo
clips), `tools/author_anims.gd` (our own moves).
