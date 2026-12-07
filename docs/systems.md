# Systems

How the game is put together in code, system by system, so each one can be fleshed out on its
own. The logic lives in `systems/` and never touches the scene tree; the Godot side (`game/`,
`ui/`, `scenes/`) only shows it and feeds it events.

**Where things are** (tidied 2026-11-27):

| Folder | What is in it |
|---|---|
| `systems/<raid, quests, director, campaign, items, party, people, world, view, settings, common>/` | The rules, pure logic, tested headless |
| `game/` | The Game autoload (`game_state.gd`), the game clock (`game_clock.gd`, autoload Clock), the settings put into effect (`options.gd`, autoload Options), `args.gd` (the command line), `shapes.gd` (a fighter's collision shapes), `fx.gd`, `controls.gd` (the keys), audio |
| `game/fighters/` | Fighter, a `Blow` between fighters, `FightTrace` (the fighters' console lines and counts), `Blend` (how fast a body goes from one move to the next); `player/` you (`Player` and its parts: input, swing, blow, movement, pose, feel, learning); `raider/` the enemy (`Raider` and its parts: senses, ways, blows, defence, roles, medic, outfit, puppet, corpse; `RaiderState`, what he is doing); `CharacterModel` builds the skeleton every person stands on, with the forged moves |
| `game/people/`, `systems/people/`, `systems/items/worn_*.gd` | How people look: `Dresser` (the forged body and what is worn on it, put on and taken off), `WornMesh`, `WornDb` and `WornLook` (which item shows as which forged piece), `ManLook` (a man's own hair and beard), `Faces` and `FaceLife` (the traders' bodies, clothes and living faces), `Portrait`; `moves/` the forged moves (`MoveBook`, `PoseRig`) |
| `game/world/`, `systems/world/` | The forged world: `VillagePlan`, `VillageGrid`, `VillagePlaces` (a village off the grid and the map the rest of the game reads from it), `Relief` (the lie of the land: hills, pits, ramps), `NavGrid` and `Route` (where a man can stand, and his way from corner to corner), `MapRules` (the rules any map must keep for men to get about it; `tools/check_map.sh`), `PropPieces`, `EdgeForest`, `ClearingGrid`, `DoorSwing`; `ForgedPiece`, `VillageDress`, `Door` stand it up |
| `forge/` | The Blender scripts that make everything seen, run beforehand: `body.py`, `people.py`, `wardrobe.py`, `arms.py`, `house.py`, `tree.py`, `props.py`, `goods.py` |
| `game/gear/` | Weapons and shields: the movesets (`weapons.gd`) and the models |
| `game/view/`, `systems/view/` | What you see of yourself: `ViewModel` (weapon, shield, arms, drawn through a lens of their own), and the holds, grips and moves it is worked out from; `WindUp`, how a held attack is drawn; `Stroke`, how a blow falls, follows through and is brought back |
| `game/raid/` | The raid scene (`RaidScene`, its parts in `scene/`: building, exits, searching, captives, interaction, kit, soundscape, ending, debug options), the bridge to the director (`WarbandBridge`, its parts in `bridge/`: orders, fights, alarms, deaths, chatter), `muster.gd` (a party's men given bodies, for the raid and the arena alike), brawls, props; `world/` builds the map and its sky |
| `systems/tutorial/`, `game/tutorial/`, `ui/tutorial/` | The tutorial before a new campaign (2026-12-07), a scene of its own (`scenes/tutorial.tscn`): `Drill` (the captain's ring: each lesson's words, task, deed and what the sparring man does), `Prologue` (the day: ring, scouts, warning, rout, away or fell; who fights; the story's words, which the camp's first-day intro also shows), `TutorialScene` with `TutorialRing` (watches your deeds, holds the sparring man to his part), `TutorialField` (the Company, the Duke's men, the runner), `TutorialBot` (`--bot` goes through the ring for a check) and `TutorialHud`. `Game.start_tutorial`, `end_tutorial` (played or skipped: the campaign begins), `leave_tutorial` |
| `ui/` | The palette (`Palette`, every colour), the text sizes (`TextSize`, every size of text by what it is for) and the gaps (`UiSpace`, every gap between things), kit, grids, item slots (`ItemSlot`) and item art; `menu/` the main menu, the Esc menu and the settings; `camp/` the camp's tabs and `camp/services/` the traders' services; `raid/` the HUD and inventory |
| `scenes/` | The scenes, and the review scenes (arena, look-dev, hand and clip checks) |
| `tests/` | One folder per system, mirroring `systems/` |

**Reusable pieces to reach for:** `MapDb.zone`, `zone_name`, `church_zone`, `captive_name`, `built`
for map facts; `RaidLaunch.begin` to start a raid from a campaign; `Warband.of` and `follow` to
make a party; `QuestGoal.of(kind)` for what an objective counts and says; `TraderService.make` for
a trader's panel; `Muster.man` and `dress` to give a party bodies; `Blow` to strike a man;
`Loadout.pick_up` to take something up; `Dresser` and `WornLook` to dress anyone in forged
pieces; `ForgedPiece.make` to stand a forged thing in the world; `Shapes` for a fighter's collision
shapes, `Fighter.add_collider` for the capsule he stands in; `Fighter.now` (game time, never the
wall clock) and `map_pos`; `Fighter.dice` for any roll a man makes (seeded from the raid's, never `randf`); `RaiderState` and `CombatRole` for what a man is doing and his part in a fight; `FactionDb.HOST`, `RaidOutcome`, `LeaderRank`, `QuestState`, `Aggression` and each objective's `KIND` for the ids that were bare strings (never retype one); `Warband.adopt` to give a party a strategy from `StrategyBook`; `Args` for any command-line option; `UiKit.act` for a button you may
or may not press now (greyed, with why not); `QuestDb.is_rolled` for a saved rolled quest's shape.

## Rules for the code (decided 2026-11-26, extended 2026-12-02)

- **Tests before game logic.** Every backend rule is tested headless before scenes use it.
- **Test names say the rule:** `when_<situation>_then_<outcome>`, with a comment only when the
  reason isn't obvious. A failed check says what it found (`expect(..., "what was wrong")`); a
  test that only repeats another is cut.
- **One responsibility a file**, in the folder you would look for it first (`systems/raid/combat/`
  for a fighting rule, `systems/raid/survival/` for the body and its needs).
- **Numbers at the top.** A file's tunable numbers are its first declarations, or live in a data
  table (`ItemDb`, `RaiderRoster.TYPES`, `MapDb.MAPS`); never inline in a function.
- **Nothing unused.** No function, constant, asset or doc that nothing reaches; git keeps the
  history.
- **Read like English.** Names say what a thing is or does; a function is short enough to read
  at a glance.
- **Comments only for what the code cannot say:** a class gets a short header saying what it is
  for; a line gets a note only for a reason or a unit.
- **Check a map:** `sh tools/check_map.sh <map id>` holds a built map to the rules every map must
  keep (`MapRules`: see "The rules a map must keep").
- **See where a village's places fell:** `godot --headless --path . -s res://tools/print_map.gd -- <map id>`
  prints its buildings, zones, starts, exits and the rest of its generated places, each where it stands.
- **Replay a raid:** `sh tools/replay.sh [seed] [seconds]` prints what the fighters did; every
  roll follows from the seed, so the same code prints the same lines. Diff a run on the old code
  against the new to prove a change to the fighters changed nothing.
- **Run the tests:** `sh tools/test.sh` (all) or `sh tools/test.sh <filter>`. A script error
  inside a test fails it, and one test compiles every script in the project.

## 1. Raid System: `systems/raid/`

There is one map (the user, 2026-12-06; [world-redesign.md](world-redesign.md)): Dunmere and the
land round it, 300 × 252 m, with the Duke's castle, the abbey, four bandit holds and eleven loot
places round the village. The map is static; the loot is dynamic. Dunmere is a village laid out off any grid
(`data/villages/dunmere.json`, read by `VillagePlan` in `systems/world/`; since 2026-11-30): its
forged walls are what stops a walker, and a half-metre grid is drawn from it (`VillageGrid`) only
for paths, sight and sound.

| File | What it does |
|---|---|
| `tile_layout.gd` | A grid of tiles (grass, dirt, floors, walls, trees, water...) drawn from a village or the arena's clearing: world and tile positions, what is solid or opaque, sight lines, and routes round walls and trees (Godot's A* grid, straightened) |
| `map_db.gd` | The map. Its entry names its village and adds what the village can't say: the cellar (the one way in and out), where the roads leave the map (`roads_in`), the bandits' holds and their incomes (`holds`), the Duke's castle (`castle`), locked rooms, quest items, captives, the boss, the zone the church's two sides fight over (`church_zone`) and the day they come. Lookups for zones, the church, a hold, captives |
| `raid_setup.gd` | Builds a raid from a map and a seed: rolls every container's loot, better the nearer the castle gate it stands (`LootQuality`), places the traders still held (only traders are ever captive), picks the weather and the day's event |
| `raid_state.gd` | The raid in progress: the clock, dusk and the sky's turn (`sky()`), exit states, containers (one searcher at a time, locks and keys), bodies, captives, and each member's ledger |
| `senses.gd`, `hearing.gd` | What a man notices of you, and where you hear a sound come from |
| `stuck_watch.gd` | Notices a man who means to walk and is going nowhere, and says which way he steps to get clear |
| `torch_bearers.gd` | Which man of a party carries its torch, and when it is lit |
| `raid_result.gd` | How one member's raid ended, handed to their campaign |
| `weather.gd` | The sky and the day's word from the hills, the same for everyone on a given day |
| `combat/` | The fighting rules. `BlockRules` (a blocked blow's stun and shove, the side it comes from), `BreathRules` (what swings and blocks cost, and breath coming back), `ShieldRules`, `ShoveRules`, `SwingPace` (feet and turn in a swing, and an enemy's rhythm), `BlowResult` (what a blow came to), `GuardRules` (parry, smash, crush, hold or beaten down), `StyleStats` (a gang's style and a side's drill on a man's numbers), `FormationSlots` (the march and the line), `DefenceOdds` (an enemy saving his life), `BlowRules` (armour, harm landed, zones), `BlowReach`, `CombatRank`, `Contact`, `SwingTell`; `Footwork` (how a man moves about you between blows) and `Spacing` (where he stands to fight and when he commits, by the reach of the blow he means) |
| `survival/` | The body in seven parts (`Body`), its wounds and medicine (`ItemUse`), hunger and thirst (`Vitals`), what you carry weighing on you (`Burden`), and what an enemy carries to bind his own wounds (`FieldKit`) |

**Starting a raid** (`systems/campaign/raid_launch.gd`, `RaidLaunch.begin`): the one way a raid
begins, from the camp and from the raid scene run on its own. It rolls the raid for the campaign
(abundance, rescued captives, spent quest items, the casket rule) and sets up its director with
everything the campaign knows (gangs, the church's holder, the Host's notice, Ghost, the sides
that let you be).

Items, shared by every system, are in `systems/items/`: `item_db.gd` (every item), `item.gd`,
`item_grid.gd` (the Tarkov grid), `loadout.gd` (slots and the secure pouch), `loot_tables.gd`
and `loot_roller.gd`.

**Loot lies where the village kept it** (decided 2026-11-27): iron, nails and charcoal at the
smithy (some there every raid), food and firewood in the houses, grain at the barn and the mill,
stores in the undercroft, physic and rations in the soldiers' camps, silver plate in the church
(a silver goblet there every raid), the strongroom and the hall. Each container's place comes from
the map (`VillagePlaces`: its building, room or zone; a map entry's `zone_places` names what kind
of place a zone is). A store (crate, sack, barrel, chest, toolbox, desk) draws from its own table
and from its place's goods (`LootTables.PLACES`), and what `KEPT_ONLY` names is in a store only
where it is kept; woodpiles, altars, arms racks, caches and the dead hold what they are. Looting
parties go through the places that keep what they came for, surest first (`FactionDb.WANTS`
"places"), and the news says where they are making for. The camp's "To bring back" list and the
item tooltips say where to look (`LootTables.found_at`).

**The way out** (the user, 2026-12-06): the alehouse cellar, in the middle of the village, is where
you come up and the only way back down. It is always open (exit rule `cellar`), no party holds
it, comes or goes by it, or follows you into it, and it takes you out only once you have stepped
away from it (`RaidExits`). `RaidState` still knows the old rules (a road rolled open, a toll, a
key, dusk, no heavy armour); no map uses them.

**Loot is better nearer the castle** (`systems/items/loot_quality.gd`): one number from each
container's distance to the castle gate, 1 within 80 m falling evenly to 0 at 200 m. A container's
table stays; the number makes its better rows likelier, opens the richer rows of the old harder
maps, and leans how many things are drawn (`LootRoller.roll`'s `quality`). A bandits' hold is left
out: what it holds is its own.

**Keys turn once** (decided 2026-11-26): a key stays in the first lock it opens, and with it every
lock of that key on the map opens for the rest of the raid (a room of chests, the undercroft and
the tunnel beyond). Leaving by a key gate leaves the key in it. A key ring on you (belt, pack or
pouch) opens as storage of its own, and keys you pick up go on it first. **Quest items stop turning up**
once every quest they serve is done: a chest's ledger or colours, and Black Tom's seal (proof he
is dead) once his quest is handed in; his key still drops.

**The body:** lose the head or the chest and you are dead. Cuts and thrusts can bleed (a bandage
stops a light bleed, a ligature a heavy one; a part bleeds once, a heavy bleed taking the place of a
light one); blunt blows (crushing heavies) can break a
limb (a splint sets it); a surgeon's roll brings a ruined limb back, smaller. A ruined (blacked) limb passes all it
takes, its bleed included until treated, evenly to the parts still whole; a ruined belly half again
as much. Broken or ruined legs slow you, arms slow your blows and guard. Wounds go home with you and mend a third each
night you eat; Brother Anselm tends them all for silver. Enemies keep one pool of health.

**3D side:** `game/raid/raid_scene.gd` (`RaidScene`) runs the raid. `game/raid/world/` builds the
map: `tile_world.gd` (the core, and its parts `world_ground`, `world_streams`, `world_solids`, `world_containers`, `world_horizon`: the ground, water and hills, and the village's forged buildings, trees,
fences and props stood up by `VillageDress`), `plants.gd` (grass, ferns, stones, and the forged forest beyond the map's
edge), `props.gd` (each container and prop as its forged piece, `PropPieces`), `world_tex.gd` (textures and materials), `mesh_kit.gd`,
`raid_sky.gd` (the sky, sun and air through the raid), and the shaders.
`container_prop.gd`, `exit_marker.gd` and `captive_prop.gd` are the glowing markers.

**Next steps:** the user's review of the new places, one piece at a time; terrain heights (the castle's hill, the outpost's knoll); dropping items on the ground; locked doors that swing.

## 2. Quest and Trader System: `systems/quests/`

| File | What it does |
|---|---|
| `trader_db.gd` | The five fixed traders: how each is unlocked, their work in the cellar, what they want, their barters, their services (tending, the church, mending, retraining) and the news of their arrival |
| `trade_book.gd` | A trader's level of trade (their cellar work), what a barter costs at that level, daily limits, barters opened by quests, selling for silver |
| `market.gd` | Everything for sale from every trader in one list by kind (`Market`): price, what is left, why not now, and what opens it, said as what to do ("Finish the quest The Smith", "Build Osric's Bench to level 2", "Arrives on day 3"); the services the same way |
| `quest_db.gd` | The story quests: the guided path (`PATH`, nineteen steps in three acts, each saying what it `teaches`) from the first raid to the road south, and a few off it. Saves from before the path count its new steps done once past them (`QuestLog.catch_up`) |
| `quest_log.gd` | Quest state (locked, active, ready, done), progress from raid events, claiming rewards |
| `goals/*.gd` | Each kind of objective (`QuestGoal.of(kind)`): how far along it is, how it reads, what it wants, what claiming takes. One small class each, so a new kind is a new file |
| `people_db.gd` | The five traders as people (`PeopleDb`): who each is, what they call you, their voice, greetings by situation, words as you trade, and how they pass news on. Every line is [mood, words] |
| `quest_story.gd` | Every quest told by its giver (`QuestStory`): offered, under way and done; the day's contracts and bounties get a word from their giver |
| `talk.gd` | Which line comes when (`Talk`): today's greeting from whoever has most reason to speak, a quest's lines by its stage, how a rumour is told, a word as you deal |
| `daily_contracts.gd` | Two small contracts each morning: a hunt (the built maps take it in turns) and an errand |

**Unlocks:** Maud from the start and Ysolde on day 3 (time); Osric by rescuing him from his
smithy (rescue); Brother Anselm by paying the Order his ransom (ransom); Sergeant Brand by
killing Black Tom (boss).

**Barter, not silver** (decided 2026-11-26): things are bartered for, not bought. Everything for
sale is in one Market (decided 2026-11-27), grouped by kind, with a search: what is shut to you says
what to do to open it, never only a trader's name. Each trader barters for
goods they want (Maud grain, linen and tallow; Ysolde tallies and trinkets; Osric iron, charcoal
and timber; Anselm yarrow, linen and honey; Brand tallies, iron and writs), which you go up into
the ruins to find. A trader's level of trade is their work in the cellar (Maud's Pot, Shelves,
Osric's Bench, the Herb Bed, the Barred Door): 1 before it is built, 2 and 3 as it is built and
improved. Each level above a barter's own takes a fifth off what it costs and opens that level's
barters. Quests pay in cellar materials and barter goods, and some open a barter of their own.
Silver comes from selling (valuables in one go, from the stash and your kit, to whoever pays most,
keeping back what a quest asks for and as many of each barter good as the dearest barter open now
takes) and pays for tending,
ransoms, the ferryman and the basic goods themselves: each trader sells a few of theirs a day
(linen, timber, nails, iron and the like) at twice their worth, a fifth less per level of trade,
never as dear as anyone buys them back. **Mending** (`systems/campaign/mending.gd`): once Osric is
home and his bench is built, he mends any worn armour you wear, carry or keep, for materials by
what it is made of (linen for padding, hide for leather, iron and nails for mail, iron and charcoal
for plate), its share of them by how worn it is, never less than one of each. Medicine is for your wounds alone: nothing
stores it for the road (decided 2026-11-27). The kit's unload
button moves what the cellar can use (food, materials, tools, valuables, spare arms) from the
belt, pack and secure pouch into the stash; physic, keys and the key ring, drink and the whetstone
stay on you. Cellar works take their materials a few at a time and are built when
all are in. Needs, costs and rewards are shown as item pictures.

**Objective kinds:** kill, kill a boss, hand over (optionally found in raid only), visit a zone,
get out alive, rescue, pay a ransom, larder portions, reach a day, build the cart, build a work to
a level, make a barter, learn a talent, and a road-south need met. Kills and
visits count even if you die; getting out and rescues count only if you get out.

**UI:** `ui/camp/market_tab.gd`, `quests_tab.gd`, and the conversations (`conversation.gd`, with
faces from `trader_face.gd`). What a trader does besides barter is a panel of its own in `ui/camp/services/` (`TraderService.make`), named in the trader's entry: a
new service is one panel and one word in `TraderDb`.

**Next steps:** more quests per trader and story beats that change the world (the traders' faces
are their own forged heads since 2026-12-01: `Faces`, `FaceLife`, `Portrait`); the camp crafting and upgrades from the browser version.

## 3. Director System: `systems/director/`

The director generates and controls the factions, in the campaign and on the map.

| File | What it does |
|---|---|
| `faction_db.gd` | Factions, their units, party templates, what their looters want, bosses |
| `strategy_book.gd` | Each faction's playbook: for each party make-up (lone elite, elite-led, fodder pack, lone), the strategies it may pick and how likely each is |
| `unit_kits.gd` | What each kind of enemy wears and carries (weapon, helm, coat, leggings, belt, pack), so his body can be stripped of all of it; only the armoured kinds wear metal |
| `warband.gd` | One enemy party on the map ("warband" in code, so it isn't confused with the co-op party) |
| `objectives/*.gd` | What a party does out of combat: patrol, guard, loot, hunt, leave, prowl, feud, hold a gate, feed. One small class each |
| `raid_director.gd` | Runs a raid's parties: rolls them from faction presence, steps their objectives once a second, brings arrivals, makes everyone bolder at dusk, resolves fights between parties far from players |
| `aides/*.gd` | What the director hands off, each an aide holding a back-reference to it (`DirectorAide`): rolling parties (`PartyRoller`), arrivals (`RaidArrivals`), what a party does once it has won a fight (`FightAftermath`) and the gates parties hold (`RaidGates`) |
| `in_raid/*.gd` | Each faction's own rules in a raid, as parts the director calls at the same moments (`RaidPart`): the church (`RaidChurch`), the Duke's Host (`RaidHost`: gates, horns, runners, witnesses, hunters, your trail) and the bandit gangs (`RaidGangs`: the lord in the hall, a party at each way in, nerve, escalation, feuds) |
| `campaign_director.gd` | Between raids: each faction's strength on each map and how much loot is left there; factions recover, bandits drift toward the richest map, the Host grows bolder, the church's two sides come on the day a map's entry names |
| `gang.gd`, `gangs.gd`, `gang_styles.gd` | The four bandit gangs: each one's boss, lieutenants, renown, grudges and style; what a raid and a night do to them |

**Bandit gangs** (decided 2026-11-26): the bandits are four gangs, each with a name, a boss, one
or two lieutenants, a style (`GangStyles`: who it fields, its kit, how it fights, what it comes
for, its colour and the mark on its men's heads) and a renown. Black Tom's gang holds the Reeve's
Hall at first; whoever holds it sits there with his guard. A gang grows by one for each party that
gets off the map (two with a haul, three at most a raid) and shrinks by one for every three of
its men killed; a big one slowly loses men overnight. Renown brings bigger parties, more elites
and a tougher boss. A boss killed: his first lieutenant leads, and holds a grudge against the
killer if it was you or another gang; a gang that kills another's lieutenant is owed one too. A
gang left with no boss and no lieutenant is swallowed by the gang that broke it (which grows and
takes the hall if it held it), or scatters if you broke it; a missing gang is replaced overnight.
Gangs with a grudge seek each other out on the map (`FeudObjective`) and may fight it out in the
hills overnight. A gang that wants your blood is savage and sends parties looking for you.
(Since 2026-12-07 a band keeps a hold, not the hall: its leader in the hold's main house, its
first lieutenant at the gate, nobody succeeding a leader who dies; a new band takes the hold at
once. Whoever keeps the Reeve's Hall is a boss of the quests, `HallBosses`. See
[enemies-and-factions.md](enemies-and-factions.md).) The
raid's director keeps a chronicle of who killed whom and which parties got away
(`RaidDirector.chronicle`), which the campaign reads after the raid; what happens is told in the
report. A beaten party's leader usually escapes an off-map fight; nobody storms the hall but a
gang feuding with its holder.
Traders put a price on the boss of a gang that grows strong (renown 6; `systems/quests/bounties.gd`): the
trader it hurts most posts a quest to kill whoever leads it when you find him, paid in silver and
goods; it is withdrawn if the gang is swallowed or scatters. The Raid tab lists the gangs.

**The Duke's Host** (decided 2026-11-26, rescaled 2026-11-27): what it sends, and how its men are
kitted, follow how well it knows you (`HostNotice`, mostly the men of it you kill). At first a levy
or two roaming, in their own rags and hatchets; armed, its squads (a man-at-arms and an axeman, a
halberdier and an axeman), its levies in jacks and coifs; watched, three-man patrols,
levies in padded coats and nasal helms; hunting you, its knights, and its men-at-arms in mail, helms,
maces and big shields. Each class has its own kit (`UnitKits.HOST_SETS`, graded by that notice):
levies light troops and scouts (a hatchet, seax or cudgel, a jack at most, never mail); men-at-arms
a sword and a shield, padded then mail; axemen a bearded axe; halberdiers a polearm and a helm,
padded then mail; knights heavy plate and a two-handed sword. Red livery.
They hold a post, hold a gate (`HoldGateObjective`: a way out they stand on shows amber, "held by
the Duke's Host", and stays open; never the road you came in by) or walk between posts. Drilled
(`FactionDb.drill`), they beat a bandit party off the map more often than not (58 to 75% against
new gangs). The Host starts strong and grows every day; every man it loses on a map, to anyone,
drains it there, and half of that goes to the gangs and the Order on that map. Every man's kit is
drawn on him as forged pieces (`WornLook`, `Dresser`): his helm or coif, mail, brigandine, plates
or leather, in his side's livery where it has one.

**The Order of the White Hart** (decided 2026-11-26): keeps the church (a zone with id "church") and
nothing else: every party holds a post around it, none walk or arrive by road, and they never run.
Wary at first (they warn you off), they close ranks when you kill one of theirs (a bell; every
party grows bold) but stay at the church. Their men guard and parry better and wear white
surcoats with a hart. Killed by them, you keep your kit; they keep the silver you carried and a
third of your purse as ransom (`Campaign.ransomed`).

**No beasts** (decided 2026-11-29): the game has only men. Wolves, war hounds and their dens, the
"wolves" day and the wolf pelt were removed for the equipment overhaul
([graphics.md](graphics.md)); a wolf still howls far off at dusk
(`Ambience`). The Host's hunting parties are all men and follow your trail themselves.

**Lines and captains** (decided 2026-11-26): a line's men (`Formation`) stand shoulder to shoulder
across the way to you and walk in together, each striking once you are in his reach; a party's
leader (a boss, a lieutenant, a captain) is its captain: he stays behind his men and comes in when
you are near him or his line has fallen, at a walk. A gang's boss is hardened (`Raider.harden`): in
mail and a helm, he shrugs off light blows, has twice the breath, guards and parries far better,
swings more and harder heavies, and a third of them cannot be blocked (a red glint); a lieutenant
less so.

**A strategy is an objective plus a tactic.** The objective moves the party; the tactic decides,
once it fights, each member's role (press, flank or hold), how many may attack at once, how
close you can come before it commits, and how easily it breaks.

| Tactic | Roles | Attackers | Character |
|---|---|---|---|
| line | elites press, fodder hold | 2 | drilled, steady |
| rush | everyone presses | 3 | a full rush |
| flank | one presses, two flank, the rest hold | 2 | works round you |
| skirmish | one holds, the rest flank | 2 | circles; breaks easily |

**Roles** (`RaiderRoles` in `game/fighters/raider/`, as the browser version's squads): press comes at you face to face;
flank goes wide round to your side or back and strikes only from there (or when you are busy with
another, or he is the last); hold stands off at 6.5 m and closes 0.45 m a second, striking only in
reach; past four men the rest wait out of it (but for a rush). The parts are dealt afresh each
second. Two or three may swing at once, by tactic.

**The light** (`RaidState.sky`, `RaidSky`, decided 2026-12-01): you go up at dusk to scavenge, so a raid
begins in the blue hour with the sun already down: cold blue shade, a last glow on the horizon, and
fires and lit doorways the things you steer by. That holds for the first 30% of the raid, then night
comes on steadily and has fallen by 90%. The user chose it from four looks shown (last light, sun
gone, ashen, ember): "I like B the most. Can do start at B". Shadows are filled with a shade colour
set for each stage, not by the sky, which is too dark to light anything; fires burn brighter to the
eye as the dark comes down (`Flame.in_the_dark`). The rules that turn at dusk (`is_dusk`, `darkness`:
the Drovers' Gate, bolder enemies, shorter sight) keep their own times.

**The raid's HUD tells you about yourself, not about the village** (decided 2026-12-01; the user: "remove the
compass and extracts at the top. Change the map to only show the open and conditional extracts then change
the enemy characters to print their speech where the compass used to be and remove the log. I want the
player to discover whats going on based on their visual and sound cues instead and rely on opening the map
to direct themselves"). `RaidHud`:

- **Gone:** the compass strip, the list of ways out (and its key, O) and the log. What the parties are doing
  (who has seen you, who is coming for the church, which gangs have fallen on each other, the day's weather
  and what is going round the camps) is no longer written out: `RaidDirector.say` still records it for the
  trace, but the HUD does not show it.
- **Speech** (`RaidDirector.speak`, `RaidHud.speak`): what a man near you says is printed a little above your breath bar (it was under the clock) in
  his side's colour for five seconds: a party that means to fight shouts on seeing you (`Wording.SIGHTED`),
  a wary one warns you off, a timid one pleads.
- **Notice** (`RaidHud.notice`): one line, the latest only, on what you have just done or what has just
  happened to your own body: a lock that wants a key, a wound, hunger, a captive cut loose.
- **The map** shows only the ways out you can use, green for open and amber for one at a price; a way
  that is shut is not drawn, and you find that out by going to it. Where a quest wants you is a gold eye.

- **Yourself** (the user: "shift the stamina bar to the on the bottom and bigger, remove the food and water
  and remove the numbers. Lets redo the human limbs icon to be a medieval style"): your body is a surgeon's
  "wound man" on a leaf of vellum (`BodyFigure`): hood, belted tunic, hose and pointed shoes in brown ink,
  each of the seven parts washed verdigris (whole), ochre (hurt), vermilion (badly hurt) or black (ruined).
  No numbers beside it in a raid (the kit screen keeps them). Breath is one long bar along the bottom of the
  screen, red under a quarter. Food and water have no bars: "Hungry", "Starving", "Thirsty" or "Parched" is
  written beside the figure once it bites, with your wounds and your load.

**A guard that holds is seen and heard** (`Fx.sparks`, decided 2026-12-01; the user: "add sparks which
produce some light when blocking and a clang sound"): every blow stopped by a guard rings and throws
sparks with a flash that lights the two men and the ground about them for a fifth of a second
(`SPARK_LIGHT`, `SPARK_REACH`, `SPARK_LASTS`): your guard, a blow of yours on his, one man's on another's,
and a few off the boss of a shield. Before, only your own weapon's guard and a parry did, with a flash too
small to see by. **Only steel on steel** (`Contact`, `Fx.stopped`; the user: "If they hit wood instead of
metal there should be a separate sound and no sparks"): a blow that lands on a shield, on the haft of an
axe, spear, halberd, bill, poleaxe, hammer, staff or pitchfork, or that is struck with a cudgel or a staff,
knocks (a recorded blow on wood) and throws no sparks. Not done: a guest in co-op still sees sparks on
every block.

**The camp's screens and the kit screen** (begun 2026-12-01; the user: "keep the medieval fantasy theme
evident on the UI while making it much easier for the player to process whats going and decide on their in
raid decisions. This should overhaul the player tab UI too"). First pass:

- **One look** (`UiKit`, `Palette`): panels are boards of old oak framed in tarnished brass with a rule of gold
  leaf inside and a stud at each corner (`UiKit.Framed`); a heading is written in gold after a scribe's mark
  and ruled off (`UiKit.title`, `UiKit.heading`); buttons are raised leather.
- **What you go up with** (`ReadyCheck`, `ReadyList`): seven lines, each with a wax seal (green in hand,
  amber lacking, red do not go like this) and one short line: weapon, harness, your body, dressings, food
  and drink, room, load. It stands above the button on Go up (which reads "Go
  up", "Go up as you are" or "Go up anyway" by the worst line), and in the kit screen in a raid (Tab) as
  "How you stand".
- **Dark, not parchment** (2026-12-01): a version with every screen as brown ink on a bright page of vellum was
  tried and dropped. The user: "Its too bright for the inraid screen", then "Lets do the in raid color for
  both i think the parchment is too bright". An illuminated capital on each heading was tried after it and
  dropped too: it broke the heading's first word in two.
- **The other pictures as pen and wash** (the user: "convert all the icons including the trader icons and
  clean up the text"): everything without a forged model (armour, packs, food, medicine, materials,
  valuables, keys; the tabs' and the works' little pictures) is still drawn in code from the browser
  version's shapes, but every solid shape is now inked round, lit along its upper left edges, and a square
  thing has its corners worn (`CampPictures._box`; the items' own drawings went once every item had a
  photograph or an icon, 2026-12-02). A trader's face is a round
  portrait in a frame of their colour (`TraderFace`), and stands beside their name on every line of the
  Market. Tab names are a size smaller so that none is cut off.
- **Icons for the things with no model** (the user, asked whether to bring in a free set: "Yes, download"):
  88 items (armour, packs and belts, food, medicine, materials, tools, valuables, quest things, keys) are
  shown by an icon of the game-icons.net set (CC BY 3.0, credited in `assets/CREDITS.md`), drawn in the
  item's own colour over its shadow (`tools/make_item_icons.gd` holds which icon each item uses and writes
  `assets/ui/icons/<id>.png`; `ItemPictures.icon`). Every item has a photograph or an icon (a test holds
  it); the tabs' and the works' pictures are still drawn in code (`CampPictures`).
- **The things you use and the quest's things have pictures of their own** (the user: "create custom icons
  for all of the quest and usable items ... We can leave the food and crafting material as icons to
  differentiate them"): the eight medicines, the whetstone, the four keys and the key ring, and the five
  quest things each have a small model put together for the purpose (`tools/item_props.gd`), photographed
  by the same tool as the equipment. So a picture in colour is equipment or something to use or hand in,
  and a plain pale icon is food, drink, a material, a tool of the works, a valuable, a pack or a belt.
- **Yourself on two leaves** (`YouPanel`; the user: "the equipment icons to be like tarkov and represent where
  they would go on a person, make it a toggle between health and equipment with the equipment showing on the
  first tab and health on the second"): Equipment is a man's outline with a slot where each thing is worn or
  held (helm over the head, coat on the chest, belt at the waist, hose on the legs, weapon by one hand,
  shield by the other, pack behind the shoulder); Health is the surgeon's figure with its numbers and how
  you are mending. The same in the camp and in the kit screen in a raid; the leaf showing is kept.
  A fallen man's gear is laid out on the same outline (`YouPanel.doll`), and an empty slot shows the faint
  shape of what belongs in it (`ItemSlot.BELONGS`). Taking all from a body (R) takes what is loose (in his belt,
  his pack and his pockets) and leaves what he wears on him ("the grab all should not take equipment just belt
  and pack"). Taking all fills your belt and your pack, then your secure pouch (`Loadout.take_in`; the user,
  2026-12-07: "Take all should go into my secure pouch as well"); a thing picked up on its own still goes into
  the pouch only by hand.
- **Nothing is a bare square** (the user, asked what was blocky: "The UI itself, the icons are a step in the
  right direction"): boards, buttons, slots, item tiles, meters and the figure's leaf have worn, rounded
  corners and a soft shadow under them (`UiKit.ROUND`, `UiKit.SMALL`, `UiKit.rounded`); a grid is a tray lined
  with dark cloth, its cells marked by a faint stitch and not a box round each; pips are round.
- **Item pictures from the forged models** (the user: "shift away from the blocky style to match the new
  graphics direction"): every weapon and shield is shown as a photograph of its own forged model
  (`tools/bake_item_pictures.gd` writes `assets/ui/items/<id>.png`; `ItemPictures.photograph`), and so is every piece of armour for the head, body and legs, as it hangs on a man standing with his arms let down, the man left out ("all of the equipment to have their icon match how they look in game"). Run the tool
  again when a model or an item's size in the grid changes. Everything else is an icon.
- Not done yet: the pages themselves (Today, Market, Quests, Build, Chronicle, You) keep their old layout
  under the new look, and so do the main menu and settings.

**Finding your way in the dark** (decided 2026-12-01; the user: "add labels to the map ... make the map feel
more alive with some of the bandits carrying torches to cast shadows and road signs. The player can also
raise their torch with the q button"):

- **The map** (M) places you and every way out by the layout's own tile (`TileLayout.to_tile_units`: a
  village's grid is half-metre tiles, not the old 2 m), and names each part of the village (`VillagePlan.zones`).
- **Signposts** (`RoadSigns`, `SignPost`): one stands beside every place where roads meet inside the village,
  with a board along each road that leaves it naming where that road leads: a way out, or a part of the
  village. A road that only runs on into another is followed to where that one leads. Dunmere has seven.
  The lettering is lit like everything else, so at night you read a sign by torchlight.
- **Torch-bearers** (`TorchBearers`, `TorchArm`, `Torch`): one man of every party carries a torch, if it has a
  man with a hand to spare (a one-handed weapon and no shield), and only once it is dark ("one fighter
  with a torch when its dark so they can see. When its bright they dont need it"): it is lit when night
  has fallen 35% of the way (`TorchBearers.DARK_ENOUGH`, about a third of the way through a raid). His left arm is brought up after his move has posed him, so he fights with it in his hand. The
  torch casts shadows for an eye within 30 m of it and goes out when he dies.
- **Your torch** (Q, `Player.toggle_torch`): out, it is held up on your left whenever that hand is free (only the
  torch is drawn, standing up from the bottom of the screen to the middle of its height; the arm is not):
  beside a one-handed weapon it stays up whatever you do, shield or no shield, until a blow lands on you and
  knocks it down ("The player torch should only drop once the player is hit, guard and parry or attack should
  not drop the torch with a 1h weapon. This includes blocking with a shield"); with a two-handed weapon it is
  up at the ready and comes down for a blow or a guard. Held up, you are seen half as far again (`Player.TORCH_SEEN`). The
  arena's "last weapon" test key moved from Q to F5. Not done: other players in co-op do not see your torch.

**Creeping about at night** (2026-12-01; the user: "The raids should be darker with more reliance on the
torches for light. I want a sense of the player creeping around at night"): the blue hour a raid begins in is
a little dimmer than it was and lasts its first tenth, night has fallen with a third of the raid left
(`RaidState.NIGHT_FALLS`: "start a bit brighter and have it fade to that level of darkness at the 1/3 time
left"), and by night you see the outline of a thing against a paler sky and nothing of what is on it
("see the outline of stuff but not be able to read details without a torch"): the sky is kept clear of the
fog that hid it (`volumetric_fog_sky_affect`). By night
there is little but outlines away from a fire (`RaidSky.SKY`). Torches carry further and burn brighter
(`Torch.REACH`, `LIGHT`, `LIGHT_HELD`). Your own torch does not glare on what you hold beside it ("reduce the
reflection of the torch light so its not blinding the player on their sword"): the weapon, the shield and
your arms are on a render layer of their own (`ViewModel.HELD_LAYER`) that its light is kept off, and are lit
by a seventh of it instead (`Flame.spare`, `ViewModel.TORCH_ON_HELD`).

**Fires at the village's hotspots** (2026-12-01; the user: "add some torches in the village sparely spread out
at hotspots like the well. This should help guide the player"): seven braziers stand in Dunmere besides the
two at the hall's door and the two camp fires (`data/villages/dunmere.json` "fires"): by the well, the
crossroads, the smithy, the church, the tithe barn, the mill and the south bridge, each on open ground off
the road. By night they are the points of light you steer between. Not done: enemy parties do not make for
a fire because it is lit; they go where their objectives take them.

**Told before it falls** (`SwingTell`, decided 2026-12-01): a blow with a greatsword or a polearm
is gathered up to the top of a wide wind-up (0.4 s light, 0.5 heavy), hangs there (0.12, 0.2 s) and
falls in 0.16 s; the gathering and hanging together last 0.5 to 0.75 s whatever the man's pace. The
raider plays the move's keyed wind-up and fall at whatever pace takes those times
(`RaiderBlows._told_pace`); one-handed blows keep their own.

**Saving his life** (`DefenceOdds`): a man who sees your blow coming gets his guard up by his skill,
harder the more he is hurt, or steps back out of reach; badly hurt he gives ground more and swings
less. **Weight**: each kind carries what its kit weighs (`UnitKits.expected_load`), which slows
him, gives him momentum and slows his breath, as your own load does (`Burden`): levies run down
knights. **Hearing**: your footfalls (`Senses.step_heard`) make men near by warier, and past a
third they turn and come to look.

**You grow** (decided 2026-11-26, `Progress`, `TalentDb`, the Level tab): experience from men killed (a
levy 10 to a knight 50, a lieutenant 80, a boss or captain 150), coming home (60), quests (80),
building (120) and captives freed (40) gives levels (400 + 220 per level, to 30), one talent point
each. Ten skills grow by use, as the browser version had them (to 20): vigor (running, dodging,
swinging), might (harm dealt), hardiness (hurt taken), fieldcraft (moving low near men who have not
seen you, striking them unawares), scavenging (places searched first; a better chance of turning up
something more there), leechcraft (wounds treated), guard (blocks, more for parries) and the three
weapon families (blades, hafted, polearms, by hits). The talent tree has three paths, Soldier (the
line), Survivor (the road) and Shadow (the ditch), each with four tiers opening at 0, 3, 6 and 10
points spent in it. Sergeant Brand retrains you for 40 silver a level. All of it reaches the raid as
one dictionary, `Progress.mods()`, taken up by the player (`Player.take_up`).

**A gang answers its losses** (decided 2026-11-26): a gang sends scouts first, small parties of its
common men with no named leader (`Gang.scout_units`). When a party of its scouts is wiped out, by
anyone, its lieutenant comes in by a road 20 to 60 s later with his men, to where they fell
(`RaidGangs.on_death`); when he falls, the next lieutenant; when the last has fallen, the boss
himself with his best men. Once the boss is down the gang sends no one else that raid. The gang
holding the Reeve's Hall keeps its boss in the hall from the start, and stops at its lieutenants.
No leader roams the map from the start any more.

**The Host knows you** (decided 2026-11-26, `HostNotice`): how well the Duke's Host knows you, 0 to 100,
measures its power on a map (`presence_for_raid`: its usual weight plus up to 0.6), in place of
growing by the calendar and bleeding by its losses. Each of its men you kill adds 2 (an elite 4, a
named captain 10), each witness 4 (one of its men whose party saw you and who lives when the raid
ends), each way out it held that you left by 6; every quiet day takes 4 off, all the way; each fall
halves it. Stages: armed (15: its squads; levies in jacks and coifs), watched (35: patrols; squads hold
ways out, one more for every 15 points, never all but two), hunted (55, once you have broken
through: a hunting party comes after you; its knights, and its men in mail), captains (80: a named
captain with his party). In a
raid it shares what it learns by horns and runners: half a minute after a party's first man falls
(decided 2026-11-27), whoever of it still stands blows its horn (kill them all first and no horn
sounds); a party that finds one of its dead blows it no sooner than that; every Host party within
70 m hurries to where you were, and 40 s later a runner takes word to all of them if any of the horn-blower's party
lives. A kill nobody sees brings nobody. Hunted, a hunting party comes in by a road partway through
each raid (`TrackObjective`): to where the Host last knew you were, then its huntsmen along your trail
(your last 60 s, 120 s while you bleed), freshest first; it starts at a raider, an axeman and a levy and
grows with every break-through and every raid you get away from it, to six men with a knight.
At the last stage a named captain comes too (the first is Ser Joss Harrow), hardened like a gang
boss, with more men for every raid he fails to take you and for every captain who
fell before him; killed, he is gone and another comes. The Raid tab shows the stage and what it
means for your next raid. Men run at your pace under the same load rule, a touch
slower (`Burden.top_speed`): light, you run down one who flees; in mail you cannot.

**The church** (decided 2026-11-26): the Sultan's Mamluks (FactionDb "mamluks", yellow, turbans, sabres,
lamellar) have chased the Order of the White Hart across half the world for a relic it carried off,
the Gilded Casket. Wherever both are (the abbey from the start, Dunmere from day 5), they fight over
the church (`ChurchWar`): one holds it when you come (`RaidChurch.holder`), and a party of
the other comes in by a road partway through, gathers in sight of it and goes in
(`AssaultObjective`; on its way it fights only the holders, `may_fall_out`). Once one side's party is
beaten both pull back, the winners stripping what they can carry first, and the church stands empty.
Between raids the power swings but stays even (over 200 campaigns the Order held it 53% of days,
changing hands about four times in 20 days). Face to face the Order is the stronger, about 6 to 4: over
400 arena rounds (`--faction=mamluks --versus=order`, mustered as a raid musters them, on game time)
it won 221 to 149, with 30 that ran out of time. The Order always fights as a line, its first man
its captain, shoulder to shoulder (1.15 m), shields up as it walks in; the Sultan's light men
harry (dart in, one committed blow, out and round), their heavy men break a line. **Standing**
(`Standing`): -100..100 with each side, one at a time (a gain with one costs half as much with the
other); hostile below -30, wary, friendly from 20 (they let you be unless struck), sworn from 60
(they come to your side). Your kills, their errands (three of the other side's men), relics sent
and the casket given through Brother Anselm move it; taking the casket from under the holders' eyes
drops that side to -100 and turns them on you at once. Given to the Sultan's men the casket ends
their errand and they go home; given back to the Order, the Sultan's men come on harder.

**Spoils** (decided 2026-11-26): a party that wins a fight with another strips the dead of both sides
before anything else (`StripObjective`, from `RaidDirector.after_fight`: a 3D brawl won
(`Brawls`, `WarbandBridge.fight_won`); every fight is fought on the map, none on paper). Each man works a
body, a piece every 2.5 s, the most valuable first, quest pieces left; it carries 12 kg or 4 pieces a
man, then leaves by the nearest way out, or goes back to the post it holds (a guard or a gate). What
it cannot carry stays, and you can snatch a piece from a body while they work at it (an open body
rebuilds as it thins, `RaidContainer.changes`).

**Aggression:** once a party has seen you, a bold one fights; a wary one squares up, warns you off
and fights if you crowd it, outstay its patience (9 s) or strike one of them; a timid one gives
ground and runs if pressed. A savage party has one more swinging at once and never breaks. Blood
and dusk raise it. Roles are dealt out afresh each second to whoever is best placed
(`StrategyBook.roles_in_order`), as the browser version did.

**Senses** (`systems/raid/senses.gd`, from the browser version's raid-ai.js, sharpened 2026-11-26): a
man sees where he is looking (69° each side at his ease, 92° looking about, nearly all round
fighting), and at the edge of his eye (109°) he catches a man moving upright, more slowly; never
through a wall, less far at dusk and much less far of a man who crouches. Standing at his ease he
glances over his shoulder every 6 to 12 s, and any sound turns his head. What he sees builds his
awareness over a moment: past a third he comes to look ("huh?"), at full he has seen you and
shouts, and men of his side within 24 m come to look too. Footfalls carry 2 m crouched, 9 m
walking, 22 m running, and can make him all but sure; only sight makes him sure. A fallen comrade
he sees within 12 m brings him to the body, shouting, to search round it. Blows are heard 30 m off.
If he loses sight of you he runs to where you were for 16 s, then searches four or five corners
within 12 m, and gives up ("hmph").

**Enemy pathing** (2026-12-01; `systems/world/nav_grid.gd`, `route.gd`,
`systems/raid/stuck_watch.gd`). The user found "the AI keeps getting stuck in the terrain" in the
forged village. Men no longer steer over the tile grid:

- **The walk grid** (`NavGrid`): a cell to a quarter of a metre over the whole map, open where a
  man's middle can be. Two frames into a raid `VillageDress.walk_grid` tries every cell near
  anything solid with a body's width (0.34 m, from 0.12 m to 1.6 m up: a body cannot step over
  a thing a hand high) against the real colliders: walls, tables and benches, fences, rocks,
  trunks, deep water, containers. In and about a building a shut cell is tried again a little to
  each side, so a gap a body just fits (0.8 m between a bench and the wall in the Reeve's Hall)
  is never lost between two cells. Every doorway is a way through whether its door is open or
  shut (a man throws a shut one open), and the leaf of an open door is drawn where it stands
  and redrawn each second as doors are used (`true_doors`). A few cells walled off together are
  a pocket, shut the first time anyone asks for a way into one. Dunmere's grid is one piece:
  every building can be walked into (`tests/world/test_nav_grid.gd` holds that for the plan).
- **A way** is found over the cells by Godot's A* and handed back as a handful of corners
  (under 1 ms for a way out of the hall and round it); no more than two are found in a frame by
  all the men together. `Route` keeps one man's way: straight while nothing is in the way
  (looked at four times a second), else corner to corner, found afresh every second and a half
  or when the place he is going to moves.
- **What a man costs, and who is spared it** (2026-12-07;
  [big-map-performance.md](big-map-performance.md)). Nearly all a man costs is being moved and
  posed, so: a party has bodies only within 100 m of a player or by a party it could fight
  (`BodyRange`); a man standing still is not moved at all (`Raider._at_rest`); a man further
  than 42 m from every player and not fighting is moved and posed 20 times a second, with no
  hit zones in the physics world (`FarMen`, `RaiderFar`); every man holds still for the one
  physics frame after anyone is given a body (`Raider.hold_a_frame`); and no man is set down on
  another (`StandingRoom`). A party standing at its post takes its places about the post, and a
  man's slot is always somewhere that can be walked straight to (`BridgeOrders._slot`).
- **Everyone uses it**: a party's leader walking to the director's order, the men keeping
  formation behind him (a slot inside a wall is the open ground beside it), a man going to look
  or searching, and every part in a fight. A part's footwork (a distance kept, a step back, a
  drift) is measured straight through whatever stands there, so with something between him and
  his man he first comes round by the way (`RaiderRoles._comes_round`).
- **Stuck** (`StuckWatch`): a man who means to walk at 1.25 m/s or more and in 0.6 s comes less
  than a quarter of the way is stuck: he forgets his way, finds one afresh from where he really
  stands, and steps to one side, then the other, then back and round. Stuck five times running
  where no man can stand (set down in a wall, wedged between a buttress and a door) he is put on
  the open ground beside it; men the director sets down in a wall at the start are moved at
  once (one of the Order's guards stood in the chapel's east wall every raid). At his footwork
  beside his man he is not watched: he is only being jostled.
- **Containers keep out of doorways** (`ContainerSpots.in_a_way`, `VillagePlan.ways_through`):
  a barrel the map put behind the hall's door stood in it, and nobody could get in or out.
- **Checking it**: `--hunt=45` sets every man within 45 m on you and keeps telling him where
  you are; with `--trace` each stuck man prints where he stands and against what (`STUCK`), each
  one who comes to you prints `REACHED`, and every 5 s `TALLY` counts the stretches walked and
  stuck, the milliseconds a frame takes by the clock, and `MINDS` how much of that is the men;
  `--navmap=x,z` prints the grid round a place. Headless, a quiet raid costs 2.8 ms a frame all
  told (the men 0.8 ms, finding ways 0.08 ms) and nine men fighting you in the hall 6.2 ms (3.1
  and 0.11).

**The rules a map must keep** (2026-12-01; `systems/world/map_rules.gd`,
`tests/world/test_map_rules.gd`). The user asked for "rulesets over one off fixes so we can use
it to build the other maps": what was found wrong in Dunmere is now a rule held against any map,
so the next one is put right in its data or its forged pieces, not patched in the game.
`sh tools/check_map.sh <map id>` stands the map up as a raid does (the same scene with
`--rules`), draws its walk grid from what really stands there, prints every `RULE` broken with
where, and leaves with 1 if any is. Dunmere breaks none.

| Rule | What it holds | What broke it in Dunmere | Where it is put right |
|---|---|---|---|
| `ways_in` | Every way into every building can be walked through, from the ground outside to the floor inside | A barrel behind the hall's door | The village's json (`containers`, `set_down`), or the piece's furnishing in `forge/house.py` |
| `rooms` | No part of a floor of 4 m² or more is cut off | Four containers and a forged store's goods in the little mill | The same |
| `squeezes` | No building is entered only by brushing past something (a doorway itself is never a squeeze) | The mill, past a chest by its door | The same |
| `searchable` | Everything that can be searched can be come up to within 1.6 m, from its own side of the wall | The chapel's chest and desk on its altar step, and its altar across the way up to the step; the mill's sack | The container's `spot` in the json |
| `places` | Every way in and out, the boss's place, each captive, guard post, patrol turning point and where the roads meet has open ground within 1 m | Nothing | The village's `places` and `posts` |
| `platforms` | No floor is raised a step of 0.1 to 0.6 m that no walker climbs | The chapel's altar step, 0.16 m: now 0.08 m (`forge/house.py` `ALTAR_STEP`) | The forge |
| `level` | Where the land rises and falls (`Relief`), every building, every length of wall and every bridge stands on level ground | Four lengths of the mayor's yard wall, caught by the foot of the castle's hill | The hill's `outline` and `bank` in `tools/lay_out_world.py` |
| `indoors` | A place that is to be inside a building is inside one (a band's leader sits in the main house of his hold) | Nothing | The hold's `<id>_house` place |

**The wider map against the rules** (2026-12-07). Grown to the whole of
[world-redesign.md](world-redesign.md), 72 buildings and 265 things to search, Dunmere broke nine
on its first standing and breaks none now. `places` also holds where the roads leave the map, each
hold's leader's place and way in, the castle's gate, ward and garrison posts. What broke, and the
rule each became:

| What broke | Rule | Where it was put right |
|---|---|---|
| The castle chapel's door faced the ward wall a stride off | `ways_in` | Its `faces` in `tools/lay_out_world.py` |
| The abbey church's altar and its first bench closed the way up the nave | `rooms`, `searchable` | `forge/house.py` `_church`: a long church keeps room to walk round its altar |
| A hut set askew to the grid was entered only by a squeeze | `squeezes` | Its `faces`: a small building is set square to the compass |
| A herb patch of the old village lay in the castle's ditch | `searchable` | Moved in `tools/lay_out_world.py` (`moved`) |
| The windmill's zone was centred in its mound | `places` | A zone's middle is ground a man can stand on |
| Men stood at the outpost's bridge, which crossed its ditch 22 degrees off north: the walk grid is square, and its edges caught them | `bridges` (new) | The road's points in `tools/lay_out_world.py`: a road meets a ditch running north, south, east or west |
| Parties stood for minutes in huts set askew (the hermit's cell, the kiln's shed) | none: a plan's rule | A small building's `faces` is due north, south, east or west of it |
| Two new buildings stood within a stride of each other in three yards; a kennel stood in a ride | `VillagePlan.crowded`, `in_the_road` (the tests hold Dunmere to them) | Their places in `tools/lay_out_world.py` |

Rules a map's works keep as it is laid out (`VillagePlan`, with no check needed):

- **A wall is a line** (`walls`: a castle's curtain, a stockade, a yard's or precinct's wall, a
  quarry's face, spoil). Its forged lengths are laid end to end in the longest pieces that fit
  (`WALLS`, `wall_lengths`), and it is broken wherever a road crosses it or a building stands in
  it: a gate is a road through a wall, with a gatehouse astride it or without.
- **A ditch is a stream with no water** (`ditches`). Nobody enters it; every road that crosses it
  is carried over by a bridge (`bridges`).
- **No tree stands in a yard, a ward or a camp** (a zone's `glade`), by a wall or by a ditch.
- **The ground men walk is the plan's `bounds`** (`edges` in its file). The grid is square; what
  of it lies beyond the bounds is forest on the tile grid, shut on the walk grid, and walled off.
- **Nobody walks his rounds through a hold, the castle or the abbey** (a zone's `patrol: false`).
- **The land has levels** (`relief` in the file, `Relief`; the user, 2026-12-07: "the castle
  should be on a hill with a ditch around it. The quarry should be in the ground"). A plan names
  mounds (level on top, falling to the ground over a bank), pits (level at a depth, their sides
  a cliff) and ramps (a graded way between the ground at two points). `Relief` keeps them as a
  lattice of heights a metre apart, 30 m past the map's edge each way. The ground's mesh
  (`WorldGround._add_land`), the height field men stand on (`_add_height_field`) and
  `Relief.height_at` all read that one lattice, and each square of it is split corner to corner
  the way the engine's height field splits it, so what is seen, what is stood on and where things
  are put agree. What follows from it:
  - everything is stood at the height of the ground under its middle: buildings, walls, props,
    trees, plants, ditches, containers, men, you (`RaidScene.ground`);
  - a building, a wall and a bridge need level ground (`MapRules.level`), so a hill has a level
    top big enough for all that stands on it. A castle's ditch is cut into its hill's top;
  - every road is bedded: level across its width at the height of the land under its middle, so a
    road along a hillside does not lean (`Relief._bed`);
  - the walk grid is probed at the height of each cell's own ground, the ground itself is never a
    thing in the way, and a slope steeper than `Relief.STEEP` (a pit's side) is shut
    (`VillageDress.walk_grid`). On the tile grid a pit's floor is bare earth and its sides rock;
  - sight and hearing are still worked out flat, on the tile grid.

Three faults the wider map showed were in the game, not the map, and were put right there:

- **A door opens away from whoever throws it open** (`DoorSwing.use(away)`, `Door.use(from)`).
  Doors were hung to open inward, onto the men inside: a party that had looted a house stood
  against its own door for the rest of the raid.
- **A party that cannot find its way home gets there unseen** (`LeaveObjective.LOST_AFTER`): four
  goals given up running with no player within 60 m. With one way home, a party standing lost was
  never followed by another.
- **A sound does not come round to a place walled off** (`Hearing.heard_from`): a way round that
  never arrives is no way round, and the sound comes through the wall.

Rules kept as a map is built, for every map, with no check needed:

- **Things to search settle** off whatever really stands where the map put them, 0.9 m from each
  other, and clear of every doorway by a body's width (`ContainerSpots`, `TileWorld.settle_containers`).
- **Nobody is set down where no man can stand**: a party's men are stood on the open ground
  nearest their places, and again once the walk grid is drawn (`RaiderWays.open_near`, `Raider.reseat`).
- **A doorway is a way through** whatever stands beside it, and a door's open leaf is a thing to
  walk round where it stands (`VillageDress.walk_grid`, `true_doors`).

What the forge must keep for the rules to pass (a body is 0.68 m across and cannot step up 0.1 m):
floors within 0.1 m of the ground outside; a door 1 m wide or more; 0.8 m or more between a
wall and what stands along it wherever a man must pass, and never furniture within a stride of
the inside of a door; nothing standing in a doorway.

**Building another map**: lay it out as a village (`data/villages/<id>.json`, read by
`VillagePlan`) and name it in `MapDb.MAPS` with `"village"`; `sh tools/test.sh map_rules` holds
its plan to the rules a plan alone can be held to (ways in, rooms, places and containers against
the walls as the plan draws them: add the map to
`when_dunmere_is_laid_out_then_its_plan_keeps_the_rules_a_plan_can_be_held_to`); then
`sh tools/check_map.sh <id>` holds the stood-up map, furniture and all, to all six, and
`--hunt=45 --trace` shows where men still stick.
Measured over 1800 frames with `--still --hunt=45` (stuck stretches of those walked; the watch
was made stricter along the way, so the "before" figures are on a looser rule, by which the
half-finished work already stood at 3 of 291 behind the hall):

| Where you stand | Before | After |
|---|---|---|
| A raid left alone, 900 frames | 23 of 180 | 0 or 1 of 160 |
| In the yard behind the Reeve's Hall (`--at=28,-46`) | 85 of 353 | 3 of 286 |
| Inside the hall (`--at=28,-37`) | 114 of 381, nobody reached you | 11 to 16 of 280, four or five reached you |
| In the burnt stables (`--at=40,-21`) | 80 of 349 | 12 to 26 of 250 |

**Blocking** (`systems/raid/combat/`: `BlockRules`, `BreathRules`, `ShieldRules`, `ShoveRules`): a blocked blow lands like a hit, as in
Vermintide: you are shoved back and stunned for about half a second (longer for a heavy or a
heavier weapon, shorter if your own weapon is heavy enough to brace with). **Breath**: a swing
costs the swinger breath by his weapon's stamina figure (ItemDb "stam"), a heavy 1.65 times it and a
light three quarters; enemies pay it too. A blocked blow takes breath from the blocker: 12 for a
light, 26 for a heavy (an elite's every blow counts as one), times the attacker's weapon weight
against an arming sword's (0.6 to 2.5), times how well the blocker's weapon guards (ItemDb
"guard"), times the side it comes from (`BlockRules.side_of`, decided 2026-12-01): on your guard
half from the quarter before you (45 degrees either side of where you face), the whole from
either flank, double from the quarter behind; on an enemy's the whole from his front and flanks
and double from behind, his breath being tuned as his guard's while he faces his man. A guard
without the breath for a blow is beaten down: no breath, staggering 0.9 s with the guard gone.
Yours still stops that blow; half of it gets through an enemy's (`BlockRules.through_beaten`).
A guard held through a blow of your own comes up as the blow is spent. **Shoves** (RMB+LMB, or an
enemy's answer to a long-held guard) weigh the shover against the man shoved, body and kit: much lighter, he is
knocked down (on his back, then up again: he cannot swing or guard meanwhile); about as heavy,
knocked back and staggered; heavier, a step at most; much heavier, unmoved. A raised guard braces
him one step less but costs him breath, 25 times the weight ratio (15 to 40; the push costs you 18);
with none left the guard is knocked aside and his breath is broken.

**Shields** (decided 2026-11-26): a slot of their own beside the weapon (`Loadout.SLOTS` "shield"), used only
with a one-handed weapon (`Loadout.shield_in_use`; the kit never lets a shield and a two-handed weapon go together, `Loadout.why_not_equip`). A
shield takes the blows instead of the weapon (`ShieldRules.guard_of`) and opens the parry window
(`ShieldRules.parry_window`, 0.2 s bare). Small shields parry, big ones block: a buckler ×0.6 breath and
0.35 s; a round shield ×0.45 and 0.28 s; a kite ×0.38 and 0.24 s, and it covers the left flank
as it does the front (`BlockRules.side_of`); a heater ×0.35 and 0.25 s. The three big ones even hold a flared heavy,
which breaks any other guard, for 2.5 heavies' breath (`CRUSH_ON_SHIELD`). Each blow stopped wears
the shield; worn through, it splits (`Fighter.on_shield_split`). Osric mends them (`Mending.STUFF`)
and sells them; bodies, racks and armouries hold them. Enemies with one guard 0.2 more often and
parry more, by the window it adds; a gang's are in its colour, the Host's in its red with a pale
band, the Order's white with a red cross (`ShieldModel`). In first person it rides low on the left
and comes up before you when you guard, placed by its grip so the hand on its bar is in view behind
the board (`ViewMoves.shield`), the weapon cocked beside it. No bows
or crossbows: the browser's ranged fighting was too strong (decided 2026-11-26).

**Weapons** (decided 2026-11-26): the browser's melee weapons, twenty in all. Each moveset (`Weapons.ALL`)
serves a family: sword, axe, spear, greatsword, knife (rusty knife, seax, rondel dagger), mace
(cudgel, flanged mace, war hammer), staff (quarterstaff), polearm (billhook, poleaxe, halberd) and
estoc; the item's numbers scale its moveset (`WeaponStats`, the same for you and the enemy) and its `model` is what you see in
your hand. A blow cuts, pierces or crushes (ItemDb "type") and ignores part of the armour (ItemDb
"pen"), as `BlowRules` says: a light cut glances off mail and plate, a point or a mace does not,
mail does little against a mace, and a rondel or a war hammer opens plate. An enemy fights with the
weapon in his kit: it sets his model, and his reach, harm and pace are the weapon's, by the rule that
makes yours (`WeaponStats`); one-handed men carry one-handed weapons,
halberdiers and knights two-handed ones. The gangs and sides carry what suits them: knives for the
knifemen and the Crows, clubs and hammers for the brutes and the rabble, maces and hammers for the
Host (and poleaxes for its halberdiers), maces for the Order.

**Turning in a swing** (decided 2026-11-26, `SwingPace.turn_rate`): a blow carries you round with it.
In a heavy you turn at most about 1 rad/s while it falls (2.5 winding up, 3 recovering); in a light
4.5 while it falls (8 winding up, 7 recovering); a weapon reaching past 2.2 m turns slower in
proportion, so a spear swung round no longer sweeps a wide arc. At rest you turn freely. **No
friendly fire** (`Fighter.spares`): your blows pass through the men of a side that lets you be
(friendly or sworn), and theirs through you, as through your own side.

**Footwork in a swing:** a blow plants your feet (`SwingPace.footwork`): 45% of your walk in a light,
25% in a heavy, 65% while you recover, less with a heavier weapon, and half that again backing
away, so nobody fights walking backwards. **Arms:** a bad right arm makes your blows a fifth
slower, a bad left arm your guard 0.15 s slower to come up; each bad arm weakens your blows and
lengthens your recovery by 15% and makes blocking cost more. Legs slow you; the head or chest
lost is death. When your guard gives way (out of breath, smashed or shoved aside) the camera
lurches as it does for a heavy on the guard.

**Breath is shallow** (decided 2026-11-26): a bar of 50 (enemies 12.5 for a levy to 60 for a
knight) that fills from empty in about four seconds at rest, slower with the guard up, a heavy load
or hunger. Swings, blocks and shoves cost what they did against a bar of 100, so each takes twice
the share; running, jumping and dodging cost half, so moving feels the same. It waits 0.7 s after a
swing or a push, 1.5 s after a blow or shove taken on the guard (a guard under steady blows gets
nothing back), and 2.5 s after the guard is broken.

**3D side:** `game/raid/warband_bridge.gd` gives parties bodies (Raiders in faction sashes),
walks them in formation along planned routes, turns the party on you when one is sure of you, reports
positions, fights and deaths back, and turns the dead into bodies to search. `bridge/brawls.gd` plays out
fights between hostile parties within 70 m of you: each fighter turns on the nearest enemy of the
other party, and anyone you strike turns on you.

**Next steps:** tune how often parties clash (the green, where looters and patrols meet, can turn
bloody fast); feints and yielding from the browser version; the Ash cultists.

## 4. Party System (co-op): `systems/party/`

Single player, with optional drop-in co-op on the host's session (decided 2026-11-26).

| File | What it does |
|---|---|
| `party.gd` | The session: the host and up to three guests, joining at camp or dropping in mid-raid at the host's way in, leaving, who is still up, how much harder the raid gets |
| `party_member.gd` | One player in the session |
| `party_wire.gd` | The messages between machines, as JSON, with every field checked and clamped (objects and lists of them too, items and grids as this game knows them); anything unknown is refused |
| `coop_lobby.gd` | The host's side of the session apart from the network: hello, welcome or refused, the roster, a guest gone (each handler returns what to send) |
| `raid_snapshot.gd` | A raid as the host sends it to a guest (map, way in, clock, every container and what it holds, captives, roads, held ways out), and the guest's RaidState built from it |

**Who owns what** (decided 2026-11-28, `docs/coop.md`): the host's machine owns the raid (map,
loot, director, every enemy's mind); each player owns their own body, swing, guard and kit, and
keeps what they carry; the campaign that moves on is the host's, and no night passes for a guest.

**The enemy grows with the party** (decided 2026-11-28, `systems/director/party_scale.gd`,
`PartyScale`): each extra player is a full share, a solo raid's men and elites again, and it all
comes as bigger parties, never more of them. Every party the director adds, whoever sends it, takes
its whole make-up again for each extra player, up to 12 men (a titled leader stays the only one of
his name: his place in the copy is a plain man of his kind). Four may fight at once for each player
up (`StrategyBook.roles_in_order`'s `most`). A guest who drops in raises the party's size, and a
party of reinforcements comes in by a road 15 to 30 s later. The campaign keeps a solo pace: an
unnamed death weighs 1/players (`"share"` in the chronicle) in the gangs' renown and the Host's
notice, and the Host's witnesses count their share. Over 40 raids in Dunmere on day 4, each player
meets 12.4 men (1.5 elite) at the start and 17 arriving, whatever the party's size.

**The network** (`game/net/`): `net.gd` (autoload Net) is ENet, host or join by address and port
(24565), every message `PartyWire` JSON, compressed: one RPC for what must arrive, one for the
streams. A guest's messages for a raid still being built wait for it (`Net.catch_up`).
`raid_sync.gd` (`RaidSync`, its parts in `sync/`: players, men, blows, containers, and `wire_men.gd`, the men and avatars as the wire carries them) keeps a raid in step: on the host it sends the raid, every man's pose
15 times a second, deaths, cries, blows, the director's news, the clock and the containers, and
gives each guest a body (an avatar) that the enemy hunts, reads and strikes; on a guest the host's
men are puppets (`Raider.puppet`: moved and posed from the wire, with no mind here), and a blow on
one goes to the host's man (`hit`), a man's blow on a guest's avatar to that guest (`struck`), who
answers with how their guard took it. Containers have one searcher at a time; a guest asks the host
and sends back what is left. The bridge hunts every player (`WarbandBridge.players`, the nearest
minded), and credits each kill to whoever struck it. A host out first waits for the party. Fallen
bodies lie the same everywhere: the host's fallen man is the one that counts, his bones sent while he
falls and once when it lies still (`Raider.corpse_pose`, `take_corpse`); a guest who drops in finds
the bodies already lying where they fell (`"fallen"` in the raid).

**Next steps:** a guest's own trader sales from a raid; the
host following a guest's view while waiting; the director's parties that arrive near a guest.

## 5. Player UI System: `ui/`

**The loading screen** (`LoadingScreen`, `RaidLoading`; the user, 2026-12-07: "add a load screen
into the game when going into raid so we can preload all of the resources required and sync the
networked players"). From the moment you choose to go up until the raid begins you look at the
place's name, a bar and what is being done. The raid is built behind it a step at a time
(`RaidScene._build`): every sound, weapon shape and worn piece is read from the disk (`WarmUp`),
the world is raised, the walk grid is drawn from it, and only then are you and everyone else stood
in it; in a party it then waits for the others ([coop.md](coop.md)). Nothing moves until it begins
(`RaidScene.started`, `Raider.hold_all`). The three seconds the walk grid takes used to fall just
after you had come up; they are behind the screen now. Building Dunmere takes about 11 s in all.

Colour drives interaction (see `palette.gd`):

| Colour | Means |
|---|---|
| Green | You can: an open exit, a ready quest, enough of something |
| Amber | You can, at a cost or with care: a toll, a low meter, an unsearched container |
| Red | You can't, or danger: a closed exit, a hostile enemy, empty |
| Gold | The story wants this: quest items, rewards, bosses |
| Blue | Locked or cold: needs a key; a captive |

Factions and traders each have their own colour, used on cards, enemy sashes and messages.

| File | What it does |
|---|---|
| `menu/main_menu.gd` | Where the game opens (`scenes/menu.tscn`): Continue when a campaign is saved, New game (asking first over one), Quit; the cellar's embers and sound behind it |
| `menu/pause_menu.gd`, `menu/settings_screen.gd` | Esc in the camp and a raid (a raid alone stops meanwhile); the settings in four pages (sound, mouse and view, keys, display), in effect at once and saved on closing. The rules are `systems/settings/game_settings.gd` (`GameSettings`: defaults, ranges, every value read back checked, binding a key that another action had swaps them); `game/options.gd` puts them into effect: the Music bus (lute, drum, stings), the effects buses, the window, the keys (`Controls.use_keys`) |
| `palette.gd` | Every colour, by meaning |
| `icons.gd` | Vector icons drawn in code, for icon-led quests and prompts |
| `ui_kit.gd` | Panels, labels, buttons, meters and pips; `UiKit.Modal` (a dimmed screen with a panel in its middle, dims named in `Palette`); `UiKit.outlined` (text with an outline) |
| `item_art.gd` | How an item tile is drawn: its picture, a short name in the corner, category tint, value-tier underline, quest star, found-in-raid dot, wear bar |
| `item_tile.gd` | One item drawn as a tile with its tooltip, for lists (barters, relics, mending, makings) |
| `grid_view.gd`, `slot_view.gd` | Grids and equipment slots with drag and drop (green where it fits, red where it doesn't) |
| `camp/*.gd` | The camp: the top bar (`camp_bar.gd`), the tab row (`camp_tabs.gd`), kit and stash, the item menu (`item_menu.gd`), overlays (`camp_overlays.gd`), the traders talking (`quest_talk.gd`), and tabs named for what you do: Today (the road south, the next step, what is ready, what to bring back), Market, Quests, Build (the cart and the works), Chronicle, You, Go up |
| `camp/conversation.gd`, `camp/trader_face.gd` | A trader talking to you: face, name, lines typing out with their murmur; every face on screen comes from `TraderFace` |
| `camp/services/*.gd` | What a trader does besides barter, one panel each: tending, the church, mending, retraining |
| `raid/raid_hud.gd` | The raid HUD: clock, compass, exits list (O), prompts, the body diagram, meters, messages, the enemy under the crosshair, the parchment map (M) |
| `raid/inventory_screen.gd` | The Tarkov-style screen (Tab, or searching): you (body and equipment) on the left, your belt, pack and pouch in the middle, the chest or body on the right; a body shows everything he wore (`gear_slot_view.gd`) |
| `item_pictures.gd` | Every item's picture, drawn in code as the browser version drew it |
| `body_figure.gd`, `body_panel.gd` | The seven-part body figure, coloured by health, with bleeds and breaks marked |

In the world: a small yellow glow over anything with something left to take (`ContainerProp`: fainter
once searched, pulsing if a quest wants something in it, blue if it is locked, gone when empty; a body the
same as a chest), and exit
lanterns and rings (green, amber, red). Nothing floats over an enemy: the pip that showed what he knew
(white, amber, red, green) was taken out on 2026-12-01 ("small yellow glow above items that can be looted
but remove the glow above the enemy"), on the host, on a guest and out of the pose sent between them.

**Next steps:** tooltips that compare gear; prompts that name the keys as bound; sounds tied to the colours'
meanings (a chime for gold, a horn for red).

## Sound: `game/audio/`

Most of it as the browser version made it (its audio.js): built from oscillators and filtered
noise. Footfalls, blows, cloth, coin and creaks are recorded (Kenney's CC0 Impact Sounds and
RPG Audio, `assets/kenney/`), each brought level with the rest by a gain in `SoundBook.recorded`.
Enemy footfalls carry 45 m, louder than your own, panned at full strength and dulled when behind
you. Footfalls play dry (no reverb) through a low-pass, about two a second at a walk.

Where you hear a sound from (`systems/raid/hearing.gd`): with nothing between, from where it is;
with a wall between, round by the way a man would walk, from the gap it comes through and as loud
as that way is long; if the way round is much longer than the wall is thick, muffled through the
wall. Trees and bushes hide a man but do not hush him. The further behind your head a sound is, the
duller (a low-pass graded from your side to straight behind): that is what tells behind from in
front. Muffled sounds go through filtered buses made as needed. A party arriving is heard from its
road: a horn for the Host and the Order, shouting and laughter for bandits.

Men's voices are recorded too (`SoundBook.ACTORS`): John Carroll's Warrior Voice Pack, one actor
who speaks, and HaelDB's yells, four men who only cry out. Each of the eight men cries out (effort,
hurt, pain, death) in his own voice, and speaks (alarms, taunts, "huh?", grumbling, laughter) in
the words of the actor who speaks, played at his own pitch so the one actor makes several men.
Only a cough, a sniff and a whistle are still made.

| File | What it does |
|---|---|
| `synth.gd` | The raw stuff: filtered noise bursts, sliding tones, struck metal, rounded notes, plucked strings |
| `voice.gd` | A made voice: a buzz and breath through three mouth resonances. Now only a man's cough, sniff and whistle, and a far-off wolf's howl |
| `wav_file.gd` | Reads a WAV as a pack shipped it, for `tools/bake_voices.gd`, which bakes the voice lines the game uses into small mono copies in `assets/voices/` |
| `sound_book.gd` | Every sound the game makes: the made ones and how many variants (`tools/bake_sounds.gd` renders them to `assets/sounds/`), and the recorded ones and their files |
| `sound_recipes.gd` | How each made sound is built from Synth's noise, tones and rings, one small function a family |
| `sounds.gd` | Plays them: placed in the world, dulled through walls, a stone room's echo under a roof; footfalls by the ground underfoot; each man his own voice |
| `ambience.gd` | The standing sound of a place: gusting wind, fire, water, birds, owl and crickets at dusk, creaking timbers, the drone and tabor of a fight (yours only: a man near set on you, or a blow just taken), the cellar's lute |

After changing `sound_book.gd` or `sound_recipes.gd`, rebake: `godot --headless --path . -s res://tools/bake_sounds.gd`
(about 15 s), and `tools/bake_voices.gd` if `ACTORS` changed (it needs the packs in
`assets/voices_src/`). Tests check every sound is baked, heard and unclipped, and that every man
has a line for every cry.

## The campaign: `systems/campaign/`

`campaign.gd` holds everything between raids: the day, silver, the stash, your kit, the
survivors, the larder, the traders, quests and factions. Its parts: `RaidAftermath` (what a raid's
result does to the campaign), `NightPasses` (feeding the cellar and what the night brings),
`WoundCare` (wounds carried home, mended overnight or by Brother Anselm) and `CampaignSave`
(to and from the save).
`run_mode.gd` (`RunMode`) is how hard the campaign is, chosen when it begins: softcore (fall and lose your
kit, wake whole) or hardcore (one life; the Order's ransom is not a fall; closing the game in the ruins
is: `Campaign.going_up` saves the campaign as in the ruins, and `left_in_the_ruins` finds it on
loading). A fallen hardcore run (`Campaign.fallen`, `is_over`) is a memorial on the main menu
(`RunMode.epitaph`).
`journey.gd` is the goal: provisions for every mouth for ten days on the road, a cart built in
three stages, and a route past the Host's pickets.
`camp_works.gd` is the cellar's works and what can be made at them; `mending.gd` is Osric
mending armour at his bench. `item_actions.gd` (`ItemActions`) is what the right-click menu offers for an item and does (equip, carry, stash, larder, whetstone, sell); `Campaign.can_afford(cost)` says what a price lacks, "" if it can be paid.
`agenda.gd` (`CampAgenda`) gathers what to do: the guided path's next step, what is ready now,
what is nearly ready and what it lacks, and what to bring back from the ruins. `chronicle.gd` is
what the camp hears of the world, dated and told by whoever would hear it. The cart's stages open
the deeper maps (MapDb `"opens_with_cart"`).

**Each night:** everyone eats a portion; three hungry nights and someone leaves. The traders
restock, new contracts come, the factions move, and something happens in the night.

The raid's log is written in plain English (`systems/director/wording.gd`): parties are named as
in a sentence ("the Hill Bandits"), say what they are looking for ("medicine", "arms and iron"),
and chests say where they are ("a sack in a cottage", "a tool chest at the Smithy").

`game/game_state.gd` (the `Game` autoload) carries the campaign and the party between scenes,
starts and finishes raids, and saves to `user://ashen_march.json`.
