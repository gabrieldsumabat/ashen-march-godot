# Systems

How the game is put together in code, system by system, so each one can be fleshed out on its
own. The logic lives in `systems/` and never touches the scene tree; the Godot side (`game/`,
`ui/`, `scenes/`, `scripts/`) only shows it and feeds it events.

## Rules for the code (decided 2026-11-26)

- **Tests before game logic.** Every backend rule is tested headless before scenes use it.
- **Test names say the rule:** `when_<situation>_then_<outcome>`, with a comment only when the
  reason isn't obvious.
- **No generalized comments.** A class gets a short header saying what it is for; code says the rest.
- **Run the tests:** `sh tools/test.sh` (all) or `sh tools/test.sh <filter>`. A script error
  inside a test fails it, and one test compiles every script in the project.

## 1. Raid System: `systems/raid/`

The map is static; the loot is dynamic.

| File | What it does |
|---|---|
| `map_db.gd` | The maps' fixed layout: buildings, containers, exits and their rules, zones, captive spots, the boss, the director's anchors |
| `raid_setup.gd` | Builds a raid from a map and a seed: rolls every container's loot, opens one road, places captives, picks the weather and the day's event |
| `raid_state.gd` | The raid in progress: the clock and dusk, exit states, containers (one searcher at a time, locks and keys), bodies, captives, and each member's ledger |
| `raid_result.gd` | How one member's raid ended, handed to their campaign |
| `map_paths.gd` | Routes round buildings, through their doors |
| `vitals.gd`, `item_use.gd` | Hunger and thirst in a raid; eating and dressing wounds |
| `weather.gd` | The sky and the day's word from the hills, the same for everyone on a given day |

Items, shared by every system, are in `systems/items/`: `item_db.gd` (every item), `item.gd`,
`item_grid.gd` (the Tarkov grid), `loadout.gd` (slots and the secure pouch), `loot_tables.gd`
and `loot_roller.gd`.

**Exit rules:** the boss road is always open; one other road is rolled open each raid (never the
one you came in by); a toll, a key, dusk or wearing no heavy armour opens the rest.

**3D side:** `game/raid/raid_scene.gd` runs the raid; `village_builder.gd` builds the layout in
blocks; `container_prop.gd`, `exit_marker.gd` and `captive_prop.gd` are the glowing props.

**Next steps:** build St Osyth's Abbey and Aldric's Hold in 3D (their data exists); dropping items
on the ground; weight slowing you down; the limb wounds from `combat.md`.

## 2. Quest and Trader System: `systems/quests/`

| File | What it does |
|---|---|
| `trader_db.gd` | The five fixed traders and how each is unlocked |
| `trade_book.gd` | Standing (four levels from reputation and silver), prices, daily stock limits, barter, selling |
| `quest_db.gd` | The story quests |
| `quest_log.gd` | Quest state (locked, active, ready, done), progress from raid events, claiming rewards |
| `daily_contracts.gd` | Two small contracts each morning: a hunt and an errand |

**Unlocks:** Maud from the start and Ysolde on day 3 (time); Osric by rescuing him from his
smithy (rescue); Brother Anselm by paying the Order his ransom (ransom); Sergeant Brand by
killing Black Tom (boss).

**Objective kinds:** kill, kill a boss, hand over (optionally found in raid only), visit a zone,
get out alive, rescue, pay a ransom, larder portions, reach a day, build the cart. Kills and
visits count even if you die; getting out and rescues count only if you get out.

**UI:** `ui/camp/traders_tab.gd` and `ui/camp/quests_tab.gd`.

**Next steps:** more quests per trader and story beats that change the world; trader dialogue;
the camp crafting and upgrades from the browser version.

## 3. Director System: `systems/director/`

The director generates and controls the factions, in the campaign and on the map.

