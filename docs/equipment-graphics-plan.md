# Modular equipment graphics: the plan

Status: **Proposed** (2026-11-29). **Decided** the same day: one piece per slot, no layering;
Blender will be installed; the lab is dropped. Supersedes the low-poly direction in
[graphics-overhaul-investigation.md](graphics-overhaul-investigation.md); that document stays as
the record of what was tried.

## Goal

One realistic human body that wears equipment the way Mount & Blade: Warband does, looted the way
Tarkov does: what a man wears is a list of items, every item is drawn on him, and taking an item
off his corpse takes it off the model. Assets are generated and animated before the game runs; the
game only receives instructions for putting them on the skeleton. Humans only: wolves are removed.

Reference pictures per faction are in `docs/image_examples/` (bandits, raiders, Dukes Men, Order,
mamaluke).

## What the references and Warband tell us

**The reference kit is a small vocabulary, reused.** Across all five folders the same pieces
recur: tunic, gambeson, mail hauberk and coif, surcoat or tabard with arms, leather jerkin,
fur mantle, lamellar, plate limbs, kettle hat, nasal and spangen helms, great helm, bascinet with
aventail, gloves and gauntlets, belt with pouch and scabbard, trousers, leg wraps, boots.

**The references are layered, but the items are not.** The man-at-arms wears coif under kettle
hat, hauberk under tabard, belt over both. As in Warband, each such combination is one item with
one mesh: "kettle hat with mail coif", "mail with studded leather". The layering is built into
the piece by the forge; the game never combines layers.

**How Warband does it** (read from `Modules/Native/skins.txt`, `item_kinds1.txt` and the
`CommonRes/*.brf` list):

- The naked body is separate meshes: `man_body`, `man_calf_l`, `m_handL`, `male_head`, plus hair
  and beard meshes. Four worn slots: head, body, feet, hands.
- A worn item *replaces* its body part (body armour replaces the torso, arms and thighs; boots
  replace the calves), so skin never pokes through. Helmets are rigid on the head bone and carry
  flags for hiding hair and beard.
- Everything is skinned to one small skeleton; item data only names a mesh. Budgets are 2010
  ones: a few thousand triangles per piece, one diffuse, normal and specular texture each.

We keep this as it is: one skeleton, one piece per slot, a piece hides the body it covers, item
data names a mesh.

**Warband's files are reference only.** They are TaleWorlds' property and cannot ship in our game,
even one shared free. They are useful for measuring: proportions, triangle budgets, how a hauberk
hem is weighted, how texture space is spent.

**What failed before, and why this differs.** Downloaded statues auto-rigged badly, and primitive
shapes never read as anatomy or cloth. This plan makes every garment *from the body's own
surface*, so it inherits the body's skin weights exactly, and gets its realism from a real human
mesh and photographed materials, not from modelled detail.

## Honest ceiling

Generated assets can reach roughly Warband-with-modern-materials: correct anatomy, convincing
cloth, leather, mail and steel, proper lighting. They will not reach the Bannerlord screenshot or
the painted concepts: hand-sculpted folds, bespoke faces and ornament need an artist. Faces are
the weakest part; helmets, coifs and hoods cover most of them, as in the references.

## Architecture

### 1. Offline forge (Blender, headless, scripted)

A `forge/` folder of Python scripts, run from the command line, writes `.glb` files and textures
into `assets/people/`. Nothing in it runs in the game. It needs Blender installed (free; not on
this PC yet) with the MakeHuman add-on MPFB (CC0 bodies).

| Stage | What it does |
|---|---|
| Body | MakeHuman male body, posed to our skeleton's rest pose, bound to the existing skeleton by bone name. Cut into regions (head, neck, torso, upper arms, forearms, hands, hips, thighs, calves, feet), each marked in a vertex channel. A few faces, hair and beards. |
| Soft parts | Tunics, gambesons, mail, surcoats, trousers, hoods: body faces of the covered regions are copied, pushed out from the skin, given hems, slits, thickness and a little looseness, then weights are copied from the body. |
| Assembly | A recipe file per item lists its parts in order from the skin out (hauberk, then tabard, then belt), each a little further from the body, and joins them into one mesh. Parts are reused between items; the hidden inner surfaces are deleted. |
| Rigid parts | Helmets, plate limbs, pauldrons, shield bosses, buckles: lathed and bevelled forms with subdivision, bound to one bone each. Measured against real pieces (great helm about 22 x 25 x 35 cm). |
| Materials | Photographed CC0 sets (Poly Haven, ambientCG) for linen, wool, leather, fur, steel; a generated tileable ring pattern for mail (normal + opacity at hems); quilting and lamellar as generated height patterns. Baked ambient occlusion, edge wear and a dirt gradient per piece. |
| Export | One `.glb` per piece with its lower-detail versions, texture set, and a row in the manifest. |

Skirts and cloaks get a few extra bones added to the shared skeleton (existing clips ignore them)
and are split front and back as in the references, so wide stances do not tear them.

### 2. The manifest (the instructions the game is given)

`data/item_visuals.json`, written by the forge, one row per item id:

```
"mail_tabard": {
  "mesh": "res://assets/people/body/mail_tabard.glb",
  "slot": "body",
  "hides": ["torso", "upper_arms", "forearms", "hands", "hips"],
  "arms": true
}
"kettle_coif": { "mesh": "...", "slot": "head", "hides": ["neck"], "hides_hair": true, "hides_beard": false }
```

