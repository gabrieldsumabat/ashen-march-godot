# Browser parity

What the browser version (`C:\Users\gabri\Documents\jsgame`) has that the Godot version doesn't
have yet, system by system. Written 2026-11-26 from a read of every file of the browser game,
after the user found the first Godot demo worse than the browser version it replaces. The bar:
nothing the browser did should be missing or worse (see the browser-version memory note).

Each row is **Ported**, **Partial** (the idea is there, the browser's version of it isn't), or
**Missing**. The browser file is named so the rule can be read and ported as it is.

## 1. Sound (`audio.js`): ported 2026-11-26

The browser made every sound in code (oscillators and filtered noise), placed in the world, with
echo outdoors and in stone rooms. The Godot version now makes them the same way: `game/audio/`
(Synth, Voice, SoundBook) bakes the bank once with `tools/bake_sounds.gd`; Sounds places them;
Ambience is the standing sound of a place. Still missing: beasts (there are none yet), voices in
a closed helm, and the browser's rain (it had none either: "nothing made here sounded enough like
the real thing").

| Browser | Godot |
|---|---|
| Footfalls by ground (grass, dirt, stone, wood, mud, water), with mail or plate rattle; enemies' footfalls heard before they are seen | Ported, and better: recorded footfalls and blows (Kenney, CC0), enemy steps heard 45 m off, full panning, dulled behind you |
| Weapon swish by weight; blows on flesh, on mail, on plate; parry, crack of bone | Ported (flesh, mail and plate wired; parry and crack not yet wired to their moments) |
| Voices: a buzz and breath through three mouth resonances, slid between vowels: cries, grunts, pain, death, alerts ("To me!"), taunts; each man his own pitch; muffled in a closed helm | Better: recorded human voices (2026-11-26: John Carroll's Warrior Voice Pack, which speaks, and HaelDB's four yelling men), eight men and two captains by pitch. No closed-helm muffling yet |
| Idle sounds that give men away: talk through a wall, whistling, humming, a cough; two men talking | Ported |
| Beasts: wolves (howls at dusk), boar, deer, hounds | Partial: wolves howl far off at dusk; no beasts in the raid yet |
| The place: wind that gusts and whistles in walls, rain hiss and drops (drumming under a roof), fire breath and crackle, timbers creaking, birds by day, an owl at dusk | Ported (no rain, as in the browser) |
| A drone and tabor under a fight; plucked notes at the end of a day or a death; a lute in the cellar | Ported |
| Sound placed by distance, walls between, behind your head; open-air and stone-room echo | Ported, and better (2026-11-26): a sound with a wall in the way comes round by the way a man would walk, heard from the gap it comes through (`Hearing`); duller the further behind you; arriving parties heard from their road |

## 2. Raid

| Browser | Godot |
|---|---|
| The map, ways out by rule, captives, hunger and thirst, extraction | Ported (2026-11-26); the map is a forged village since 2026-11-30 |
| Searching takes time: a chest's things show as "?" and turn up one by one (`ui-inv.js` search) | Missing: everything shows at once |
| Dropping things on the ground in heaps, picking them up again | Missing |
| Locked doors that a key opens and that swing | Partial: the locks are on the containers |
| Rain that comes, slackens and comes again through the raid | Missing: the day's weather holds |
| Wolves come down on whoever is still up there at dusk | Dropped 2026-11-29: men only |
| Yielding: a man whose nerve goes drops his weapon and begs; F sends him off, he leaves his kit and sometimes tells you where a chest is (`raid-combat.js` yielded / freeMan) | Missing |
| Noise: footfalls, blows and shouts heard by men nearby; a thrown stone (G) lures them | Partial: your footfalls carry as in the browser (crouched 1.5 m, walking 6.5, running 15, further in armour or water, half through a wall) and blows 24 m; no stone yet |
| Sight blocked by walls (line of sight); sight cones, dusk, crouching; awareness that builds; coming to look; searching where you were lost | Ported (2026-11-26: `Senses`) |
| HUD: marks toward men who have half noticed you (amber when they come to look), where the last blows came from, a closed helm's slit, pain and blood at the edges, film grain | Partial: pips over heads, a hurt flash |
| HUD: what the quests ask, on screen, with counts | Missing |
| The way you went: your path over the map, where men fell, where it ended (the reckoning) | Missing |
| Skill and experience earned in the raid, shown at the end | Missing |
| Abbey and Hold | Missing: to be laid out as forged villages like Dunmere |

## 3. Character and body

| Browser | Godot |
|---|---|
| Seven-part body, bleeds, breaks, ruined limbs, medicines, wounds carried home, Anselm's tending | Ported (2026-11-26) |
| Skills that grow with use (`state.js` SKILLS): vigor, might, hardiness, fieldcraft, scavenging, leechcraft, guard, blades, hafted, polearms; each level a small bonus | Missing |
| Character level and experience; traders' standing and some quests need a level | Missing |
| Fed and watered between raids: a hungry night means going up weak | Partial: the larder, not your own hunger |
| Carrying weight: over the limit you are slow and quickly winded | Ported (2026-11-26: `Burden`), with momentum: the more you carry, the longer to get going, stop and turn |
| Pockets (a small grid of their own) and the hidden pouch | Partial: the pouch only |
| An off-hand shield and a sidearm | Missing (shields and sidearms are an open question) |
| Aim decides the zone: level for the head, lower for the body, down for the legs | Partial: blows land where the blade meets a hitbox |

## 4. Items