| File | What it does |
|---|---|
| `faction_db.gd` | Factions, their units, party templates, what their looters want, bosses and notables |
| `strategy_book.gd` | Each faction's playbook: for each party make-up (lone elite, elite-led, fodder pack, lone, beasts), the strategies it may pick and how likely each is |
| `warband.gd` | One enemy party on the map ("warband" in code, so it isn't confused with the co-op party) |
| `objectives/*.gd` | What a party does out of combat: patrol, guard, loot, hunt, leave, prowl. One small class each |
| `raid_director.gd` | Runs a raid's parties: rolls them from faction presence, steps their objectives once a second, raises alarms, brings arrivals and notables, makes everyone bolder at dusk, resolves fights between parties far from players |
| `campaign_director.gd` | Between raids: each faction's strength on each map and how much loot is left there; factions recover, bandits drift toward the richest map, the Host grows bolder, the Order arrives on day 8 |

**A strategy is an objective plus a tactic.** The objective moves the party; the tactic decides,
once it fights, each member's role (press, flank or hold), how many may attack at once, how
close you can come before it commits, and how easily it breaks.

| Tactic | Roles | Attackers | Character |
|---|---|---|---|
| line | elites press, fodder hold | 1 | drilled, steady |
| rush | everyone presses | 2 | a full rush |
| flank | one presses, two flank, the rest hold | 1 | works round you |
| skirmish | one holds, the rest flank | 1 | circles; breaks easily |

**Aggression:** timid parties never start a fight, wary ones only if you crowd them, bold ones on
sight, savage ones never break. Blood and dusk raise it.

**3D side:** `game/raid/warband_bridge.gd` gives parties bodies (Raiders in faction sashes),
walks them in formation along planned routes, engages them when one notices you, reports
positions, fights and deaths back, and turns the dead into bodies to search. `brawls.gd` plays out
fights between hostile parties within 70 m of you: each fighter turns on the nearest enemy of the
other party, and anyone you strike turns on you. Their pips go amber while they fight someone else.

**Next steps:** tune how often parties clash (the green, where looters and patrols meet, can turn
bloody fast); wolves need a body; feints and yielding from the browser version; the Ash cultists.

## 4. Party System (co-op): `systems/party/`

Single player, with optional drop-in co-op on the host's session (decided 2026-11-26).

| File | What it does |
|---|---|
| `party.gd` | The session: the host and up to three guests, joining at camp or dropping in mid-raid at the host's way in, leaving, who is still up, how much harder the raid gets |
| `party_member.gd` | One player in the session |
| `party_wire.gd` | The messages between machines, as JSON, with every field checked and clamped; anything unknown is refused |

**Who owns what:** the host's machine owns the raid (map, loot, director); each guest brings their
own kit and keeps what they carry; the campaign that moves on is the host's. The director adds a
party and extra fodder for each guest.

**Next steps:** the network transport (Godot's ENet multiplayer) carrying `PartyWire` messages;
guests' own saves; remote players as bodies in the raid. Today the demo runs a party of one
through the same code.

## 5. Player UI System: `ui/`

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
| `palette.gd` | Every colour, by meaning |
| `icons.gd` | Vector icons drawn in code, for icon-led quests and prompts |
| `ui_kit.gd` | Panels, labels, buttons, meters and pips |
| `item_art.gd` | How an item tile is drawn: category tint, value-tier border, quest star, found-in-raid dot, wear bar |
| `grid_view.gd`, `slot_view.gd` | Grids and equipment slots with drag and drop (green where it fits, red where it doesn't) |
| `camp/*.gd` | The camp: top bar, kit and stash, traders, quests, journey, choosing a raid |
| `raid/raid_hud.gd` | The raid HUD: clock, compass, exits list, prompts, meters, messages, the enemy under the crosshair |
| `raid/loot_window.gd` | Searching a container, or checking your kit (Tab) |

In the world: container pips (amber unsearched, dim searched, blue locked, gold for a quest item,
red for a body, dark when empty), exit lanterns and rings (green, amber, red), and a pip over
every enemy (white unaware, amber watching you, red fighting you, green running).

**Next steps:** a settings screen; tooltips that compare gear; sounds tied to the colours'
meanings (a chime for gold, a horn for red).

## The campaign: `systems/campaign/`

`campaign.gd` holds everything between raids: the day, silver, the stash, your kit, the
survivors, the larder and medicine chest, the traders, quests and factions, and saving.
`journey.gd` is the goal: provisions for every mouth for ten days on the road, a medicine chest,
a cart built in three stages, and a route past the Host's pickets.

**Each night:** everyone eats a portion; three hungry nights and someone leaves. The traders
restock, new contracts come, the factions move, and something happens in the night.

`game/game_state.gd` (the `Game` autoload) carries the campaign and the party between scenes,
starts and finishes raids, and saves to `user://ashen_march.json`.