### 3. Runtime dresser (Godot)

- `systems/items/`: the loadout keeps today's slots; pure logic decides what is visible
  (`WornLook.of(loadout)` returns meshes to show, body regions to hide, hair and beard on or off).
  Tested without the scene tree.
- `game/people/dresser.gd`: the one entry point. `Dresser.dress(skeleton, look)` adds or removes
  skinned meshes under the shared `Skeleton3D` and sets the body's hidden-region mask (a shader
  discards hidden skin, so the body stays one draw).
- One shader for worn pieces: tint, faction arms on a marked panel, and wear from the item's
  existing `condition` value.
- Used by every person: enemies, co-op avatars, traders, captives, portraits and first-person
  arms (the same sleeve and glove meshes, so your arms show what you wear).
- Ragdolls and hit zones are bone-based and do not change.

Worn slots (**Decided**: one piece each, the loadout's slots unchanged):

| Slot | The one piece covers | Examples |
|---|---|---|
| head | head and neck | hood; arming cap; kettle hat with mail coif; nasal helm; great helm over coif; bascinet with aventail; turban helm |
| body | torso, arms, hands, hips, shoulders | ragged tunic; gambeson; leather jerkin over tunic; mail with studded leather; mail with tabard; lamellar coat with fur mantle; plate harness with surcoat |
| legs | thighs, calves, feet | trousers and shoes; leg wraps and boots; mail chausses; plate greaves over mail |
| belt, pack, weapon, shield | as now | drawn on the body: scabbard, pouch, shield on the back |

With no slot filled the man wears a fixed undershirt and braies that are part of the body, so a
stripped corpse is not naked. Gloves and boots belong to the body and legs pieces.

### 4. Loot

Every enemy gets a real loadout rolled from his kit table; the dresser draws exactly that. The
corpse screen shows his worn slots; taking a piece calls the dresser again and the body loses it.

### 5. Animation

**Decided 2026-11-29: made from scratch.** The old clips (Mixamo, the authored `au/` moves built on
a Mixamo stance) are not a base for anything new: their wrists and sword angles were wrong. The
skeleton stays; the moves are new.

- **The weapon comes first** (`game/people/moves/pose_rig.gd`, `PoseRig`). A pose says where the
  grip is and where the blade points; the right hand goes on the grip the one way a fist holds it
  (the grip slantwise across the palm, the blade leaving by the thumb, the edge facing as the
  knuckles do); the arm is solved back to the shoulder by two-bone IK, the forearm taking most of
  the hand's roll. A wrist is held to what a wrist does, each way on its own (55 degrees toward the palm, 50
  back, 18 to the thumb, 35 to the little finger): past that the hand gives and the blade turns
  with it, so no baked frame has a broken wrist. The blade may also roll up to 60 degrees off
  the edge asked for, settled once per key, where that is easier on the wrist. Feet are planted and the legs solved up to
  the hips; hips, chest and head are turned by hand.
- **Moves are keyed poses** (`move_book.gd`, `MoveBook`): a stance, then keys that name only the
  controls they set (a control a key does not name passes through on its way between the keys
  that do), with how the body arrives at each (easing) and the seconds the blow can land.
- **The edge follows the arm.** A sword's true edge faces as the knuckles do, away from the
  elbow, so the solver sets it from where the elbow is (and may roll it 8 degrees, no more, to
  ease the wrist). A cut therefore lands edge-first only if the forearm lies in the plane of the
  swing with the elbow trailing and the blade lagging behind the hand: that is authored, with
  "elbow_r" and "point". `MoveBook.edge_off` measures it, the bake prints it, and a test holds
  every cut to within 30 degrees while it can land.
- **Baked offline** by `tools/forge_moves.gd` into `assets/anims/forged_lib.res`, played as
  `fm/<name>`. The tool prints, for every key, how far the wrist bends and how far the blade
  ended from what was asked. Tests hold every frame of every move to the wrist's limits.
- **Seat:** forged moves need the weapon seated by `PoseRig.SEAT` and `SEAT_AT` in `hand_r`, not
  the old Mixamo seat. `GripRig` still closes the fingers.

The sword-and-shield set (2026-11-29), all from the one stance:

| Move | What it is |
|---|---|
| `sword_guard` | on guard, breathing (loops) |
| `sword_advance` | the step forward on guard, in place, 0.3 m a cycle (loops; backwards it is the step back) |
| `sword_cut_high` | the falling cut from the right shoulder |
| `sword_cut_side` | the level cut from the right |
| `sword_cut_back` | the backhand from the left shoulder |
| `sword_thrust` | the lunge behind the point |
| `sword_parry`, `sword_parry_hit` | the sword thrown up across the head (ends held), and a blow taken on it |
| `shield_up`, `shield_hit` | the shield arm thrown up (ends held), and a blow taken on it |
| `hit_head`, `hit_body` | struck and recovering |

To come: two-handed and polearm sets, an unarmed and at-ease set, turning, walking and running
(the hardest to make by hand; to be tried and judged against motion capture), and the switch of
the fighters from the old clips to these (they also need the weapon seated by `PoseRig.SEAT`).

