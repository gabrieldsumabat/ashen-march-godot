# Ashen March: status

Last updated 2026-12-02.

The design docs in `docs/` describe what the game is meant to become; this file says what
exists today. [docs/systems.md](docs/systems.md) explains how the code is organised.

Ashen March is a first-person medieval melee game in Godot 4.7.2: Vermintide-style combat inside
a Tarkov-style extraction loop. You are a mercenary of a broken company, keeping a cellar full of
villagers alive until there is enough to lead them south to safer lands.

## Where it stands

**A playable demo of the whole loop.** The game opens on a main menu (Continue, New game, Quit), then the camp. Kit up,
go up out of the alehouse cellar into Dunmere, search, fight, free Osric the smith, get back down the cellar (or fall and lose
your gear), and the night passes. Trade, claim quests, store food, build the cart,
and set out when the journey's three needs are met.

### The five systems (see docs/systems.md)

- **Raid:** one map (the world redesign, built 2026-12-07 on branch `world-redesign`, not yet played
  by the user; [docs/world-redesign.md](docs/world-redesign.md), "As built"): Dunmere and the land
  round it, 300 × 252 m, laid out off any grid (72 buildings, 265 containers, 25 zones). The
  street village of 25 buildings stands as it was; round it are Aldric's Hold (the Duke's castle:
  curtain walls, towers, two wards, ditches, a keep), St Osyth's Abbey, four bandit holds (Rock
  Woods, the Forest Camp, the Fortified Outpost, the Refugee Camp) and eleven loot places. Forged
  timber and stone buildings, whole and burnt, with true walls and doors that open; loot is rolled
  fresh each raid, better the nearer the castle gate. The alehouse cellar in the middle of the
  village is the only way in and out. The light fails from dusk to night over the raid's 30
  minutes. Hunger and thirst drain. Since the second pass (2026-12-07) the land has levels
  (`Relief`): the castle stands on a hill inside its ditch, and Rock Woods is a quarry cut into
  the ground with its leader in the cave at the bottom.
- **Quests and traders:** five fixed traders (Maud; Ysolde on day 3; Osric by rescue; Brother
  Anselm by ransom; Sergeant Brand by killing Black Tom), each a person with a voice, greetings
  and a way of passing on news, who tells their quests in conversation. The story quests are a
  guided path of nineteen steps from your first raid to the road south, each teaching one thing;
  two daily contracts and gang bounties besides. Everything for sale is in one Market.
  Everything is bartered for goods found in the ruins; a trader's level of trade is their work in
  the cellar, which you build by handing materials over as you find them. Quests pay in
  materials and goods, and some open barters. Valuables sell for silver in one go, keeping back what
  open barters take; each trader sells a few basic goods for silver; Osric mends armour for
  materials; a search finds a thing among every trader's barters.
- **Director:** four factions with playbooks; every party has a strategy (objective + tactic)
  chosen by its faction and make-up. Patrols, guards, looters who strip containers before you,
  hunters answering alarms, arrivals by the roads, dusk boldness. Hostile parties fight
  each other, always played out in 3D on the map, never on paper. Between days, factions
  recover, bandits drift toward the richest map, the Order arrives.
- **Load:** what you wear and carry slows you past 10 kg, to six tenths in full plate, and has
  momentum (longer to get going, stop and turn); running costs more breath under it.
- **Body:** seven parts with their own health, as in the browser version: bleeds, broken and
  ruined limbs, the medicines that treat them, wounds carried home and healed overnight or by
  Brother Anselm. A body diagram on the HUD.
- **Sound:** made in code as the browser version made it, baked once (`tools/bake_sounds.gd`):
  the place (wind, fire, water, birds, owl, the drone and tabor of a fight), the cellar's lute,
  stings. Recorded: men's voices (two CC0 packs: cries in each man's own voice, words from the
  actor who speaks, at each man's pitch), footfalls by ground, blows on flesh, mail and plate,
  cloth, coin and creaks (Kenney, CC0). Enemy footfalls are heard 45 m off; a sound with a wall in
  the way comes round it from the gap it would come through, duller the further behind you it
  is, and arriving parties are heard from their road.
