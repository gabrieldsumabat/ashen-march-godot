# The world redesign (started 2026-12-06)

An initial design for remaking Dunmere into the game's one map: four bandit holds that raid it, the
Duke pressing down from his castle, the church war moved to the abbey, and bigger hauls for longer
raids. Marks as in [README.md](README.md): **Decided** is the user's word, **Proposed** is a
suggestion to confirm, **Open** is a question for the user.

The map it is drawn on is [docs/world-map-draft.html](world-map-draft.html), made by
`tools/world_map_draft.py` (the live draft is the "Dunmere world draft" artifact). Distances below
are measured on that draft.

## The map

- **Decided: one map.** "There will be only one map that the player will play on. This map will
  represent the player out each day and where they can go." St Osyth's Abbey and the castle are
  places on it, no longer maps of their own.
- **Decided: one way out.** The old exits (the south ford, the charcoal trail, the mill road, the
  ferry, the undercroft tunnel, the drovers' gate, the mill race) are removed. The alehouse cellar,
  in the middle of the village, is the only extract, every raid. Nobody chases you down to it.
- **Decided:** no empty ground. Everything stands near the centre, about the same walk from the
  green; no empty fields, no river.
- **Decided:** the village keeps its 25 buildings as they are; the new places stand round it.
- **Proposed:** the map is about 300 × 262 m. Most places stand 95–135 m from the green, about half
  a minute's walk.

## The four bandit holds

> "The bandit types are now types of parties that can be produced by the bands that hold each of
> the four locations." (the user)

- **Decided: four holds:** Rock Woods, the Forest Camp, the Fortified Outpost and the Refugee Camp.
- **Decided:** each is held by a bandit leader. His camp gives him a base income every 10 minutes,
  which pays for parties sent out to raid the land round it.
- **Decided:** the six gang styles of today (brutes, knifemen, deserters, rabble, crows, fenmen)
  stop being gangs. They become **party types** a hold can send out.

### Where they are

| Hold | Where | From the castle gate | What it is |
|---|---|---|---|
| Rock Woods | north-west: the old quarry, below Rook Wood | about 155 m | a cave in the quarry face the band hides in, sheds and spoil heaps, one way in |
| The Forest Camp | east wood, just above the heath road | about 65 m | lean-tos under the trees, no wall |
| The Fortified Outpost | south-west corner, below the west road | about 195 m | a palisade with corner towers, a ditch, a watchtower |
| The Refugee Camp | south, below the village | about 165 m | tents and carts where refugees once camped; bandits only now |

- **Decided:** Rock Woods is a quarry cave the bandits hide in, to make it unlike the other three.
- **Decided:** the Refugee Camp is only bandits: no refugees left in it.
- **Decided (2026-12-06):** the Forest Camp moved 20 m further south, down toward the heath road.
  It is still the hold nearest the castle (about 65 m from the gate, beside it now rather than
  above), so it will feel the Duke's patrols first. Being near the castle does not make its loot
  better: the loot rule leaves the holds out.

### What each hold sends out

- **Decided (2026-12-06):** the fenmen keep their name, fen or no fen.
- **Decided (2026-12-06):** for now the parties stay as they are today: the same party types and the
  same flow (a bank buys a party, the party loots, what it brings home grows the bank). The party
  systems are to be reworked from scratch later, so nothing here pins down which hold sends what.

### Money

Each hold has a **bank**, as each gang has now (`GangBank`), and spends it the same way: the best
party it can afford with a third of its bank, the lieutenant when it is down to two parties, the
leader himself at its last.

- **Decided:** the camp pays its leader a base income every 10 minutes.
- **Proposed:** the 10 minutes are raid time. In a 30-minute raid each hold's bank gains its income
  at the start and at 10 and 20 minutes in: three times a raid. Between raids, banks change as now
  (upkeep each night).
- **Decided for now (2026-12-06): what each hold earns,** the first guesses, to be tuned during
  implementation by raid logs:

  | Hold | Income each 10 minutes | Roughly |
  |---|---|---|
  | Rock Woods | 400 | two cheap parties |
  | The Forest Camp | 300 | one and a half |
  | The Fortified Outpost | 500 | one good deserters' party |
  | The Refugee Camp | 200 | one rabble party |

- **Proposed:** a party that comes home **walks back to its hold**. With the old exits gone there is
  nowhere else to go, and a party making for home with full sacks is something you can cut off on
  the road. What it brings home counts as now: twice its haul, and the men's price back.
- **Proposed:** a hold's **hoard** (the gold diamond on the map) is part of its bank, kept in the
  camp. Robbing it takes that silver from the bank, so raiding a hold weakens what it can send out.
- **Proposed:** killing a hold's leader breaks the band. The hold stands empty (lootable) for a day
  or two, then a new band moves in, poor, as a new gang does now.

### Black Tom and the Reeve's Hall

- **Decided (2026-12-06):** the Reeve's Hall stays, and Black Tom stays in it: the bandits in the
  town, and a quest boss.
- **Decided:** once you kill him the first time, he is gone for good.
- **Decided:** after that, each new raid has an even chance (50%) of a new bandit boss, a random one,
  holding the hall for you to challenge.
- **Proposed:** the new boss and his guard are drawn like Black Tom's: a boss of the bandits' kinds
  with a few men in the hall, his own name each time, and the hall's strongroom as his prize.

### What the bandits are for

> "The bandits are intended to contest the player for loot." (the user)

- **Proposed:** parties go for the same places you do, take what they find, and carry it home;
  every party out is loot you won't get unless you get there first or take it off them.
- **Proposed:** bandit parties fight each other and the Duke's men by today's rules (`BanditNerve`):
  by chance, by the odds, by what they carry.

## The Duke

> "The Duke holds the Castle and sends patrols down from the castle to control the bandit
> population. … the Duke's troops act as ever increasing pressure to activities." (the user)

- **Decided (2026-12-06):** the castle is renamed from the draft's Rookhill to **Aldric's Hold**,
  the name the game already gives its castle.
- **Decided:** the Duke holds Aldric's Hold, a small enclosure castle on the
  hill north of the village. The castle's design is on the map page: keep, upper ward, rock-cut
  ditch, lower ward, twin-towered gatehouse, postern.
- **Decided:** his patrols come down from the castle, not in by the roads.
- **Decided:** they keep the bandits down, and they press harder the longer things go on.
- **Decided (2026-12-06):** the pressure starts fresh each raid; nothing carries over from day to
  day, for now.
- **Proposed: how the pressure rises.** The Duke's budget (`HostBudget`) grows on the same
  10-minute tick as the holds' income, and faster the more is going on: each fight his men hear, and
  each of his parties beaten, adds to it (beaten parties already do, half their cost). Early in a
  raid a patrol is a few men on the castle road; late in a long raid his waves sweep the village.
- **Proposed: where patrols go.** To wherever bandits were last seen or heard, then the loot places
  nearest the castle, then out toward the holds. A patrol that finds a hold attacks it.
- **Proposed:** his patrols are hostile to you as to the bandits, as now.
- **Proposed:** the castle keeps a garrison that stays at home: the gatehouse guard, the inner gate,
  the tower stair.

## Loot by distance from the castle

> "Loot closer to the castle should be better and loot further from the castle should be worse."
> (the user)

- **Decided:** loot quality falls off with distance from the castle.
- **Decided (2026-12-06):** the rule is for the places that are not the bandits'. A hold's loot is
  its own: its hoard, its stores and what its parties bring home, whatever its distance from the
  castle.
- **Decided:** the mayor's house moved up the old road to just under the castle (about 58 m from
  the gate), to stand among the rich places: the Duke's man in Dunmere lives close to his lord.