```
godot --headless --script res://tools/forge_moves.gd
godot res://scenes/body_check.tscn -- --no-save --clips=fm/sword_cut_high --play --speed=0.5 --weapon=sword --pieces=hair_short --turn=90 --zoom=1.5
godot res://scenes/body_check.tscn -- --no-save --strip=fm/sword_cut_high --weapon=sword --turn=90 --zoom=1.5 --shot=shots/moves/cut.png
```

## Sequence

Each phase ends with captures for review before the next starts.

| # | Phase | Done when |
|---|---|---|
| 0 | Setup: install Blender and MPFB; remove wolves (fighter, director part, tests, faction rows); delete `lab/raider_look/` | The forge runs a hello-world export; tests pass without wolves |
| 1 | The naked man: body on our skeleton, regions, one face, hands that grip | He plays idle, walk, run, the six authored attacks and a ragdoll death in a lab scene with no broken joints |
| 2 | First full kit, the Duke's man-at-arms (`Dukes Men/menatarms.jpg`), three pieces: kettle hat with coif; mail with parted lion tabard, gloves and belt; striped trousers with wrapped boots | Front, side and moving captures stand beside the reference and are approved. This proves cloth, mail, leather, steel and heraldry |
| 3 | Runtime: manifest, `WornLook`, `Dresser`, corpse stripping, first-person arms | Equipping in the lab changes the model; looting a body undresses it; tests named `when_x_then_y` cover the rules |
| 4 | Animation rebuild on the dressed man | The clip checker passes for every weapon class |
| 5 | The wardrobe, by faction: bandits, raiders, Duke's men, Order, Mamluks; weapons and shields to the same standard | Each roster kind has a kit table and a lineup capture approved against its folder |
| 6 | Switch the game over: replace `Blocky`, `Armour`, `GangLooks`, `Muster` looks, portraits, captive props; measure a 60-man fight | The game runs with no block people; frame time is recorded |
| 7 | World and lighting to match (separate plan) | — |

Phase 0 is **done** (2026-11-29): wolves, war hounds and the lab are removed (the Host's hunting
parties are all men and follow your trail themselves; a wolf still howls far off at dusk), and
`forge/check.py` makes an MPFB body in Blender 5.3 and writes it as glTF:

```
blender --background --python forge/check.py -- shots/forge/hello_body.glb
```

Forge scripts enable MPFB themselves (`addon_utils.enable(..., default_set=True)`); it is not
loaded by default in a background run.

Phase 1 is **built, awaiting review** (2026-11-29):

- `forge/body.py` makes a MakeHuman man with his skin, eyes, brows and lashes, reshapes him onto
  the game's joints (`forge/lib/fit.py`: each bone turned and stretched along its length; the
  torso stretched evenly and its weights re-spread to the game's spine joints), marks each face
  with its body region (`BodyRegions`) and writes `assets/people/body.glb`. His hair is a piece of
  its own (`hair_short.glb`) so a helm can replace it.
- `WornMesh.on(skeleton, piece)` hangs a forged mesh on the game's skeleton, with bind poses made
  from that skeleton; `WornMesh.hide_regions(body, [...])` drops the skin under what is worn.
- `scenes/body_check.tscn` shows him in any clips, armed or not. He holds together in the T-pose,
  idle, walk, run, kick, block, slide and the authored cuts, and the game's `GripRig` closes his
  fingers round a sword.
- MakeHuman's skins, eyes and hair come from its asset pack in `assets/makehuman_src/` (not in
  git; see `assets/CREDITS.md`).

Left for later phases: the ragdoll is only seen once he replaces the block men (phase 6); the mesh
is 27k triangles against a 14k budget (measure in phase 6 before thinning it); one face and one
head of hair so far (more, and beards, with the wardrobe in phase 5).

```
blender --background --python forge/body.py -- assets/people
godot res://scenes/body_check.tscn -- --no-save --clips=mx/idle,mx/slash --weapon=sword --pieces=hair_short --hide=torso --at=0.5 --turn=25 --zoom=1.5
```

Phase 2 is **built, awaiting review** (2026-11-29): the Duke's man-at-arms as three forged pieces,
`forge/kit_man_at_arms.py` on `forge/lib/cloth.py` and `forge/lib/textures.py`.