- **Inventory:** a full-screen Tarkov-style screen: you (body and equipment), your belt, pack
  and pouch, and the chest or body you search; a fallen man keeps everything he wore. Every item
  has its picture, drawn as the browser version drew it.
- **Camp works:** five works to build in the cellar (food goes further, fewer night raids, more
  stash, a herb bed, a workbench) and seven things to make.
- **Co-op** (`docs/coop.md`): Host co-op and Join co-op on the main menu, over ENet by address and
  port (24565). Up to four go up together from the host's camp, or a guest drops in mid-raid at the
  host's way in. The host's machine runs the raid and every enemy's mind; on a guest's the enemies
  are puppets moved and posed from the host's stream. Each player is a body on the others'
  machines (a sash in their colour, their kit, their swings), and the enemy hunts whichever player is
  nearest, reading their wind-ups. A guest's blow goes to the host's man; a man's blow on a guest
  goes to that guest's own guard. Containers have one searcher at a time; captives, bodies, the
  director's news and the clock are shared, and fallen bodies lie as the host's ragdolls lie. Each
  keeps their own kit and campaign; no night passes for a guest, and a host out first waits for the
  party. The enemy grows with the party: each extra player is a full share, a solo raid's men and
  elites again, as bigger parties (`PartyScale`); a guest who drops in brings reinforcements.
- **UI:** colour drives every interaction: green you can, amber at a cost, red you can't, gold
  the story wants it, blue locked. Faction and trader colours on sashes, cards and messages. The
  camp keeps yourself and the stash always in view, with tabs named for what you do: Today (the
  road south, the next step, what is ready now, what to bring back), Market, Quests, Build (the
  cart, whose stages open the deeper maps, and the works), Chronicle (rumours, and how things
  stand), You and Go up. A serif
  face (Georgia) throughout, and the whole UI scales with the window.
- **Softcore or hardcore** (`RunMode`, chosen at New game, saved with the campaign, shown in the
  camp's top bar, on the menu and as a raid begins): softcore is the rules as they were (fall and
  lose your kit, wake whole); hardcore is one life: fall and the march ends, and the menu keeps it as
  a memorial instead of Continue. Taken by the Order you are ransomed and go on; closing the game in
  the ruins counts as falling there (the campaign is saved as in the ruins when you go up).
- **Settings** (from the main menu, and Esc in the camp and in a raid): the volume of everything,
  music and effects; mouse sensitivity and inverting it; field of view; the window (windowed,
  borderless or fullscreen), its size, the 3D resolution and vertical sync; and every key, rebound
  by pressing it. Kept in `user://settings.json`, never in the campaign's save. Esc in a raid
  played alone pauses it.

### Tests

About 1,460 headless tests (`sh tools/test.sh`), named `when_x_then_y`, cover every logic system;
one compiles every script in the project.

### The code

The rules are pure logic under `systems/`, tested headless; `game/`, `ui/` and `scenes/` show
them. [docs/systems.md](docs/systems.md) has the folder map, the rules for the code and the
reusable pieces. What each pass changed is in git's history.

### Combat (working, tuned by feel)

- **Twenty weapons on nine movesets** (`Weapons.ALL`: sword, axe, spear, greatsword, knife, mace,
  staff, polearm, estoc), each moveset with its own light chain and heavies; a weapon's numbers
  scale its moveset. Weight affects speed, breath and how hard a blocked blow knocks you back.
  The first four movesets:

  | Moveset | Weight | Lights | Heavies |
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
belong to the director's parties and wear their side's livery or its sash, a bandit his gang's
mark (a hood, headband, cap or scarf in its colour); each is the forged man in what his kit
holds, his hair one of five shades, four in ten bearded. They walk their orders
watching as the browser version's men did: they see only where they look and never through a
wall, grow sure of you over a moment, come to look at what they half see or hear, and search
where they lost you. Once sure, a bold party fights in its tactic's roles (dealt afresh each
second, two or three swinging at once); a wary one warns you off; a timid one gives ground.
Bandits back away from a raised guard. A blocked blow shoves you back and stuns you for about
half a second. A man falls by a forged move and lies as it ends; his body can be searched, and
what is taken off it (helm, coat, legs, weapon, shield) is gone from the body you see.

### Art

