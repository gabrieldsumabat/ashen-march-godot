# Art and tech

## Art style (decided)

- **Iteration over realism.** "The iteration is the main problem, I'd like to have automated
  iterations at the cost of more cartoonish graphics as long as the art style is consistent."
  Consistency of style matters more than fidelity.
- **The browser version's world, block people (decided 2026-11-26).** After playing the demo
  the user found everything worse than the browser version it was meant to improve on, and chose
  "Browser world, block people": the raid world uses the browser version's layout, its Poly Haven
  photographed textures and models and its own drawn textures (fir boughs, leaf clumps,
  timber-framed daub); enemies and your first-person arms stay blocky for now.
- **Blocky and moody (people).** The user chose "a more artsy blocky style" after the realistic
  first-person hand kept looking wrong.
  - **Look:** chunky blocks in foggy, low-key light. It must not look like a bright toy.
  - **Reference:** Valheim-like lighting (fog, shadows, bloom, wind) was the earlier target.
- **Readability over gloom (decided, from the browser version).** The player must be able to
  see. Don't trade readability for mood.
- **Built (blocks):**
  - **Bodies:** one box per bone on a shared skeleton, coloured per enemy type.
  - **Armour:** made of blocks.
  - **First person:** you see only a block forearm and a mitten fist.
- **Built (the raid world, from the browser version):** the tile map, ground blended from eight
  photographed layers, rubble and daub walls, thatched roofs, windows and doors, fir, oak and dead
  trees with leaf crowns, ferns and grass clumps (Poly Haven), grass tufts, the mill pond, props
  (barrels, crates and tables are Poly Haven models), fires, far hills. Light from the south-west;
  under cloud the light comes from the whole sky. The arena keeps the older block terrain.

## Engine and platform (decided)

- **Godot 4.7.2:** PC native. It was chosen because its scenes and scripts are plain text,
  because it runs headless, and because it can capture frames. Together these let changes be
  tested without the user at the keyboard.
- **Earlier attempts:** the browser game and an Unreal prototype both made iteration too slow,
  and both have been dropped.

## Assets (decided)

- **Free** (decided 2026-11-28): the game is for the user and their friends and will not be sold,
  so an asset only has to cost nothing and allow being shared for free in a game (CC0, CC BY,
  non-commercial licences, free-to-use terms such as Mixamo's). Keep `assets/CREDITS.md` current,
  with each asset's licence and any credit it asks for.
- **Nothing executable:** "Just dont download anything executable. Assets only."
- **Ask first:** every download needs the user's approval, stating the file, the source and the
  size.
- **Mixamo clips:** usable in the game, but the raw files must never be redistributed. The repo
  ships baked clips, so it must stay private.
- **What the game loads:** it runs on a light rig (`assets/rig/`) baked from the Quaternius
  packs. The source packs stay on disk, git-ignored, for the bake tools.

## Testing

Changes are verified by running the game, not by asking the user to look.

- **Logic tests (decided 2026-11-26):** every backend rule is a headless test named
  `when_x_then_y`, written before the game logic uses it. Run `sh tools/test.sh`. See
  [systems.md](systems.md).

- **Bot fights:** `--bot` fights test waves on its own.
- **Drills:**
  - `--drill=light|heavy` swings a weapon's chain in place.
  - `--only=<cut>` narrows it to one swing.
  - `--slow=<scale>` slows the game down.
- **Captures:** `tools/shot.gd` saves frames from the eye.
- **Close-up scenes:** for the hand, the arm and the cast.
- **Probes:** temporary debug prints that measure a swing, such as the fist's turn per frame and
  the wrist's alignment. Add them in a copy and remove them afterwards.

`STATUS.md` lists every option.

## Working with the user (decided)

- **Creative freedom:** the user gives broad creative freedom and likes large, coherent passes.
  When they say "flesh out", choose and build systems rather than proposing a list.
- **Feel is tuned with the user:** swings especially. Change one thing at a time, show it, and let
  them judge.
- **Ask before outward actions:** pushing, publishing, or creating anything remote.