| Piece | Slot | Made of | Hides |
|---|---|---|---|
| `kettle_coif` | head | a kettle hat down to the brow (a lathe on the head bone) over a mail coif that is one hood: one loft from the crown, round the head, beneath the chin (which is bare, as the whole face is: an opening cut in it), down the neck and into the tabard's neckline (under it, never over). Down to the jaw it is weighted to the head alone, so it turns with it | neck; no hair |
| `mail_tabard_duke` | body | a mail shirt in one piece with its sleeves (a shell of the chest, shoulders and arms to the elbow, loose and widening to the sleeve's mouth) and its skirt to mid-thigh (loft); the parted tabard as cloth laid on the mail: above the belt the mail's own shape a little further out, with shoulder straps and open from the armpit up (shell), below it a skirt in folds to the knee (loft), all with the thickness of cloth; a buckled belt with a hanging end and a pouch, a slung sword belt and scabbard (lofts and blocks); leather gauntlets (shell, flared cuff) | torso, upper arms, forearms, hands, hips |
| `hose_boots` | legs | loose striped trousers (a loft round each leg, full at the knee, gathered into the boot), boots (shell, the feet closed into shoes) | thighs, calves, feet |

**A garment has its own shape** (decided 2026-11-29, after the first hose looked painted on): it is
drawn as rings round the trunk, an arm or a leg with that garment's ease, and only its movement
comes from the skeleton. Only what fits like a skin is a shell of it (coif, gauntlets, boots).
Layers are ordered by ease at every height (trousers inside mail inside tabard) and hang alike, or
one pokes through another. **A garment is one surface** (2026-11-29, after gaps showed where parts
met): openings are cut in it (`cloth.cut`: the face in the hood, the armholes in the tabard),
never left between separate parts laid side by side. **What must move as the body does is
the body's own shape** (same day): where a garment crosses a joint that opens (shoulder, armpit)
it is a shell of the skin there, so no pose opens a hole; and what must move with one bone alone
is weighted to it outright (`cloth.follow`: the hood with the head).

How pieces are made: a *shell* is a copy of part of the skin pushed outward, so it has the skin's
own weights; a *loft* is a surface through rings drawn round the body's outline pulled taut (cloth
does not dip between the legs), weighted from the six nearest points of skin, a small share hung
from the hips; a *lathe* is a rigid turned form on one bone. Textures (mail, weave, stripes,
leather, steel, the arms) are made in code with their normal maps. The game does not yet dress
anyone in them (phase 3); `scenes/body_check.tscn --pieces=... --hide=...` shows them.

**Closer to the reference** (2026-11-29, tried at the user's word):

- *Photographed materials* (Poly Haven, CC0, in `assets/polyhaven/cloth/`): rough linen for the
  tabard, a wool coating for the trousers, leather for belt, boots and gauntlets. The forge takes
  each photograph's light and dark and lays our colours on it (`textures.cloth_photo` and its kin),
  with the photograph's own normal map. The mail is ambientCG's photographed Chainmail 004, black
  where the photograph is open between the rings; the steel is still made in code. The lion is
  the outline of a CC0 drawing from Wikimedia Commons (`textures.lion`).
- *Shadow, grime and mud baked into each piece* as vertex colours (`cloth.shade`): each point
  darkened by how much of the sky the rest of him hides, blotched all over, browned by height.
- *Folds*: below the belt the tabard's rings are gathered into folds that deepen to the hem
  (`_fold`); slighter ones where it blouses over the belt.
- *Light*: the check scene is an overcast sky that steel reflects, with soft shadows.

Not yet in the kit: the boot wrappings, a beard, hems with thickness and
stitching, rivets and a rolled rim on the helm, wear on the steel.

```
blender --background --python forge/kit_man_at_arms.py -- assets/people
godot res://scenes/body_check.tscn -- --no-save --clips=fm/sword_guard --weapon=sword --pieces=hose_boots,mail_tabard_duke,kettle_coif --hide=neck,torso,upper_arms,forearms,hands,hips,thighs,calves,feet --turn=25 --zoom=2.3
```

Phase 3 is **begun** (2026-11-29): the Duke's men wear the forged kit in the game.

- `systems/items/worn_db.gd` (`WornDb`) is the manifest, in code for now: each forged piece's slot,
  the body regions it hides and whether it covers the hair; which item shows as which piece on
  which side's men (the Host's `kettle_helm` is `kettle_coif`, its `mail_hauberk` is
  `mail_tabard_duke`); and each side's clothes for a slot nothing forged is worn in (the Host's
  legs: `hose_boots`).
- `WornLook.of(worn, side)` decides the look: pieces, hidden regions, hair, and which worn items
  have no forged piece yet and stay in blocks. Tested without the scene tree.
- `Raider._build_body` dresses him from it (`Raider.side` is set by `Muster`); a forged coat
  carries the livery, so he gets no sash over it.
- See it: `scenes/arena.tscn -- --no-save --duel --faction=host --wear=kettle_helm,mail_hauberk`.

Not yet: other items and sides (they need their pieces forged), stripping a corpse of what it
wears, the player's own body and arms, and a mail hauberk that is not under the Duke's tabard.

Phase 5 is **generated, awaiting review** (2026-11-30): the whole wardrobe, 23 pieces (6 head, 12
body, 5 legs), from `forge/wardrobe.py` (which replaces `forge/kit_man_at_arms.py`). Every head,
body and legs item now shows as a forged piece on every side, each side has clothes for a slot
with no armour in it, and no raider wears block armour any more. The pieces, their pictures and
their review status are listed one a row in [wardrobe-review.md](wardrobe-review.md), to be gone
through one at a time; `tools/wardrobe_sheet.sh` makes the pictures.

**Raiders switched early** (2026-11-29, ahead of phases 2 to 5, to see the body and moves in the
game): every raider is built on the forged body (`Raider._build_body`), in linen braies drawn by
the skin shader, with hair unless his head is covered. A man with a one-handed weapon fights
with the moves made from scratch (`Raider.FORGED`: guard, parry or shield raise, three light
blows, the falling cut as his heavy, two hit reactions) and holds his weapon by `PoseRig.SEAT`.
Still old, on purpose, until their replacements exist:

- armour, helms, gang marks and sashes are the block pieces, hung on the new body (phase 2 on);
- two-handed weapons and polearms keep the old clips and seat (no forged set yet);
- walking, running, strafing, being knocked down and getting up are the old motion capture;
- the player's own arms, co-op avatars, traders, captives and portraits are still block people.

Phases 1 and 2 are the risk. If the man-at-arms is not good enough after two passes, stop and
reconsider the source of the pieces before building a wardrobe on it.

