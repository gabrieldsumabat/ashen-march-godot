# Forged graphics: how everything seen is made

The reference for working on the graphics. Everything a player sees was forged between
2026-11-29 and 2026-12-01; how each part was reached, and what was tried before, is in git's
history (`git log --follow -- docs/graphics.md`).

## What was decided

- **One realistic body wearing equipment as Mount & Blade: Warband does**, looted as Tarkov does:
  what a man wears is a list of items, every item is drawn on him, and taking an item off his
  corpse takes it off the model. Men only: no wolves or beasts.
- **One piece a slot** (head, body, legs). No layering in the game: a layered look (mail under a
  tabard) is one forged piece. Gloves belong to the body piece, boots to the legs piece.
- **Made beforehand.** Blender scripts under `forge/` write the assets; the game only hangs them
  on the skeleton. Warband's own files are reference only and never ship.
- **Moves are made from scratch**, not from the old motion capture.
- **Vermintide 2 is the reference for first person**; see "First person" below.
- **The world keeps no tile grid**: a period village laid out freely, forged buildings whole and
  burnt, real collision. The user wants the feel of a looted village, and no moss on roofs.
- Figures are slim and belted, not barrel-shaped.

## The forge

Blender 5.3 with the MPFB add-on, run headless. MakeHuman's asset pack is in
`assets/makehuman_src/` (not in git; `assets/CREDITS.md`). Stop the game before re-forging a
file that already exists: it holds `assets/people/*.glb` open.

| Script | Makes | Run |
|---|---|---|
| `forge/body.py` | the fighting man: `body.glb` with his ten faces as shapes (`FACES`), and his other skins and eyes (`skins/`, `eyes/`) | `blender --background --python forge/body.py -- assets/people` |
| `forge/people.py` | the traders' own bodies, hair and beards; with `man` the fighting men's haircuts and beards (`MAN_HAIR`, `MAN_BEARDS`) | `... forge/people.py -- assets/people [who,...]` |
| `forge/wardrobe.py` | every worn piece (56) | `... forge/wardrobe.py -- assets/people [piece,...]` |
| `forge/arms.py` | 18 weapons, 4 shields into `assets/gear` | `... forge/arms.py -- assets/gear [name,...]` |
| `forge/house.py` | 33 buildings (15 kinds, each also burnt; the keep, the abbey church and the cave whole only) | `... forge/house.py -- assets/world [name,...]` |
| `forge/works.py` | the works round a village (2026-12-07): curtain wall, wall towers, palisade, yard and precinct walls, quarry face and spoil (each wall in whole, half and quarter lengths), drawbridge, kiln, clamp, windmill, lean-to, cellar hatch | `... forge/works.py -- assets/world [name,...]` |
| `forge/tree.py`, `props.py`, `goods.py` | trees (and lighter far ones), fences and carts, containers and camp props | `... forge/goods.py -- assets/world [name,...]` |
| `tools/forge_moves.gd` | every move, into `assets/anims/forged_lib.res` | `godot --headless --script res://tools/forge_moves.gd` |

After forging a new world piece set `meshes/generate_lods=false` in its `.gltf.import`, then
`godot --headless --path . --import`.