Everything seen is forged (2026-11-29 to 2026-12-01; [docs/graphics.md](docs/graphics.md)
is the reference): made beforehand by Blender scripts under `forge/`, never drawn in blocks.
- **People:** one realistic body (MakeHuman, on the game's skeleton) wearing forged pieces, one
  a slot, 40 in all with each side's livery; your own arms in first person are the same body in
  the sleeves of what you wear. The five traders are people of their own, with faces that
  speak, blink and take a mood, in their portraits and when held bound in a raid.
- **Motion:** every move a fighter makes is forged from keyed poses (`MoveBook`): four weapon
  sets (one-handed, two-handed sword, polearm, spear) with guards, blows, parries, gaits, falls
  and getting up; a captive's kneel; the traders' calm idles.
- **Weapons and shields:** all 18 weapon kinds and 4 shields, forged.
- **World:** forged buildings, trees, fences, props, loot containers, tents, gallows, fires and
  exit posts on photographed ground (Poly Haven, CC0); the combat arena is a clearing in the
  same wood.
- **UI:** the item pictures are drawn as the browser version drew them; the body on the HUD is a
  man's outline in seven parts.

The pieces added on 2026-12-01 still await the user's review (listed in
[docs/graphics.md](docs/graphics.md), "Not done, and not checked").

## Known issues