## Budgets (starting points, measured in phase 6)

- Body about 14k triangles; head piece up to 5k, body piece up to 15k, legs piece up to 8k; a
  fully dressed man under 40k at full detail, with automatic lower-detail versions for distance.
- Textures 2k for the body and the body piece, 1k for head and legs pieces.
- About six skinned meshes per man (body, three pieces, belt, pack), plus weapon and shield.

## Decided

1. **One piece per slot.** No layering in the game; a layered look is its own item.
2. **Blender.** You install it and the MPFB add-on; everything after is scripted.
3. **The lab** (`lab/raider_look/`) is deleted in phase 0. Its great helm measurements (about
   22 x 25 x 35 cm) are the only thing carried over.

### Two-handed and polearm moves (2026-11-30)

Two more sets in `MoveBook`, baked with the rest by `tools/forge_moves.gd`: `long_` (a sword in
both hands: greatsword, longsword, estoc) and `pole_` (halberd, bill, poleaxe, staff, pitchfork).
Each has a guard, an advance, its blows, a parry and how a blow is taken. `PoseRig` has a new
control, `off_hand`: the left fist closes on the weapon the right hand holds, that many metres up
it, and up a haft it slides back toward the right hand where its arm cannot reach. A key marked
`"lead": true` turns the true edge the way the blade is travelling. Every raider now fights with
forged moves (`FORGED`, `FORGED_SET` in `game/fighters/raider.gd`); a kind whose old heavy blow
could not be blocked keeps that, and the sweeps keep their wider arc. Still old: locomotion, and
the spear, which fights with the one-handed set.

The two-handed cuts were keyed again on 2026-12-01 to be wound up through a wide arc
(`long_cut_high`, `long_cut_side`, `long_cut_back`, `pole_cut_side`, `pole_cut_high`): see
"Enemy attacks" in [combat.md](combat.md). A weapon only points behind a man if his arms can
hold it there: the right hand goes high or out to his side with the elbow before it, and the
left slides down a haft toward the right. A pose asked for with the elbow behind the hand came
out up to 78 degrees short of where the blade was meant to point (`tools/forge_moves.gd` prints
how far off each key is). `MoveBook.swung_through` says how far a blow swings from the top of
its wind-up to where it lands, and the tests hold the two-handed cuts to at least 90 degrees.

### Going about (2026-11-30)

Walking, running, stepping back and stepping to either side are made from each set's stance
(`MoveBook.GAITS`, `_gait`), not keyed by hand: `<set>_walk`, `_run`, `_back`, `_strafe_l`,
`_strafe_r` for `sword`, `long`, `pole`, and `ease` (unarmed: `ease_stand`, `ease_run` for freed
captives). A man walks holding his weapon as he stands with it, so there is no pop between
standing and going. Raiders pick the gait by how they are moving and play it at its own pace
(`MoveBook.pace`). No raider plays an `mx/` or `au/` clip any more. Left as library clips:
being knocked down and getting up (`Hit_Knockback`, `LayToIdle`), the traders' portrait idles,
and the idle that keeps the player's first-person arms updating.

## The world (begun 2026-11-30)

Decided with the user: keep the raid maps' layouts but drop the tile grid (walls at any angle,
winding roads, uneven ground); buildings and walls forged by our own Blender scripts, trees,
rocks and small props downloaded; one house first, reviewed closely, before the rest follow it.

`forge/house.py` makes a timber-framed cottage from sizes and a list of openings for each wall
(`Cottage`): rubble plinth, timber frame with daub between, thatch, plank door, shuttered
windows, stone chimney, all in the Poly Haven photographs already on disk. Run
`blender --background --python forge/house.py -- assets/world`; look at it with
`scenes/world_check.tscn -- --piece=cottage --turns=30,210 --shot=shots/world_cottage.png`.
Not in the game yet. A house is written as `<name>.gltf` and `.bin` (under 1 MB) and its pictures
once into `assets/world/tex`, which every house shares.

The cottage after its first review (2026-11-30): the thatch eaves and verges are ragged and the
eave rounded; weathering is painted into the meshes as vertex colour (`weathering` in the forge:
damp rising up the daub and plinth, drips under the eaves, the thatch darker toward its eaves;
no moss: the user did not want green on the roof), which hides
the repeat of the photographs; the daub picture is mottled and crazed; inside are a hearth, tie
beams and rafters, a table and benches, a bed, a chest, shelves and a stool (`Cottage.furnished`).
An imported material ignores vertex colour, so a forged piece is made with `ForgedPiece.make`.
The furniture is part of the house mesh: loot will want the chest as a thing of its own.

The other timber buildings (2026-11-30), each the cottage with its sizes, openings and insides
changed (`HOUSES`): hovel, longhouse, barn (a cart gate, a hay loft and ladder), stables (open
bays with stalls and mangers), store (crates, sacks, shelves), kennels, boathouse (open at one
gable). The maps call most roofs "rafters", so cottage, hovel, longhouse, barn and boathouse
also come burnt (`burnt_<name>`): charred rafters, soot down the walls, fallen timbers inside.
Look at one with `world_check.tscn -- --piece=barn --turns=35,215 --far=17 --height=3 --look=2`.