**How a garment is made** (`forge/lib/cloth.py`):
- A *shell* is a copy of the skin pushed outward (it keeps the skin's weights): use it where a
  garment crosses a joint that opens (shoulder, armpit, knee) and for what fits like a skin.
- A *loft* is a surface through rings drawn round the body with the garment's own ease, weighted
  from the nearest skin: skirts, hoods, belts, trouser legs.
- A *lathe* or *block* is rigid on one bone: helms, buckles, rivets.
- A garment is one surface with openings cut in it (`cloth.cut`), never parts laid side by side.
- Coats, skirts and belts hang in one outline of the trunk (`cloth.Outline`, `cloth.hang`) so
  they meet; layers are ordered by ease at every height or one pokes through another.
- Pieces are forged arms-out. Always look at one with the arms down and bent before showing it;
  shells lie thin in the armpit for that reason.
- A head piece ends in a mantle of its own stuff over the shoulders; body pieces end level at
  the root of the neck with no collar.
- Shadow, grime and mud are baked as vertex colour (`cloth.shade`). Materials are Poly Haven and
  ambientCG photographs toned to our colours; steel, quilting and hair are made in code.
- A material's name says how the game draws it: `skin` takes the skin shader, `*_cut` is
  alpha-cut and two-sided, `*_open` two-sided.

**Forge traps met:**
- A new Blender shape key starts as a copy of the key before it, not of the mesh at rest: write
  every point of it.
- `cloth.thicken` (solidify) throws points far off on a shell standing well off the skin; it now
  falls back to moving the inner face straight in.
- MPFB must be enabled with `addon_utils.enable(..., default_set=True)` in a background run.
- An imported material ignores vertex colour: world pieces go through `ForgedPiece.make`.

## In the game

- **`WornDb`** (`systems/items/`): each piece's slot, the body regions it hides, whether it
  covers hair or beard, whether it is livery, whether the game dyes it; which item shows as which
  piece on which side's men; each side's clothes for an empty slot; a gang's mark.
- **`WornLook.of(worn, side, mark, sashed)`**: the pieces, hidden skin, hair and beard for what
  is worn. `WornLook.seen_in(pieces)` for someone in fixed clothes.
- **`Dresser`** (`game/people/`): the forged body on a skeleton and a look on it. Asked again it
  takes off what is gone and puts on what is new, and dyes the pale pieces. Raiders, co-op
  avatars, captives and portraits all use it. `WornMesh` loads and hangs the meshes.
- **Raiders**: `Raider.redress()`, `dress_as(mark, colour, with_sash)`, `strip_to(gear)` (a
  searched corpse is seen in what was left on it; `RaidScene._strip_corpse`).
- **Every man his own man** (`ManLook`, `systems/people/`): from his own number comes his age,
  face (one of ten shapes, with a little of a second mixed in), skin, eyes, skin tone, haircut,
  beard and hair colour; `Dresser.be(look)` makes the body him. A face is two shapes on the
  body, `face_<name>` (what a hood's opening shows) and `jaw_<name>` (cheeks and jaw round it,
  left at rest under anything that closes round the jaw); the skull never changes, so every
  haircut and helm fits every face. Hair, beards and brows (pieces of their own, not part of
  the body, worn under any helm) are forged pale and tinted in the game, and
  carry the face shapes that move them. To add a face: a row in `body.FACES` and its name in
  `ManLook.FACES`; a haircut: a row in `people.MAN_HAIR` (MakeHuman's own) or `MAN_HAIR_MORE` (a community pack's)
  and its name in `ManLook.CUTS`.
  Review pictures: `sh tools/faces_sheet.sh` into `shots/faces/`.
- Blender numbers a material name used twice in one forging (`hair_cut.003`); `WornMesh` reads
  the name up to the dot, or such hair is drawn solid, in blots.
- **Traders** (`systems/people/`): `Faces` says whose body, hair, beard, clothes, idle and
  resting mood; a mood is a set of face shapes. `FaceLife` is a face's life as numbers (mood,
  speech, blinks, nods); `Portrait` draws it. `CaptiveProp` shows the same trader bound.
- **Marks of a side**: `sash`, `mark_hood`, `mark_band`, `mark_cap`, `mark_scarf`, `turban` are
  forged pieces; the Order's surcoat is forged over each of its coats.
- **First-person arms** are the same body and sleeves, cut by bone (`MeshCut`, `ViewModel`).
- **The body on the HUD** is `BodyFigure.OUTLINES`.

## Moves

