# Ashen March: status

Last updated 2026-11-26.

The design docs in `docs/` describe what the game is meant to become; this file says what
exists today. [docs/systems.md](docs/systems.md) explains how the code is organised.

Ashen March is a first-person medieval melee game in Godot 4.7.2: Vermintide-style combat inside
a Tarkov-style extraction loop. You are a mercenary of a broken company, keeping a cellar full of
villagers alive until there is enough to lead them south to safer lands.

## Where it stands

**A playable demo of the whole loop.** The game opens at the camp. Kit up, choose where to come
in, go up into Dunmere, search, fight, free captives, get out by an open exit (or fall and lose
your gear), and the night passes. Trade, claim quests, store food and medicine, build the cart,
and set out when the journey's four needs are met.

### The five systems (see docs/systems.md)

- **Raid:** Dunmere's layout is static (13 buildings, 51 containers, 8 exits, 8 zones); its loot
  is rolled fresh each raid. Exits open by rule: the boss road always, one rolled road, and a
  toll, a key, dusk or wearing no heavy armour for the rest. The light fails from day to dusk to
  night over the raid's 18 minutes. Hunger and thirst drain.
- **Quests and traders:** five fixed traders (Maud; Ysolde on day 3; Osric by rescue; Brother
  Anselm by ransom; Sergeant Brand by killing Black Tom), 16 story quests, two daily contracts,
  standing levels, daily stock limits, barter.
- **Director:** four factions with playbooks; every party has a strategy (objective + tactic)
  chosen by its faction and make-up. Patrols, guards, looters who strip containers before you,
  hunters answering alarms, arrivals by the roads, notables, dusk boldness. Hostile parties fight
  each other: played out in 3D near you, settled on paper far away. Between days, factions
  recover, bandits drift toward the richest map, the Order arrives.
- **Camp works:** five works to build in the cellar (food goes further, fewer night raids, more
  stash, a herb bed, a workbench) and seven things to make.
- **Party (co-op):** the session rules for drop-in co-op on the host's session and a validated
  message format. No network transport yet; the demo runs a party of one through it.
- **UI:** colour drives every interaction: green you can, amber at a cost, red you can't, gold
  the story wants it, blue locked. Faction and trader colours on sashes, cards and messages.

### Tests

225 headless tests (`sh tools/test.sh`), named `when_x_then_y`, cover every logic system; one
compiles every script in the project.

### Combat (working, tuned by feel)

- **Four weapons**, each with its own light chain and heavies. Weight affects speed, breath and
  how hard a blocked blow knocks you back. Your kit's weapon picks the rig: the arming sword and
  falchion use the sword, the hatchet and bearded axe the axe, the spears the spear, the
  longsword and greatsword the greatsword.

  | Weapon | Weight | Lights | Heavies |
  |---|---|---|---|
  | Arming sword | 1.0 | `diag_r`, `diag_l`, `right`, `thrust` | `right_heavy`, `left_heavy` |
  | Bearded axe | 1.2 | `diag_r`, `diag_l`, `over` | `over`, `right_heavy` |
  | Spear | 0.9 | `thrust`, `thrust`, `right` | lunging `thrust` |
  | Greatsword | 1.6 | `right`, `left`, `diag_r` | `right_heavy`, `over` |

- **The sword's left light swing (`diag_l`) and left heavy (`left_heavy`) are the approved
  model** for how a cut should move: the hand low and leading from the far left, the blade
  trailing at one angle and only coming round after the impact, the wrist in line with the
  forearm through the follow-through.
- **Heavies grow out of a light wind-up.** A heavy that starts on the other side crosses low in
  front of the chest.
- **Blocking, parrying a yellow heavy, the broken guard, pushes, dodges, jumping, crouching.**

### Enemies

Six types share one skeleton: levy, thrall, marauder, raider, halberdier, knight. In a raid they
belong to the director's parties and wear their faction's coloured sash; they walk their orders
until one notices you, then the whole party fights in its tactic's roles. Bodies ragdoll and can
be searched.

### Art

Blocky and moody, built in code. The raid adds ruined block walls with door gaps, dirt roads,
camps with tents and fires, the green's well and gallows, and a forest ring.