The stone buildings (2026-11-30), from the same script (`walls = "stone"`): thick rubble walls
with dressed corners, jambs and footing, openings under pointed or round arches (`_stone_wall`,
`_arch`), slates in lapped courses on boards (`_slates`), coped gables, battlements on a flat
roof. They are stone_house, chapel (buttresses, a bell-cote, altar and benches), hall, smithy
(open under one arch, an anvil by the forge), mill (a wheel on its gable), tower and gatehouse.
The user wants the feel of a looted village, not the old maps followed, so every building, timber
or stone, is forged whole and burnt (`burnt_<name>`): thirty in all, 65 MB with their pictures.
No slate photograph was downloaded: the slates are the flagstone picture toned blue-grey.
After forging a new piece, set `meshes/generate_lods=false` in its `.gltf.import` and re-import.

A first village (2026-11-30): `data/villages/dunmere.json` gives roads as lines of points and
each building as a piece, a place and what its front looks at, in metres, on no grid.
`VillagePlan` (systems/world) reads it with the footprints the forge writes to
`assets/world/pieces.json`, and its tests hold that no two buildings crowd each other, no road
runs into one, each is near a road, and between a third and two thirds are burnt. Twenty-three
buildings on a winding road with a lane to the chapel and one to the mill. See it with
`scenes/village_check.tscn` (`--walk` to go about it). It is a viewing scene only: flat ground,
no trees, fences, props, water, collision or path-finding, and the raids still use the old maps.

The village dressed (2026-11-30). Poly Haven's trees are millions of polygons each, so trees are
forged: `forge/tree.py` grows a trunk and boughs limb from limb in photographed bark and hangs
leaf cards painted by the forge (oak_a, oak_b, ash_a, sapling, dead_a, dead_b, charred_a,
charred_b) and firs with the game's own bough picture (fir_a, fir_b). `forge/props.py` makes
fence, fence_broken, well, cart, cart_wreck, rubble_a, rubble_b and grave from the houses'
materials. Eight small Poly Haven models were fetched for barrels, buckets, baskets, stumps,
shrubs, a fallen trunk and mossy stones. The plan scatters trees through named patches (the same
every time, none in a house or road, charred where a fire reached), runs fences along lines with
gaps at roads, and sets props down by hand; all of it tested. Weak: the firs are flat cards, the
wrecked cart reads as a box on end, there is no grass or undergrowth, and nothing sways.

Walls that stop and doors that open (2026-11-30). The forge hangs every door and gate leaf as a
part of its own (`Builder.hang`), shut, placed at its hinge and named for its swing
(`door0_m95`, `gate1_p100`). `DoorSwing` (systems/world) reads that and keeps the door's turn;
`Door` (game/world) puts it on the hung part with a block that swings with it.
`ForgedPiece.make(piece, true)` gives every mesh but leaves a two-sided body of its own shape, so
walls, floors, furniture, trunks, fences and props all stop a walker. Floors were lowered to the
doorstep (`FLOOR`), so there is no climb at a threshold. `village_check.tscn -- --walk` walks the
village on foot (E uses a door; the burnt houses and four in ten of the rest stand open) and
`--fly` passes through everything. Checked by a scripted walk: stopped by a wall, opened a door,
walked in onto the floor. Not done: the raids' own player and raiders do not use any of this yet.

### Dying, and three faults from review (2026-11-30)

- *Dying:* a dead man no longer goes to a physics ragdoll (its joints had no limits and the body
  flailed). He falls by a move made beforehand and lies as it ends: on his back when the blow came
  from in front, on his face when it came from behind (`MoveBook.FALLS`, `<set>_fall_back`,
  `_fall_front`; `Raider._fall`). In co-op the host still sends where the body's bones are.
- *A blade spinning in the hand:* the edge a cut lands with is now kept through its follow-through,
  and a thrust keeps its stance's edge throughout (`"keep_edge"`). A test holds every blow's blade
  to under 45 degrees of roll in a frame.
- *A grid on faces under a brim:* this was the check scenes' own wide, soft sun breaking a shadow
  into dots. Their sun is narrower now. The game's light never had it.

### Dunmere raided as the forged village (2026-11-30)

The user asked for the raid to run on the new map with real collision, and for the map to be
remade to suit the theme and the period. Dunmere is now a street village: tofts along the
street with crofts fenced behind them, a green with the well and a gallows, the parish church
in its yard with the priest's house, tithe barn and undercroft behind, the Reeve's Hall in a
manor court (strongroom tower, stables, store, kennels, a burnt gatehouse), a smithy, a mill on a
stream that the street and the south road ford, strip fields, and a camp in each wood. It is
written by a script kept out of the repo into `data/villages/dunmere.json`.

How the raid uses it:
- `MapDb` entry `"village": "dunmere"` in place of `"layout"`. `VillagePlaces` gives the rest of
  the game the same map it had from a tile layout (buildings, zones, 101 containers with the
  old ids such as `strongroom_coffer`, ways in and out, captives, boss, anchors).
- `VillageGrid` draws a half-metre grid from the plan for paths, sight and sound: walls from the
  openings the forge records in `pieces.json`, doors as ways through, deep water with fords.
  `TileLayout` now has its own `tile`. In a raid `VillageDress.correct` then marks every tile
  that forged furniture or props really fill, by asking the physics world.
- `TileWorld` keeps the ground, water, containers, forest beyond the edge and hills, and stands
  the forged village up with `VillageDress` instead of drawing walls. Buildings are sunk 10 cm so
  floors meet the ground with no step. `Plants` sows by the 2 m square whatever the tile.
