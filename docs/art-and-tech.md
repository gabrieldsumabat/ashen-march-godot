# Art and tech

## Art style (decided)

- **Realistic and forged (decided 2026-11-29, done 2026-12-01).** One realistic body wearing
  forged pieces as Mount & Blade: Warband does it, with forged moves, weapons, buildings, trees
  and props, all made beforehand by Blender scripts under `forge/`.
  Block people, a faceted low-poly look and the browser version's tile world were each tried
  first and dropped; they are in git's history.
- **Iteration over realism.** "The iteration is the main problem, I'd like to have automated
  iterations at the cost of more cartoonish graphics as long as the art style is consistent."
  Consistency of style matters more than fidelity.
- **Readability over gloom (decided, from the browser version).** The player must be able to
  see. Don't trade readability for mood.
- **Historic designs:** armour and weapons follow historic themes and are added gradually.
- **Lighting:** dynamic, by environment and time of day.
- **The ground and the small things on it** are photographed (Poly Haven, CC0): the ground's
  layers, rocks, ferns and grass.

## Engine and platform (decided)

- **Godot 4.7.2:** PC native. It was chosen because its scenes and scripts are plain text,
  because it runs headless, and because it can capture frames. Together these let changes be
  tested without the user at the keyboard.
- **Earlier attempts:** the browser game and an Unreal prototype both made iteration too slow,
  and both have been dropped.

## Assets (decided)

- **Free** (decided 2026-11-28): the game is for the user and their friends and will not be sold,
  so an asset only has to cost nothing and allow being shared for free in a game (CC0, CC BY,
  non-commercial licences, free-to-use terms). Keep `assets/CREDITS.md` current,
  with each asset's licence and any credit it asks for.
- **Nothing executable:** "Just dont download anything executable. Assets only."
- **Ask first:** every download needs the user's approval, stating the file, the source and the
  size.
- **What the game loads:** the skeleton in `assets/rig/rig.tscn` (Quaternius, CC0) and forged files. The packs they are made from (MakeHuman, the
  recorded voices) stay on disk, git-ignored, for the forge and the bake tools.

## Testing

Changes are verified by running the game, not by asking the user to look.

- **Logic tests (decided 2026-11-26):** every backend rule is a headless test named
  `when_x_then_y`, written before the game logic uses it. Run `sh tools/test.sh`.

- **Bot fights:** `--bot` fights test waves on its own.
- **Drills:**
  - `--drill=light|heavy` swings a weapon's chain in place.
  - `--only=<cut>` narrows it to one swing.
  - `--slow=<scale>` slows the game down.
- **Captures:** `tools/shot.gd` saves frames from the eye.
- **Close-up scenes:** for the hand, the arm and the cast.
- **Probes:** temporary debug prints that measure a swing, such as the fist's turn per frame and
  the wrist's alignment. Add them in a copy and remove them afterwards.

[running.md](running.md) lists the options.

## Working with the user (decided)

- **Creative freedom:** the user gives broad creative freedom and likes large, coherent passes.
  When they say "flesh out", choose and build systems rather than proposing a list.
- **Feel is tuned with the user:** swings especially. Change one thing at a time, show it, and let
  them judge.
- **Ask before outward actions:** pushing, publishing, or creating anything remote.

## How everything seen is made (decided)

- **One realistic body wearing equipment as Mount & Blade: Warband does**, looted as Tarkov does:
  what a man wears is a list of items, every item is drawn on him, and taking an item off his
  corpse takes it off the model. Men only: no wolves or beasts.
- **One piece a slot** (head, body, legs). A layered look (mail under a tabard) is one forged
  piece. Gloves belong to the body piece, boots to the legs piece.
- **Made beforehand.** Blender scripts under `forge/` write the assets; the game only hangs them
  on the skeleton.
- **Moves are made from scratch**, not from motion capture.
- **Vermintide 2 is the reference for first person.**
- **The world keeps no tile grid:** a period village laid out freely, forged buildings whole and
  burnt, real collision. The feel of a looted village, and no moss on roofs.
- Figures are slim and belted, not barrel-shaped. Looks are of the middle ages.