- **Proposed:** quality is one number worked out from each container's distance to the castle gate:
  rich within 80 m, falling off evenly to poor at 200 m and beyond. Each container's own table
  (a chest, a sack, a body) stays; the number shifts it toward its better or worse rolls.
- **Proposed bands** on the draft:

  | Band | From the gate | Places |
  |---|---|---|
  | Rich | under 80 m | the castle, the Reeve's Hall, the mayor's house, the sheepfold, the green |
  | Good | 80–120 m | the smithy, the church, the alehouse over your cellar, the waylaid wagons, the hermit's cell, the mill, the abbey |
  | Fair | 120–160 m | the lime kiln, the forester's lodge, the inn, the windmill, the farm, the west bar |
  | Poor | over 160 m | the charcoal burners |

  The four holds are left out of the bands.

- **Note:** this makes the richest ground the Duke's own: going for the best loot means going toward
  the castle and its patrols. Robbing a hold is a different bet: what it holds depends on how well
  its band is doing, not on where it stands.

## The abbey: the Order and the Mamluks

> "The Abbey is where the Order and Mamluks will fight instead of the town. We will redo their quest
> chain later." (the user)

- **Decided:** the Order of the White Hart and the Sultan's men fight over St Osyth's Abbey, not the
  village church.
- **Decided:** their quest chain is redone later.
- **Decided (2026-12-06):** the abbey's gate is in its west wall, facing the village, opening onto
  the street's end by the bridge.