- Doors: E opens or shuts the one you look at; a raider who comes up to a shut door throws it open.

Checked: 823 tests; two unattended raid runs with no script errors; a scripted check that a
door opens and paths lead into buildings. Not checked by hand. Not done: doors are not shared
between co-op players; the viewing scene does not draw the stream or fields; the abbey and the
hold are still unbuilt.

### Bridges, and the weapons and shields forged (2026-11-30)

The stream runs in a channel cut below the ground (`TileWorld._streams`, a hole in the ground
shader) and cannot be crossed but by the forged timber bridge that `VillagePlan.bridges` sets
wherever a road meets it. The fords are gone.

`forge/arms.py` forges all 18 weapon kinds and the 4 shields into `assets/gear`: blades with a
diamond or backed section and a point, turned grips and pommels, ash hafts, heads cut to an
outline and ground to an edge, shields of boards under a pale face. `Sword` and `ShieldModel`
load them in place of blocks; every length, and the Base and Tip markers, are what the block
weapons had, so reach is unchanged. A shield's face is tinted with its side's paint and its
forged cross or band is shown as the mark asks. See them with `scenes/gear_check.tscn`
(`--shields` for the shields).

The arms in view (2026-11-30) are the forged body's own, with the sleeves of whatever is worn
on the body: `MeshCut` keeps the triangles of a skinned mesh that chosen bones carry,
`WornMesh.part` hangs that part on a skeleton, and `ViewModel.dress` puts each arm on the
first-person rig, re-dressed when the kit changes.

### The first-person view, rebuilt (2026-11-30)

The old rig (`FPArms`, `FPShield`, the grip rules in `Player`) fitted the hand to the weapon
afresh every frame and is gone. In its place, with Vermintide as the reference:

- **Four holds** (`ViewHold`): `one_hand` (sword, axe, mace, knife), `two_hand` (long swords),
  `pole` (spear, staff, halberd) and `shield`. A moveset names its hold (`Weapons` "hold"), so a
  new weapon is given a hold and nothing else. A hold says where along the handle each hand is
  and how the handle slants across its palm (`HandSeat`); the thumb is always toward the blade.
- **The grip is made by shape** (`FingerWrap`): each finger bone is turned from an open hand
  until its flesh meets the handle, which is measured from the weapon's own mesh
  (`HandSeat.radius_of`), and the thumb goes round the other way beside the first finger. The
  forged grips and hafts were thinned to what a hand closes on (28 to 35 mm, from 38 to 44).
- **The arm is worked back from the hand** (`ViewArm`): the forearm rolls with the hand, the
  wrist only bends thumb to little finger and never past what a wrist does, and an elbow that
  would show is tucked under the view or past its side. Each arm hangs on its own skeleton,
  carried to where its upper arm is (`ViewModel`), so nothing of the shoulder is left stretched.
- **Moves are written as an arm makes them** (`ViewMoves`): a key gives the blade's direction
  and the elbow or wrist, and the weapon follows. A cut is four keys: drawn, meeting its mark,
  spent, settled. From the first to the third the edge leads (within 15 degrees for every sword
  cut); from the third to the fourth the wrist turns over below the view; from the fourth the
  weapon rises to the ready with no roll about its blade. A haft turns in the forward hand.
- **A shield** is held by an upright bar that stands off its back, the forearm along the board
  under a strap, the same for all four shapes (`forge/arms.py`, `ViewHold.shield_bar`).
  Lowered it hangs at your left, placed by its top rim. Raised (2026-12-01) it is placed by
  its grip, so the fist on its bar is in view behind the board, as Vermintide shows a guard:
  the board leans away at its top and over to the right, the forearm comes in from the left
  edge, and the back of the board fills the lower left of the view up to about the horizon. A
  taller shield stands higher over its hand and hides more; a kite is let down by what it
  stands more than 0.45 m above its grip, so it can still be seen over (`ViewMoves.SHIELD`,
  `RIM_OVER`).
- **A lens of their own** (`ViewHold.VIEW_FOV`, 62 degrees top to bottom): the weapon, the
  shield and the arms are drawn through it whatever the game's field of view is set to, so
  hands and hilts are as large and near as Vermintide's and look the same at every setting.
  Plain materials take it from the engine (`fov_override`), skin from its own shader
  (`lens`). A blow lands, and sparks fly, where the weapon is seen (`ViewHold.seen_at`,
  `BladeSweep.lens`). Every stance and cut is placed for that view: the one-handed ready
  leans the weapon forward so a sword's point and an axe's head are in the frame, a backhand
  is drawn across the body with the forearm low, a blow reaches out as it meets its mark, and
  a halberd held back for a heavy blow stays in sight.
- **The arms are fixed in the view** (2026-12-01): turning your head moves nothing of the
  weapon or the arms. The weapon used to lag a turn, shifted by up to 3.6 cm and swung about its
  grip by how fast you turned with no limit to it (30 degrees on a quick turn), and the arms,
  worked back from the hands afresh each frame, went with it: "turning my screen results in my
  arms moving all over. The arms should be in a fixed location." A step still bobs the weapon a
  centimetre, and a blow on the guard still knocks it back.