`MoveKeys` (`game/people/moves/`) holds the keyed poses and `MoveBook` reads them; `PoseRig` solves them weapon first: a pose
says where the grip is and where the blade points, the hand goes on it the one way a fist holds
it, the arm is solved back to the shoulder, and the wrist is held to what a wrist does.

- Sets: `sword_` (one hand, with or without shield), `long_` (a sword in both hands), `pole_`,
  `spear_`, and `ease_` (unarmed: stand, run, kneel, rise, and the traders' `ease_fold`,
  `ease_belt`, `ease_show`). Each fighting set has guard, advance, blows, parry, hits, falls and
  `rise`; gaits (`walk`, `run`, `back`, `strafe_l`, `strafe_r`) are made from its stance.
- `RaiderRoster.FORGED`, `FORGED_SET` and `forged_set(weapon, shielded)` choose the set. No fighter
  plays an old clip. A dead man falls by a move and lies as it ends (no physics ragdoll).
- Rules the tests hold: every frame within the wrist's limits; a cut lands edge first (within
  30 degrees) with the elbow trailing and the blade lagging the hand; no blade rolls more than
  45 degrees in a frame; two-handed cuts swing through at least 90 degrees.
- Authoring: the bake prints, per key, the wrist's bend and how far the blade ended from what
  was asked. A large "off" means the pose fights the arm: move the grip or re-aim, and keep the
  elbow before the hand when a weapon points behind.
- Do not rework a move the user has not faulted.
- A swing waits on its move's "strike": anything that puts another move on a man in the "attack"
  state must take him out of it (`Raider.disengage` drops the blow; `RaiderBlows.step` ends the swing
  if no blow is playing). A man called off mid-swing once stood stuck with his flare lit and an
  error every frame, which showed as heavy lag. `tools/check_forged_moves.gd` lists any move a
  set names that the baked library lacks.

## First person

Rebuilt against Vermintide 2 (`game/view/`, `systems/view/`). The rules, all held by
`tests/view/`:

- Four fixed holds (`ViewHold`): `one_hand`, `two_hand`, `pole`, `shield`. A new weapon names a
  hold and nothing else. Fingers close by shape on the measured handle (`FingerWrap`).
- Arms, weapon and shield are drawn through their own 62 degree lens whatever the game's field
  of view, and are never cut off by a wall (`ViewHold.VIEW_FOV`, `DEPTH_KEPT`).
- The arms are fixed in the view: turning moves nothing of them.
- No elbow in view at any stance, blow, wind-up or return; only the forearm shows.
- Swords swing edge first; no weapon rolls about its blade on the way back; a held attack is
  drawn straight for the heavy blow (`WindUp`); a thrust is drawn back and driven forward along
  its own line, the eye leaning in with it (`Stroke`).
- Judge a key in the 62 degree lens and in whole chains, not single frames:
  `tools/view_report.gd`, `tools/view_watch.gd`, `scenes/view_check.tscn`.

## The world

- `data/villages/dunmere.json` is the plan: roads as lines of points, each building a piece, a
  place and a facing, in metres. `VillagePlan` (`systems/world/`) reads it with the footprints in
  `assets/world/pieces.json`; tests hold that nothing crowds, every building is near a road and
  between a third and two thirds are burnt.
- `VillagePlaces` gives the rest of the game the map it expects (buildings, zones, containers
  with stable ids, exits, captives, anchors). `VillageGrid` draws a half-metre grid from the plan
  for paths, sight and sound only; `VillageDress.correct` marks what forged furniture fills.
- **Collision must be cheap.** A forged piece stops a walker as its own mesh (shared, one shape a
  mesh); a photographed model (rock, barrel, stump) as a plain hull (`ForgedPiece.make_solid`):
  its tens of thousands of faces cost 18 ms a frame for one man pressed against a rock. Scene
  files are read once (`ForgedPiece.scene`). Scattered stones and shrubs keep clear of the ways
  in and out and of roads (`VillagePlan.WAY_CLEAR`, `STONES_REACH`); an exit's post stands on its
  ring, not in the middle where people come in.