| Browser | Godot |
|---|---|
| Pictures, stats, tooltips with comparison | Ported (2026-11-26) |
| More weapons: rusty knife, seax, dagger, estoc, cudgel, mace, war axe, war hammer, quarterstaff, pitchfork, billhook, poleaxe | Missing (each needs a rig: knives on the sword's, clubs and hammers on the axe's, staves and bills on the spear's) |
| Shields: buckler, round, kite, heater | Missing |
| Wine, tusks, antlers, relics, signets and the other loot and quest goods | Partial |
| Armour patching at home with linen or hide (better with a needle); Osric mends for silver | Missing |
| Whetstone at home on the dullest edge you own | Ported (2026-11-26: right-click it in the camp) |
| Splitting a stack; turning a thing in place (right-click menu) | Missing |
| Stash filters (arms, armour, physic, food, goods, wanted) and its worth | Missing |
| "Unload everything into the stash"; remembered kits | Partial: the unload button (belt and pack); no remembered kits. Packs and belts no longer go inside packs or the pouch |

## 5. Director and enemies

| Browser | Godot |
|---|---|
| Factions, playbooks, roles, alarms, looters, arrivals, dusk, infighting, bosses | Ported (the browser's notables, named arrivals, were never filled in and were cut 2026-12-02) |
| Varied kit per man (bandits with cudgels, pitchforks, knives; sergeants with maces and poleaxes; shields) | Partial: one weapon per kind of man, from his 3D rig. Each kind weighs what its kit weighs, and is slowed by it as you are |
| Beasts: wolves circling and closing in as the light goes, boar, deer to hunt for venison, war hounds that go for bandits | Dropped 2026-11-29: men only |
| Bowmen and crossbowmen | Missing (open: the player has no bows, but may enemies?) |
| Wary groups warn you off before they fight; bandits back away from a raised guard | Ported (2026-11-26) |
| Roles dealt afresh each second to whoever is best placed, each fought its own way (press face to face, flank from your back, hold closing a pace at a time, wait out of it); going round walls by the map in a fight; more than one man swinging at once | Ported (2026-11-26) |
| Named bosses of the other maps: Hob Crowmaster, Captain Aldric | Missing (their maps aren't built) |
| Faces that move: brows, lids, a mouth that follows the voice | Ported for the traders (`FaceLife`, 2026-11-30); the fighting men share one still face |

## 6. Camp

| Browser | Godot |
|---|---|
| Traders, standing, barter, quests, daily contracts, the journey | Ported (with the new story's traders), then changed (2026-11-26): barter only, a trader's level is their cellar work |
| The browser's quest chains (about 30) | **Decided 2026-11-26: rewrite them for the new story**, keeping the browser's mechanics: chains, level gates, kills with a kind of weapon, building a work, coming home alive N times |
| Works: kitchen, door, shelves, herb bed, bench | Ported |
| Works: hearth (wounds mend faster overnight), rain butt (wake watered), pell (train a weapon skill each night), the boy's perch (Wat scavenges for silver; gleaners sooner) | Missing |
| Crafting that takes nights (up to three jobs at once), ale from grain | Partial: all crafting is at once |
| Healing at camp from a salve or poultice | Missing |
| Insurance: the brothers go out at night for what you dropped (13% of its worth) | Missing |
| Gleaners: send a villager up with what they have, instead of yourself | Missing |
| Night events: a stranger leaves something, Maud mends your armour, rats in the larder, folk you freed leave gifts; story beats on set days | Partial: raids and rats; no freed folk (only traders are held, decided 2026-11-27) |
| Maud leaves a knife, linen and salve when you have nothing | Missing |
| The briefing before you go up: the map with your way in and the open ways out, danger, a checklist (weapon, bandages, a pot, a pack, load, wounds, fed, larder), insurance, what is asked of you | Partial: choosing the map and way in |
| Skills and Journal tabs (ventures, how well you know each place); settings (volume, mouse); a save file to keep or carry; a title and pause screen; iron-man mode and best days | Partial: settings, a main menu and hardcore (one life); no Skills or Journal tab, no best days |

## 7. Co-op (`net.js`)

| Browser | Godot |
|---|---|
| Two to four players, browser to browser, a room code, pairing by hand if the broker is down; the host moves the enemies and keeps the chests; messages checked and capped | Ported over ENet by address and port (`docs/coop.md`); no room code or broker |

## 8. Look

| Browser | Godot |
|---|---|
| The world's textures, models, trees, roofs, fog, light | Replaced by the forged world (2026-11-30) |
| Sky light under roofs and trees for every surface (the browser's sky-visibility map) | Partial: the ground only |
| Image pipeline: ambient occlusion, glow, film tone, grade, vignette, grain | Partial: SSAO, glow, ACES |
| Fire smoke, embers, blood on the ground, rain falling | Partial: flames only |
| People: skinned bodies, faces, clothing and tabards | Replaced: one forged body in forged pieces and livery (2026-11-29 to 2026-12-01) |

## Order proposed

1. **Sound**: done 2026-11-26 (see section 1 for what is left).
2. **Raid feel**: timed searching, yielding, noise and sight, dropping things, the HUD marks and
   quest tracker, the reckoning map.
3. **Character**: skills, level, carrying weight, hunger between raids.
4. **Camp**: the four missing works, crafting over nights, healing at camp, insurance, gleaners,
   the briefing checklist, stash filters, kits, journal and settings, the pause screen.
5. **Beasts and kit**: wolves, boar, deer, hounds; more weapons and their rigs; shields (to decide).
6. **The Abbey and the Hold.**
7. **Co-op over the network.**