- **Nothing held is cut off by a wall** (2026-12-01, `ViewHold.DEPTH_KEPT`): the weapon, the
  shield and the arms are drawn where they are but counted nearer where what hides what is
  decided, never deeper than 0.2 m (`ViewHold.counted_depth`), which is less than your own
  girth, so a wall you stand against never comes between you and your blade. Plain materials
  take it from the engine (`z_clip_scale`), skin from its own shader (`depth_kept`), and the
  eye sees from 3 cm on (`ViewHold.EYE_NEAR`). The ambient shading reads the same depth; no
  mark of it shows on the hands, against a wall or in the open.
- **A pole is carried with its head turned** (2026-12-01): a key may say `"turn"`, degrees the
  weapon is turned about its own length in the right hand. A sword's flat grip never turns in
  the fist; a round haft does, and the pole's stances carry it turned to where its blows need
  it. Drawing a halberd back for a sweep now turns its head about 20 degrees, where it turned
  95, and for the overhead 18, where it turned 58.
- **No elbow on the way to a blow** (2026-12-01): every blow's start is placed so that both
  elbows stay at least 2.5 cm out of the view all the way there from the ready, and while a
  heavy is held back (`WindUp.HELD_BACK`). The pole's sweeps and its overhead were drawn lower
  for it, and the heavy sweep further in from the right edge, where its haft is seen.
- **The wind-up does not guess** (`WindUp`): an attack still held may become the next heavy
  blow, which is not always drawn on the side the next light one is. A held attack waits a
  moment (a quick press is let go in it, and a weapon still down from the last blow comes up
  toward the ready meanwhile), then is drawn straight for the heavy blow; let go on the way it
  is drawn for the light one from where it has got to. A greatsword's second heavy, from
  above, no longer goes left first. In a wind-up the weapon turns as fast as the hand goes,
  and the next blow is begun only once the last has settled, never from the middle of its
  follow-through.
- **After a blow** the wrist turns over below the view in a short follow-through and the
  weapon is hauled back quickly at first. Nothing of the weapon or the hand is in view for
  about a quarter of a second after a sword's cut (16 frames), a third after an axe's or a
  greatsword's (`tools/view_watch.gd` counts it).
- **A blow comes home** (2026-12-01, `Stroke`): a cut that crosses the body is spent with the
  hand near you and low (0.2 m before the eye, 0.34 m under it), as an arm folds across the
  chest at the end of a cut, where it was spent 0.34 m out at arm's length. Out there the
  hand dropped below the view while the elbow, raised behind it, stood up alone in the bottom
  of the view for about seven frames: "it throws off the immersion cause the elbow is at an
  odd angle". The overheads settle nearer and lower for the same reason, and the thrusts run
  2 cm lower. Now no elbow comes within 2 cm of the view at any moment of any blow, nor in the
  guard, a push, a stagger or a blow chained out of the last. The view is empty no longer
  than it was. How a blow is paced between its keys (the strike, the follow-through, the way
  back) is `Stroke`, which the player plays and the tests check.
- **A thrust is driven home** (2026-12-01): the pole's jab only swung the spear round to point
  at its mark, its rear hand going 2 cm forward, and the user found "it doesnt feel like the
  moves forward on the jab". Now the spear is drawn back along its own line until the leading
  hand is under the view, then driven 0.46 m forward: that hand comes up out of the bottom
  corner to near the middle of the view with the arm straight behind it, holds there a
  moment, and is pulled half back before the weapon goes to the ready, so jabs in a row pump
  in and out. The rear hand stays under the view throughout. The eye leans in with any
  thrust, by 14% of how far the weapon has been driven (5 cm with a spear, 2 to 3 with a
  sword) and comes back with it (`Stroke.leant_in`); a cut does not move it.

`tools/view_report.gd` prints, for every stance and cut, each wrist's bend, where each elbow is
and whether it shows, how far off its edge the blade travels and how far it rolls going out and
coming back. `tools/view_watch.gd` plays every move of every weapon in the combat test with
the player's own code and says how near the view an elbow comes in each and for how long the
view is empty. `scenes/view_check.tscn` shows a hold alone (`--sheet`, `--grips`, `--shot`, `--play`).
`tests/view/` holds the rules: no elbow or strained wrist at any stance, every moveset's cuts
exist in its hold, swords swing edge first, no blow rolls the weapon on its way back or turns
it over as it is drawn, a blow lands where the weapon is seen, something of the weapon shows
while a heavy blow is held back and no elbow does, on the way there or held, a held wind-up
is drawn for the heavy blow but not before a quick press is over, a raised shield shows the
hand on its bar, nothing held is counted deeper than a wall can stand, no elbow comes
into view anywhere in a blow: struck, followed through or brought back, light weapon or heavy,
and a thrust is driven forward along its own line (a pole's at least 0.4 m, its leading hand
from under the view deep into it), the eye leaning in with it.

Frames from the game are kept in `docs/first-person-demo/`, eight to a sheet: each hold's
stances and a blow or two, `greatsword_heavychain`, two heavy blows in a row, the round and
the kite shield raised, and `polearm_at_a_wall`, a halberd swung with a wall 0.4 m before the eye.

Not done: a push made with a shield on the arm lowers the shield for the shove where it might
shove with it.

Still in blocks: some raiders' fixed suits (bandit thralls),
loot containers and the old props (tents, gallows, braziers, exit markers), the forest beyond
the map's edge, the camp scene.