- **What lies loose stops no one.** A burnt roof's fallen timbers are a part of their own named
  `loose` (`forge/house.py` `_wreck`), which `ForgedPiece.make` gives no collision: a shin-high
  bar a man cannot step over held raiders fast. Anything else too low to step over belongs there.
- **Containers settle off what really stands there.** Furniture is forged into each building and
  the plan does not know it, so once the world has stood a physics frame each container moves to
  the nearest clear place in its own building (`TileWorld.settle_containers`, `ContainerSpots`).
- `TileWorld` lays the ground, water, stream channels and hills and stands the village up with
  `VillageDress`; `ForgedPiece.make(piece, solid)` gives a piece its own collision. Doors are
  hung parts that swing (`DoorSwing`, `Door`); E opens one, a raider throws one open.
- Containers and props are forged pieces chosen by `PropPieces`; the exit marker is the forged
  lantern post with its state's colour; the forest beyond the edge is the lighter far trees in
  MultiMeshes (`EdgeForest`, `ForgedPiece.scatter`).
- The combat arena (`scenes/lookdev.gd`, which `arena.gd` extends) is a clearing in the same
  wood, laid out by `ClearingGrid` and built by `TileWorld`.

## Looking at things

```
godot res://scenes/body_check.tscn -- --no-save --strip=fm/sword_cut_high --weapon=sword --turn=70
godot res://scenes/body_check.tscn -- --no-save --clips=fm/sword_guard --outfits=kettle_coif+mail_tabard_duke+hose_boots --turn=25
godot res://scenes/body_check.tscn -- --no-save --body=body_osric --hair=hair_osric --show=smith_apron,trousers_shoes --shapes=mouth_open:1
godot res://scenes/body_check.tscn -- --no-save --captive=osric --turn=160
godot res://scenes/body_check.tscn -- --no-save --busts --gap=0.3 --zoom=8.5 --height=1.6 --clips=rest,rest --men=7,21 --labels=7,21
godot res://scenes/body_check.tscn -- --no-save --busts --gap=0.3 --zoom=8.5 --height=1.6 --looks=face=hawk+cut=hair_bowl+beard=beard_full+skin=old+hair=grey
godot res://scenes/face_check.tscn -- --only=maud --mood=glad
godot res://scenes/world_check.tscn -- --piece=barn --turns=35,215     (or --row=chest,sack,rack)
godot res://scenes/gear_check.tscn                                     (--shields)
godot res://scenes/village_check.tscn -- --walk
godot res://scenes/arena.tscn -- --no-save --time=day --duel --faction=host --wear=kettle_helm,mail_hauberk
godot res://scenes/arena.tscn -- --no-save --time=day --style=knifemen --muster=6      (or --faction=host: a party stood in a row)
godot res://scenes/raid.tscn -- --no-save --still --at=x,z --face=deg
sh tools/wardrobe_sheet.sh [piece]
```

Add `--shot=out.png --wait=40` to any of them for a capture (`tools/shot.gd`).

## Not done, and not checked

- **Not played by hand since the conversion:** stripping a body in a real raid; co-op (doors are
  not shared between players); a raider knocked down getting up; walking the arena's wood.
- **Not yet reviewed by the user (built 2026-12-07 and 08):** ten more things to wear (the last two a
  `barbute` among the closed helms of captains, knights and gang bosses, and the Sultan's men's
  saffron `kaftan`), each an item of
  its own in the kits of the kinds it suits (UnitKits): `straw_hat`, `wool_hood`, `padded_jack` and
  `leg_wraps` for the poor end; `skull_cap`, `mail_coif` and `leather_greaves` for the middle;
  `breastplate` for captains, knights and a halberdier now and then. Each was looked at alone
  (`shots/wardrobe/<piece>.png`) and together walking, on guard and in a high cut from four sides
  (`shots/wardrobe/_new_*.png`): nothing shows through. And the bosses' six pieces, below.
