# Third-party assets

The game's code is under the MIT licence (`LICENSE` at the top of the project). The files listed here keep their own licences.

## What the game ships with

| File | Made from | Licence |
|---|---|---|
| `rig/rig.tscn` | The skeleton of Quaternius, *Modular Character Outfits - Fantasy* (bones only, no meshes or textures) | CC0 1.0 |
| `people/body.glb`, `people/hair_*.glb`, `people/brows_*.glb`, `people/skins/`, `people/eyes/` | The MakeHuman base body, its face shapes, skins, eyes, brows, lashes and hair (MakeHuman community, *makehuman_system_assets*, https://static.makehumancommunity.org/assets/assetpacks.html), made with the MPFB add-on and reshaped onto our skeleton by `forge/body.py` and `forge/people.py`; some hair cut by us | CC0 1.0 |
| `people/hair_trim.glb`, `people/hair_long.glb` | *Hair 02* and *Hair 01* by culturalibre (MakeHuman community asset pack *Hair 01*), toned grey and refitted by `forge/people.py` | CC0 1.0 |
| `people/hair_messy.glb` | *Short messy hair* by Cortu (*Hair 01*), toned and refitted likewise | CC0 1.0 |
| `people/hair_parted.glb`, `people/hair_page.glb`, `people/hair_bowl.glb` | *Blunt bob*, *Curled under bob with bangs* and *Blunt bob with bangs* by Margaret Toigo (*Hair 01*), toned and refitted likewise; the last cut by us | CC0 1.0 |
| `people/beard_big.glb` | *Beard Sigmund (wip)* by grinsegold (MakeHuman community asset pack *Bodyparts 05*), toned grey and refitted by `forge/people.py` | CC0 1.0 |
| `people/beard_long.glb`, `people/beard_moustache.glb` | *Beard Viking* and *Moustache Viking* by RehmanPolanski (*Bodyparts 05*), toned and refitted likewise | CC0 1.0 |
| `people/beard_full.glb` | *Full beard* by grinsegold (MakeHuman community asset pack *Bodyparts 06*), toned grey and refitted by `forge/people.py` | CC BY |
| `people/beard_scruffy.glb` | *Scruffy beard 1* by Elvaerwyn (*Bodyparts 06*), toned and refitted likewise | CC BY |
| every other `people/*.glb` (the wardrobe: `systems/items/worn_db.gd` lists them) | Our own: grown from that body by `forge/wardrobe.py`, on the photographed materials and the lion below | ours (the body they are shaped on is CC0) |

The moves are our own (`anims/forged_lib.res`, baked from `MoveBook` by `tools/forge_moves.gd`). The raid world is made from the files below.

## The raid world (from the browser version)

| Folder | Made from | Licence |
|---|---|---|
| `polyhaven/tex/` | Poly Haven photographed textures (leafy_grass, dirt, brown_mud, mossy_cobblestone, rock_tile_floor, old_wood_floor, forest_ground_04, river_small_rocks, old_stone_wall, medieval_blocks_05, clay_plaster, thatch_roof_angled, pine_bark, weathered_planks, rock_boulder_dry, rust_coarse_01, rough_linen, brown_leather), 1k, https://polyhaven.com | CC0 1.0 |
| `polyhaven/models/` | Poly Haven models: wine_barrel_01, wooden_crate_01, WoodenTable_01, rock_07, rock_09, fern_02, grass_medium_02; and for the village wooden_barrels_01, wooden_bucket_01, wicker_basket_01, tree_stump_01, shrub_02, shrub_04, dead_tree_trunk, rock_moss_set_01 (1k glTF) | CC0 1.0 |
| `polyhaven/cloth/` | Poly Haven photographed materials: rough_linen, caban, brown_leather (1k colour and normal maps). Only the forge reads them: their light and dark are laid under our colours in the worn pieces (`forge/lib/textures.py`) | CC0 1.0 |
| `ambientcg_src/chainmail004/` | ambientCG, *Chainmail 004* (1k colour, opacity and normal maps), https://ambientcg.com/a/Chainmail004. Only the forge reads it: the mail of the worn pieces | CC0 1.0 |
| `heraldry_src/lion_regardant_rampant.png` | Wikimedia Commons, *Lion regardant and rampant.svg* (960 px rendering), https://commons.wikimedia.org/wiki/File:Lion_regardant_and_rampant.svg. Only the forge reads it: the outline of the Duke's lion | CC0 1.0 |
| `drawn/` | The browser version's own textures, saved from it: fir boughs, leaf clumps, cloud and grime; and the eight ground layers baked from the Poly Haven photographs by `tools/bake_ground.gd` | ours, and CC0 1.0 for the photographs in them |
| `gear/` | The weapons and shields forged by `forge/arms.py`; their pictures in `gear/tex/` are painted by the forge, the wood from the Poly Haven planks above | ours, and CC0 1.0 for the photograph in them |
| `world/` | The buildings, trees, fences and props forged by `forge/house.py`, `forge/tree.py` and `forge/props.py`; their pictures in `world/tex/` are made from the Poly Haven photographs above and painted by the forge | ours, and CC0 1.0 for the photographs in them |

The Poly Haven files were fetched for the browser version on 2026-11-24 and copied from it on
2026-11-26. The eight village models were fetched from Poly Haven on 2026-11-30. Each asset's page is `https://polyhaven.com/a/<asset>`.

CC0 1.0 is a public domain dedication (https://creativecommons.org/publicdomain/zero/1.0/): credit is
not required, but given here anyway.

## Recorded sound

| Folder | Made from | Licence |
|---|---|---|
| `kenney/impact/` | Kenney, *Impact Sounds* 1.0 (footsteps on grass, concrete, wood, snow; blows on metal, wood, flesh), https://kenney.nl/assets/impact-sounds | CC0 1.0 |
| `kenney/rpg/` | Kenney, *RPG Audio* (footsteps, cloth, coins, latches, creaks, doors), https://kenney.nl/assets/rpg-audio | CC0 1.0 |
| `voices/warrior/` | John Carroll, *Warrior Voice Pack* (66 of its 114 lines: attacks, hurts, deaths, alarms, grumbling, laughter), https://johncarroll.itch.io/warrior-voice-pack. Baked mono 22 kHz by `tools/bake_voices.gd` | CC0 1.0, as marked on its page (which asks that the pack itself not be resold) |
| `voices/yells/` | HaelDB, *male grunt/yelling sounds* (55 of its 62 yells and grunts, four men), https://opengameart.org/content/male-gruntyelling-sounds. Baked the same way | CC0 1.0 (offered as OGA-BY 3.0 or CC0; used under CC0) |

Downloaded 2026-11-26 (audio and licence files only; each Kenney pack's `License.txt` is beside its
sounds). `SoundBook.recorded` says which file plays as which sound, and `SoundBook.ACTORS` which
voice line is which cry. The rest of the game's sound is made in code (`game/audio/`, baked to
`sounds/`).

The camp's serif face is Georgia, a font that ships with Windows, named in `ui/serif.tres`: the game
ships no font file.

## Item icons

`ui/icons/*.png` (88 icons, for every item with no forged model) are drawn from the icons of
**game-icons.net** (https://game-icons.net), licensed **CC BY 3.0**
(https://creativecommons.org/licenses/by/3.0/), downloaded 2026-12-01 as
https://game-icons.net/archives/svg/zip/ffffff/transparent/game-icons.net.svg.zip and redrawn at 128 px by
`tools/make_item_icons.gd` (which lists which icon each item uses, and prints who drew each). By:

- **Lorc** (http://lorcblog.blogspot.com): lamellar, locked-chest, hood, barbute, visored-helm, leather-vest,
  mail-shirt, armor-vest, breastplate, trousers, swap-bag, belt-buckles, bandage-roll, scalpel, tree-branch,
  square-bottle, shiny-apple, cheese-wedge, wheat, beer-stein, nails, metal-bar, cartwheel, stone-block,
  claw-hammer, pincers, sewing-needle, comb, gems, candle-holder, wine-glass, vanilla-flower, holy-grail,
  tattered-banner, tied-scroll, scroll-unfurled, wax-seal, treasure-map, key, skeleton-key
- **Delapouite** (https://delapouite.com): turban, closed-barbute, sleeveless-jacket, leg-armor, shoulder-bag,
  backpack, light-backpack, slipknot, belt-armor, keyring, arm-bandage, covered-jar, arm-sling, bread, raddish,
  steak, honey-jar, waterskin, planks, rolled-cloth, rope-coil, herbs-bundle, animal-hide, coal-pile, candles,
  flint-spark, hand-saw, two-coins, tally-mark-5, ring, prayer-beads, powder-bag, sewing-string, book-cover,
  crucifix, metal-plate, notebook, knight-banner, boss-key, house-keys
- **Skoll**: brodie-helmet, pestle-mortar, ham-shank, open-treasure-chest
- **Irongamer**: armored-pants
- **Lucas** (lucasms): belt
- **DarkZaitzev** (http://darkzaitzev.deviantart.com): fish-cooked, cauldron

## Source packs (on disk, not in git)

The bake tools read these. They are git-ignored, and the game never loads them.

| Folder | Source | Version | Downloaded |
|---|---|---|---|
| `quaternius/outfits_fantasy/` | Quaternius, *Modular Character Outfits - Fantasy* [Standard, free], https://quaternius.itch.io/modular-character-outfits-fantasy | v2.1 | 2026-11-25 |
| `voices_src/warrior/`, `voices_src/yells/` | The two voice packs above, as downloaded (about 50 MB of WAV) | - | 2026-11-26 |
| `makehuman_src/` | MakeHuman community, *makehuman_system_assets_cc0.zip* (skins, eyes, hair, proxies; 281 MB), https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/ | CC0 | 2026-11-29 |
| `makehuman_src/packs_more/bodyparts05/` | MakeHuman community, *bodyparts05_cc0.zip* (beards and moustaches; 6 MB), https://static.makehumancommunity.org/assets/assetpacks/bodyparts05.html (from the mirror files2.makehumancommunity.org: the first server refuses scripted downloads) | CC0 | 2026-12-07 |
| `makehuman_src/packs_more/hair01/` | MakeHuman community, *hair01_cc0.zip* (haircuts; 217 MB), https://static.makehumancommunity.org/assets/assetpacks/hair01.html (from the mirror) | CC0 | 2026-12-07 |
| `makehuman_src/packs_more/bodyparts06/` | MakeHuman community, *bodyparts06_cc-by.zip* (beards and moustaches; 12 MB), https://static.makehumancommunity.org/assets/assetpacks/bodyparts06.html | CC-BY | 2026-12-07 |

To rebuild from them: `tools/bake_voices.gd` (the voices) and `forge/body.py` in Blender with MPFB
(the body). The skeleton is kept as it was baked; the tool that baked it from the Quaternius pack
is in git's history.