- **The world redesign (built 2026-12-07, branch `world-redesign`) is a first pass.** The new
  places, the holds' and the Duke's numbers, the loot rule and the bag sizes were built from
  [docs/world-redesign.md](docs/world-redesign.md) without the user at the keyboard; every choice
  made where the design was silent is listed there under "As built", marked Proposed. The final
  mission is a placeholder, and co-op was not tried on it. The user's second pass the same day
  (levels, who stands where in a hold, the Duke's ladder and numbers, 25 kg, the freezes) is
  under "The second pass" there; its hill and quarry have not been seen by the user.
- **The bands' longer forays (2026-12-07) leave two things open**
  ([docs/world-redesign.md](docs/world-redesign.md), "Bigger sacks, longer forays, each kind its
  own goods", "The Duke's men patrol or guard, and nothing else"): the band at the Fortified
  Outpost still loses three or four parties of five, its gate 25 m from a junction the Duke's patrols pass
  and 33 m from the toll house's guard; and one fight at the farm house's door stood still for
  seven and a half minutes with nobody falling, which could not be made to happen again. Nobody
  has played the bigger sacks, the new agendas or the Duke's men without their hunting.
- **A raid's frame rate is held down by the men, not the graphics card**
  ([docs/big-map-performance.md](docs/big-map-performance.md), "The wider map, 2026-12-07"):
  about 120 to 130 frames a second at the cellar with 39 men standing, 144 with few near. A
  walking man near you is still the dearest thing in the game.
- **Enemy pathing and combat AI (overhauled 2026-12-01, not yet played by the user).** Men find
  their way over a walk grid drawn from the real walls, furniture, fences and trunks (`NavGrid`,
  `Route`), notice when they are stuck and step clear (`StuckWatch`), and space themselves and
  commit by the reach their next blow really has (`Spacing`); see "Enemy pathing" in
  [docs/systems.md](docs/systems.md) and "Where he stands and when he commits" in
  [docs/combat.md](docs/combat.md). What is left:
  - Seven or more men after one player through a single door still jostle: 4 to 10 in a
    hundred of their walking stretches are spent stuck there (it was 23 to 30), mostly against
    each other and for one stretch (0.6 s) at a time.
  - A man chasing someone who backs away winds up on the run, sliding in his swing's pose:
    there is no running-attack move yet.
  - The walk grid takes about 0.8 s to draw, two frames into a raid.
  - `sh tools/check_map.sh dunmere` (the rules every map must keep, `MapRules`) finds nothing
    broken. To get there the chapel's altar step was lowered from 0.16 m to 0.08 m
    (`forge/house.py` `ALTAR_STEP`, the chapel forged again), the altar that can be searched set
    back from the step's edge, and the mill's containers moved along its free wall.
  - Cost, headless, by the clock: a quiet raid is 2.8 ms a frame all told (the men's own
    thinking and walking 0.8 ms, finding ways 0.08 ms); nine men fighting you in the hall
    6.2 ms (3.1 ms and 0.11 ms). Godot's own "physics process" monitor reads many times that in
    a headless run and is not to be trusted there.
  - A party fighting another party (`--versus`) still has a third of its blows fall short:
    their men step back from each other's blows as they should, but nobody has tuned it.
- **Demo:**
  - Only Dunmere is built in 3D; the Abbey and the Hold are still to be laid out as forged
    villages like it.
  - Locked doors are open doorways (the locks are on the containers inside).
  - Lighting is tuned by captures only: the forest floor is dim under the trees.
  - Parties clash often around the green, where looters and patrols meet: in one test five
    enemies fell to each other in the first 40 seconds. Untuned.
  - Hits to the head from behind are brutal (a Host halberdier took 94 health): the arena's
    tuning, not yet checked against raid pacing.
  - No sound for the new UI and props.
  - Co-op: a host out first watches from where they left, not from a guest's eyes; the host's own
    body falls its own way on each guest's machine (every other body lies as the host's does);
    fights between parties play in 3D only near a player; tested with two copies on one machine,
    not yet across a network.
  - The HUD's hints name the keys as they were made, not as rebound.
  - Not yet played by hand since the graphics were converted: stripping a body in a raid,
    co-op, a man knocked down getting up, walking the arena's wood.
  - Close up, hair and beards have ragged cut-out edges; the firs are flat cards.
- **Swings:** the sword's `diag_r`, `right` and `right_heavy`, and most other weapons' cuts,
  still use the older pattern, where the blade turns a lot through the cut. The fist turns up to
  39° a frame after the impact on the rebuilt swings. Some wind-ups put a large forearm near the
  camera.
- **Hit counts vary** in bot fights against the halberdier (6 to 12 sword hits).
- **The fighters have no headless tests.** Player and Raider are checked by the arena (`--bot`,
  `--duel`, `--versus`) and by raids with `--trace --smite`; their rules that are pure logic live
  in `systems/` and are tested there.

## Next up

[docs/browser-parity.md](docs/browser-parity.md) lists, system by system, what the browser version
has that this one doesn't yet, and the order proposed: sound first.

The user's plan: flesh out each system one at a time. [docs/systems.md](docs/systems.md) lists
the next steps for each. Also waiting: rebuilding the remaining cuts like `diag_l`.

## Running and testing

**Play** (opens on the main menu; the save is `user://ashen_march.json`):

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path .
```

**Co-op on one machine** (two copies; the second keeps its own save, `user://ashen_march_guest.json`):

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path . -- --host --name=Hal
```

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path . -- --save=guest --join=127.0.0.1 --name=Wat
```

Or Host co-op and Join co-op on the main menu. A guest needs a campaign of their own (New game
first, with `--save=guest`); `--go-up` makes the host go up as soon as someone joins.

**The combat arena** (the test scene):

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path . res://scenes/arena.tscn -- --time=day --weapon=sword
```

**The tutorial** (New game offers it, ticked; here on its own, nothing saved). `--lesson=<id>`
begins the ring at a lesson, `--stage=fight` at the scouts; headless with `--trace --bot` it goes
through every lesson by itself and prints each one (TUTORIAL lines):

```powershell
& "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path . res://scenes/tutorial.tscn -- --no-save
```

**Tests:**

```powershell
& "C:\Program Files\Git\bin\sh.exe" tools/test.sh
```

**Controls:**

The browser version's keys (decided 2026-11-26), except that a dodge is a direction held with Space.

| Key | Action |
|---|---|
| WASD, Shift, C or Ctrl | Move, sprint, crouch |
| LMB | Strike (hold for a heavy) |
| RMB | Guard; RMB+LMB push |
| T or middle button | Thrust (weapons that have one) |
| Space+direction | Dodge; Space alone jumps |
| E or F | Search, cut a captive loose, close a window |
| Tab | Your kit (right-click food or medicine to use it) |
| R | In a search: take everything; while dragging: turn the thing |
| H | Treat your worst hurt with whatever you carry |
| 1–9 | 1 bandage, 2 ligature, 3 salve or poultice, 4 splint, 5 surgeon's roll, 6 willow or poppy, 7 drink, 8 eat, 9 whetstone |
| M, O | Map; show or hide the ways out |
| Esc | Close a window or the map; otherwise the Esc menu (carry on, settings; in the camp the main menu and quitting) |
| Q, F1–F4, F9 | Arena only: last weapon, pick a weapon, restart |

**Game options** (after `--`):

| Option | What it does |
|---|---|
| `--new-game` | Start a fresh campaign |
| `--seed=N` | Fix the campaign and raid seed |
| `--raid-minutes=N` | Shorter raids for testing |
| `--tab=kit\|traders\|quests\|journey\|works\|you\|raid` | Open the camp on a tab |
| `--trader=<id>` | The traders tab shows that trader (maud, ysolde, osric, anselm, brand) |
| `--search=<text>` | The traders tab opens searching every trader for that |
| `--no-save` | Never write the save (captures and checks) |
| `--settings=<page>`, `--show=new\|end` | The main menu opens the settings on a page, the new game's choice, or a hardcore run just fallen (made up, with `--no-save`) |

**Raid test options** (with `res://scenes/raid.tscn`, which rolls its own raid when run directly,
as the camp would: RaidLaunch, on your save's campaign):

| Option | What it does |
|---|---|
| `--map=<id>`, `--start=<id>` | The map and the way in (the first built map and its first way in otherwise) |
| `--seed=N` | The raid's seed (7 otherwise) |
| `--at=x,z`, `--face=deg` | Start somewhere else, facing a direction |
| `--still` | The player takes no input (steady captures) |
| `--trace` | Prints every party's state every five seconds |
| `--open=<container id>\|kit\|body` | Opens a container, your kit, or a knight's body dropped beside you |
| `--hurt` | Start with a bleed, a heavy bleed and a broken leg |
| `--map` | Open the map at once |
| `--smite` | Every 4 s the nearest enemy falls (checks kills and bodies) |
| `--war=open\|order:3\|mamluks:5\|over` | The holy war's two sides are on the map, and you are that far into that side's quests, the next in your hand (`order:3:offered`, `order:6:assault`, `order:6:owed`, `order:6:castle`); `over`: both gone |
| `--speak=order\|mamluks`, `--press=take,hand,...`, `--carry=bread:6` | That side's man speaks to you at once; his buttons pressed in turn; things put in your pack as found this raid |
| `--free` | Cut the nearest captive loose at once |
| `--notice=N`, `--breaks=N` | How well the Host knows you (0 to 100), and how often you have broken through |
| `--pause` | Open the Esc menu at once (the raid stops) |

**Arena options** (after `--`): `--time=day|dusk|night`, `--weapon=`, `--wave=N`, `--duel`,
`--bot`, `--passive`, `--turtle`, `--heavy`, `--drill=light|heavy`, `--only=<cut>`,
`--slow=<scale>`. `--faction=<side>` with `--versus=<side>` and `--rounds=N`: two sides' parties fight
each other, printing who won each round (VERSUS lines). `--shield=`, `--foe-shield=`, `--item=`.

**Balance checks run faster than real time:** fighters keep game time (`GameClock`), so a headless
arena with Godot's `--fixed-fps 60` (before `--path`) plays the same fights about twelve times
faster, and several can run at once without tilting each other. Give it a few hundred rounds:
sixteen is too few to tell 6 to 4 from 7 to 3.


**Captures:** `tools/shot.gd` saves frames, for example
`--shot=a.png,b.png --wait=60 --every=30`. It prints fps, draw calls and primitives.

**Close-up review scenes:** `body_check.tscn`, `face_check.tscn`, `gear_check.tscn`,
`view_check.tscn`, `world_check.tscn`, `village_check.tscn` (see
[docs/graphics.md](docs/graphics.md), "Looking at things").

## Repository

- **Remote:** a private GitHub repo, `ashen-march-godot`, branch `main`. The commits since
  `10ebf7d` haven't been pushed yet.
- **Assets:** the game runs on the skeleton in `assets/rig/rig.tscn` and the forged files. The
  MakeHuman and voice source packs are git-ignored but kept on disk for the forge and the bake
  tools. See `assets/CREDITS.md`.