- **Proposed:** the church war's rules stay (`ChurchWar`, `FactionDb.church_war`); only its ground
  moves to the abbey. They come in by the heath road, past the abbey's gate.
- **Proposed:** the village church becomes an ordinary loot place.

## Carrying more, staying longer

> "We are going to increase the size of the bags significantly and the player's carrying capacity
> to help encourage longer raids." (the user)

- **Decided:** much bigger bags, and more weight carried before you slow.
- **Decided (2026-12-06): 50 kg** carried before your load slows you (`Burden.FREE_KG`, 10 kg
  today). The Packhorse talent and the Might stat keep adding on top.
- **Decided (2026-12-06): every raid is 30 minutes** (Dunmere's is 18 today).
- **Proposed: bags about doubled in room:**

  | Bag | Today | Proposed |
  |---|---|---|
  | Grain Sack | 3×3 (9) | 4×4 (16) |
  | Satchel | 4×4 (16) | 5×6 (30) |
  | Rucksack | 5×5 (25) | 7×7 (49) |
  | Pack Frame | 6×6 (36) | 8×9 (72) |
  | Belts | 3×1 to 5×2 | one row more each |

- **Proposed:** past 50 kg you slow as now: each 45 kg more takes your pace (`KG_PER_PACE`), down to
  the slowest. A fight still feels every kilo (`FIGHT_KG`).
- **Proposed:** bandit parties' sacks (`FactionDb` "carry") grow by the same share, so they can still
  out-carry you as a group, and their "sacks half full, go home" rule still means something.
- **Proposed:** the stash at the cellar grows too, or the bigger hauls have nowhere to go.

## The cart and the way out

- **Decided (2026-12-06):** the cart stays: building it is still how you get away.
- **Decided:** its parts are quest items in the places of the map. To get them you have to break
  into those places: the holds, the castle, the abbey and the rest.
- **Decided:** once the cart is ready, a final mission (to be made later) is played.
- **Decided for now (2026-12-06), until the user's deeper pass:** a part for each kind of place, so
  building the cart takes you everywhere once:

  | Part | Where |
  |---|---|
  | the axle | Rock Woods' sheds |
  | the wheels | the Fortified Outpost |
  | the frame | the abbey's barn |
  | the iron fittings | the castle smithy |

## What it touches in the code (rough)

| Area | Change |
|---|---|
| `MapDb`, `data/villages/` | one map; the cellar the only exit; the abbey and castle maps folded in |
| `VillagePlan`, the forge | the new places, the castle, the holds, built in the world |
| `GangStyles`, `Gangs`, `Gang` | styles become party types; gangs become holds with a place and a leader |
| `GangBank` | the 10-minute income; the hoard as part of the bank; parties paid out on getting home |
| `RaidGangs`, objectives | parties set out from and go home to their hold, not the map's edge |
| `HostBudget`, `RaidHost` | patrols from the castle gate; pressure rising on the tick and with noise |
| `LootTables`, `LootRoller` | quality by distance from the castle, the holds left out |
| `ChurchWar` | the fight moved to the abbey |
| `ItemDb`, `Burden`, `Campaign` | bigger bags, 50 kg before slowing, a bigger stash |
| `MapDb` "minutes" | 30 for every raid |
| the story | the cart's parts become quest items behind the map's places; the cart no longer opens new maps; a final mission once it is built |
| `RaidSetup`, the Reeve's Hall | Black Tom until he dies, then a random boss half the time |

## Open, all in one place

1. The cart parts, to be looked at again in the user's deeper pass.