## Known issues

- **Demo:**
  - Only Dunmere is built in 3D; the Abbey and the Hold exist as data and show "Not built yet".
  - Parties clash often around the green, where looters and patrols meet: in one test five
    enemies fell to each other in the first 40 seconds. Untuned.
  - Wolves have no body, so they never appear in the 3D raid.
  - Enemies fighting you chase you in a straight line and can catch on walls inside buildings.
  - Hits to the head from behind are brutal (a Host halberdier took 94 health): the arena's
    tuning, not yet checked against raid pacing.
  - No sound for the new UI and props.
  - Co-op has no network transport yet.
- **Swings:** the sword's `diag_r`, `right` and `right_heavy`, and most other weapons' cuts,
  still use the older pattern, where the blade turns a lot through the cut. The fist turns up to
  39° a frame after the impact on the rebuilt swings. Some wind-ups put a large forearm near the
  camera.
- **Hit counts vary** in bot fights against the halberdier (6 to 12 sword hits).
- **Leftover code:** the bot's `SWING` debug line; the unused `fp_swings` and
  `tools/bake_swing_paths.gd`.

## Next up

The user's plan: flesh out each system one at a time. [docs/systems.md](docs/systems.md) lists
the next steps for each. Also waiting: rebuilding the remaining cuts like `diag_l`.

## Running and testing

**Play** (opens at the camp; the save is `user://ashen_march.json`):

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path .
```

**The combat arena** (the old test scene):

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path . res://scenes/arena.tscn -- --time=day --weapon=sword
```

**Tests:**

```powershell
& "C:\Program Files\Git\bin\sh.exe" tools/test.sh
```

**Controls:**

| Key | Action |
|---|---|
| LMB | Attack (hold for a heavy) |
| RMB | Block |
| RMB+LMB | Push |
| Space+A/D/S | Dodge |
| Space | Jump |
| Shift | Walk |
| Ctrl | Crouch |
| E | Search, cut a captive loose, close a window |
| Tab | Your kit (right-click food or medicine to use it) |
| Esc | Free the mouse, close a window |
| Q, F1–F4, F9 | Arena only: last weapon, pick a weapon, restart |

**Game options** (after `--`):

| Option | What it does |
|---|---|
| `--new-game` | Start a fresh campaign |
| `--seed=N` | Fix the campaign and raid seed |
| `--raid-minutes=N` | Shorter raids for testing |
| `--tab=kit\|traders\|quests\|journey\|raid` | Open the camp on a tab |

**Raid test options** (with `res://scenes/raid.tscn`, which rolls its own raid when run directly):

| Option | What it does |
|---|---|
| `--at=x,z`, `--face=deg` | Start somewhere else, facing a direction |
| `--still` | The player takes no input (steady captures) |
| `--trace` | Prints every party's state every five seconds |
| `--open=<container id>\|kit` | Opens a container (or your kit) at once |
| `--smite` | Every 4 s the nearest enemy falls (checks kills and bodies) |

**Arena options** (after `--`): `--time=day|dusk|night`, `--weapon=`, `--wave=N`, `--duel`,
`--bot`, `--passive`, `--turtle`, `--heavy`, `--drill=light|heavy`, `--only=<cut>`,
`--slow=<scale>`.

**Captures:** `tools/shot.gd` saves frames, for example
`--shot=a.png,b.png --wait=60 --every=30`. It prints fps, draw calls and primitives.

**Close-up review scenes:** `hand_check.tscn` (`--view=`, `--key=<cut>:<i>`),
`fp_clip_check.tscn`, `block_lineup.tscn`.

## Repository

- **Remote:** a private GitHub repo, `ashen-march-godot`, branch `main`. The commits since
  `10ebf7d` haven't been pushed yet.
- **Must stay private:** it ships baked Mixamo clips (`assets/anims/mixamo_lib.res`).
- **Assets:** the game runs on the light rig in `assets/rig/`, baked by `tools/bake_rig.gd`. The
  Quaternius and Mixamo source packs are git-ignored but kept on disk for the bake tools. See
  `assets/CREDITS.md`.