- **The dead (built 2026-12-08, not yet reviewed by the user):** old remains are a skeleton made
  bone by bone (`forge/goods.py` `remains`: skull with its sockets and teeth, the jaw fallen from
  it, ribs standing on one side and lying on the other, spine, hips, the long bones, hands and
  feet) in a bone texture of its own, on dark earth, under rotted rags with holes; a material
  named `*_cut` is cut out along its holes on world pieces too (`ForgedPiece`). Blood pools under
  a man where he falls and under the dead courier, who has a dead man's colour (`Fx.pool`, the
  forged `bloodstain`).
- **Things searched (2026-12-08, not yet reviewed by the user):** every prop's iron is wrought iron
  with the hammer's marks and rust in it (`goods._wrought_iron`), where it was a black shape; straps
  are nailed on; the courier's satchel is a buckled bag with bound seams and a trailing strap.
- **Put right 2026-12-08:** `lamellar_coat` and `plate_harness` had not been forged again since mail
  skirts were slit for the legs (a leg came through the skirt in any wide stance): when a shared
  part of the forge changes (`mail_shirt`, `tabard`, `fauld`, `hood`), forge every piece that uses
  it again. A harness's and a breastplate's waist hoops hang from the hips as three hard rings;
  skinned point by point they cut through each other as he moved.
- **Reviewed by the user:** most of the wardrobe and the beards (said 2026-12-07; which pieces
  are left was not said). `sh tools/wardrobe_sheet.sh <piece>` makes a piece's pictures in
  `shots/wardrobe/`.
- **Weak:** hair and beards are cut-out cards (edges softened by alpha-to-coverage, beards thinned
  toward their edge); the firs are flat cards; the
  wrecked cart reads as a box on end; nothing sways; no stitching on hems; `beard_goatee` (ours) lies
  flat as felt beside the community's beards and `hair_balding` ends in a blunt edge; brows are
  thin drawn lines; `hair_long` lies on the shoulders and may cut into a collar or mail, and
  `hair_messy` has stray strands;
  Maud and Ysolde wear clothes cut on the man's shape; a spear beside a shield is
  carried point-up like a sword; a shield push lowers the shield.
- **To do (the user, 2026-12-04):**
  - **The gang bosses' signature looks:** built 2026-12-07, not yet reviewed by the user. Each boss
    wears a piece no man of his does (GangLeaders "wears", WornLook's "own"; `forge/wardrobe.py`,
    "what marks a gang's boss") besides his own colour, and is drawn at his own size
    (`GangLeaders.drawn_size`: the King of the Ditch looms, the Carrion Lord is slight):
    - King of the Ditch: `circlet_crude`, a crude iron circlet, on a bare head in place of the cap;
    - the Butcher: `apron_butcher`, a bloodied leather apron over his brigandine;
    - the Sergeant: `mail_tabard_sergeant`, his old company's faded tabard over his mail;
    - the Carrion Lord: `hood_crow`, a black hood hung with crows' feathers;
    - the Fen Warden: `cloak_reeds`, a ragged cape and back-cloth of fen reeds;
    - the Quick Knife: `scarf_long`, his gang's scarf with its ends long down his back.
    Pictures: `shots/bosses/` (`arena.tscn -- --style=<gang> --boss --muster=3 [--backs]`).
  - **More faces and hair:** built 2026-12-07 (ManLook: ten faces, nine haircuts (six from the community's
    *Hair 01*) with balding and bald, six beards (five from the MakeHuman community packs in `assets/makehuman_src/packs_more`),
    six pairs of brows, four skins, nine colours), reviewed by the user as stills and in the game 2026-12-07.
  - **The graphics generally need fixing** (the user): the work starts from the weak points
    listed above.
- **Budgets were never measured:** the body is 27k triangles against a first guess of 14k; the
  user's machine plays it. A raid frame on the green is about 3.7 million primitives.
