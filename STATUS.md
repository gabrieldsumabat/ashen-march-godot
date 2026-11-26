# Ashen March: status

Last updated 2026-11-26.

The design docs in `docs/` describe what the game is meant to become; this file says what
exists today.

Ashen March is a first-person medieval melee game in Godot 4.7.2. The plan is Vermintide-style
combat inside a Tarkov-style extraction loop, with survival needs and many factions. Each weapon
has its own set of attacks.

## Where it stands

There's one playable arena: the combat test. You fight waves of enemies in a foggy forest
clearing. There's no raid loop, loot or inventory yet.

### Combat (working, tuned by feel)

- **Four weapons**, each with its own light chain and heavies. Weight affects speed, breath and
  how hard a blocked blow knocks you back.

  | Weapon | Weight | Lights | Heavies |
  |---|---|---|---|
  | Arming sword | 1.0 | `diag_r`, `diag_l`, `right`, `thrust` | `right_heavy`, `left_heavy` |
  | Bearded axe | 1.2 | `diag_r`, `diag_l`, `over` | `over`, `right_heavy` |
  | Spear | 0.9 | `thrust`, `thrust`, `right` | lunging `thrust` |
  | Greatsword | 1.6 | `right`, `left`, `diag_r` | `right_heavy`, `over` |

- **Swings** are hand-built arcs: three key poses per cut. They carry secondary motion: the
  blade lags behind the wrist, the wind-up pulls back before the cut, momentum carries the
  follow-through, and the torso coils on the camera.
- **The sword's left light swing (`diag_l`) and left heavy (`left_heavy`) are the approved
  model** for how a cut should move.
  The hand stays low and leads from the far left. The blade trails behind it at one angle and
  only comes round after the impact. The fist holds one grip, with the wrist in line with the
  forearm, through the follow-through as well.
- **Heavies grow out of a light wind-up:** you press and hold, the light swing starts winding up,
  and at its top it turns into the heavy. A heavy that starts on the other side crosses low in
  front of the chest.
- **Blocking:** the weapon jolts, sparks fly, there's a clang, and you're pushed back according
  to the attacker's weight. A parry beats a yellow (glinting) heavy.
- **Broken guard:** blocking a yellow heavy, or taking any heavy hit, leaves you with no breath,
  a 1.5 s stagger, and a 2.5 s wait before breath comes back.
- **Pushes, dodges** (each chained dodge is shorter), **jumping, crouching and walking.**

### Enemies

Six types share one skeleton and differ in look, weight, weapons and behaviour: levy,
marauder, halberdier, knight, raider and thrall. They work in squads, where one presses, one
flanks and the rest hold back. Fodder may flee when an elite falls. Bodies ragdoll, and
there are hit zones.

### Art

The style is blocky and moody: chunky boxes in foggy, low-key light. Bodies are one box per
bone on a shared 65-bone skeleton, so animation, ragdoll, hit zones and the arm rig all still
work. Armour is built from blocks. In first person you see only a block forearm and a mitten
fist. The world is built in code: stepped terrain, block pines, swaying block grass, boulders,
and a campfire. There's day, dusk and night lighting.

## Known issues

- **Other swings:** the sword's `diag_r`, `right` and `right_heavy`, and most other weapons'
  cuts, still use the older pattern, where the blade turns a lot through the cut. They should be
  rebuilt like `diag_l`.
- **Fist turn after the impact:** on the rebuilt swings the fist turns up to 39° a frame as the
  blade comes round.
- **Arm in view:** some wind-ups put a large forearm block near the camera, and `diag_r` starts
  close beside the head.
- **Wind-up fist:** the `diag_l` wind-up shows the fist large at the far left.
- **Hit counts vary:** in bot fights against the halberdier, the sword's hits ranged from 6 to 12
  across runs today. Check this before trusting any single number.
- **Leftover code:** the bot prints a `SWING` debug line on every hit. The unused motion-capture
  swing path code (`fp_swings`, `tools/bake_swing_paths.gd`) is still in.

## Next up

1. Rebuild the remaining cuts the way `diag_l` is built.
2. The first full raid loop: loot containers, a grid inventory, extraction, and losing your gear
   on death.
3. Open design questions:
   - single player, co-op or PvP;
   - grounded or supernatural;
   - how long a raid lasts;
   - whether there are ranged weapons.

## Running and testing

**Play:**

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path . -- --time=day --weapon=sword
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
| Q | Last weapon |
| F1–F4 | Sword, axe, spear, greatsword |
| F9 | Restart |

**Arena options** (after `--`):

| Option | What it does |
|---|---|
| `--time=day\|dusk\|night` | Lighting |
| `--weapon=` | Starting weapon |
| `--wave=N` | Starting wave |
| `--duel` | One raider at a time |
| `--bot` | A bot fights for you |
| `--passive` | The bot stands and watches |
| `--turtle` | The bot keeps its guard up |
| `--heavy` | Every enemy attack is a heavy |
| `--drill=light\|heavy` | No enemies; the bot swings the chain in place |
| `--only=<cut>` | The drill swings just this cut (light or heavy, matching `--drill`) |
| `--slow=<scale>` | Slows the whole game; the drill's timing slows with it |

**Captures:** `tools/shot.gd` saves frames, for example
`--scene=res://scenes/arena.tscn --shot=a.png,b.png --wait=60 --every=2`. It prints fps, draw
calls and primitives.

**Close-up review scenes:**

- `hand_check.tscn` (`--view=`, `--key=<cut>:<i>`)
- `fp_clip_check.tscn`
- `block_lineup.tscn` (the whole cast)

## Repository

- **Remote:** a private GitHub repo, `ashen-march-godot`, branch `main`. The commits since
  `10ebf7d` haven't been pushed yet.
- **Must stay private:** it ships baked Mixamo clips (`assets/anims/mixamo_lib.res`).
- **Assets:** the game runs on the light rig in `assets/rig/`, baked by `tools/bake_rig.gd`. The
  Quaternius and Mixamo source packs are git-ignored but kept on disk for the bake tools. See
  `assets/CREDITS.md`.
