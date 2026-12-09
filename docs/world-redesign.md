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
  holding the hall for you to challenge. **Superseded 2026-12-07:** see "The second pass".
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
- **Decided:** their quest chain is redone later. **Proposed 2026-12-08:** see "The holy war".
- **Decided (2026-12-06):** the abbey's gate is in its west wall, facing the village, opening onto
  the street's end by the bridge.
- **Proposed:** the church war's rules stay (`ChurchWar`, `FactionDb.church_war`); only its ground
  moves to the abbey. They come in by the heath road, past the abbey's gate.
- **Proposed:** the village church becomes an ordinary loot place.

## Carrying more, staying longer

> "We are going to increase the size of the bags significantly and the player's carrying capacity
> to help encourage longer raids." (the user)

- **Decided:** much bigger bags, and more weight carried before you slow.
- **Decided (2026-12-07): 25 kg** carried before your load slows you (`Burden.FREE_KG`; 10 kg
  before the redesign, 50 kg for a day: "We can drop the player back to 25kg"). The Packhorse
  talent and the Might stat keep adding on top.
- **Decided (2026-12-06): every raid is 30 minutes** (Dunmere's is 18 today).
- **Proposed: bags about doubled in room:**

  | Bag | Today | Proposed |
  |---|---|---|
  | Grain Sack | 3×3 (9) | 4×4 (16) |
  | Satchel | 4×4 (16) | 5×6 (30) |
  | Rucksack | 5×5 (25) | 7×7 (49) |
  | Pack Frame | 6×6 (36) | 8×9 (72) |
  | Belts | 3×1 to 5×2 | one row more each |

- **Proposed:** past 25 kg you slow as now: each 45 kg more takes your pace (`KG_PER_PACE`), down to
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
| `ItemDb`, `Burden`, `Campaign` | bigger bags, 25 kg before slowing, a bigger stash |
| `MapDb` "minutes" | 30 for every raid |
| the story | the cart's parts become quest items behind the map's places; the cart no longer opens new maps; a final mission once it is built |
| `RaidSetup`, the Reeve's Hall | Black Tom until he dies, then a random boss half the time |

## Open, all in one place

1. The cart parts, to be looked at again in the user's deeper pass.

## As built (2026-12-07, branch `world-redesign`)

Everything above marked Decided or Proposed is in the game, built as written. This section says
where each part lives and what was chosen where the design was silent. **Status of every choice
below: Proposed**, made so the build could be played, for the user to confirm or change.

### Where it lives

| Part | Code and data |
|---|---|
| The map's layout | `data/villages/dunmere.json`, laid by `tools/lay_out_world.py` from the draft's positions (everything it lays carries `"site"`; run it again after changing it) |
| New forged pieces | `forge/works.py` (curtain wall, wall towers, palisade, yard and precinct walls, quarry face, spoil, kiln, clamp, windmill, lean-to, drawbridge, cellar hatch) and `forge/house.py` (`Keep`, `AbbeyChurch`, `Cave`) |
| Walls, ditches, bounds | `VillagePlan` (`walls`, `wall_lengths`, dry `streams`, `bounds`, zone `glade` and `patrol`), `VillageGrid`, `VillageDress`, `WorldStreams`, `WorldSolids.bounds` |
| The one map, the cellar | `MapDb` (`holds`, `castle`, `roads_in`, `church_zone`, exit rule `cellar`), `VillagePlaces`, `RaidExits` |
| The holds | `Gangs` (`HOLDS`, `at_hold`, `empty`, `tom_dead`), `Gang.hold`, `RaidGangs` (leader at home, income, hoard, `send_out`), `Warband.home` and `Warband.ground`, `LeaveObjective` |
| The Duke | `RaidHost` (garrison, the tick, fights heard, waves from the castle, errands), `HostBudget` |
| Loot by distance | `LootQuality`, `LootRoller.roll` (`quality`), `RaidSetup`, new `LootTables.PLACES` |
| The abbey's war | `MapDb.church_zone_in`, `RaidChurch`, `RaidArrivals.church_way_in` |
| Carrying | `ItemDb` (bags and belts), `Burden`, `FactionDb` "carry", `Campaign.STASH_H` |
| The cart | `Journey.CART_STAGES`, `parts_in_hand`, `RaidLaunch`, the four `cart_*` items, Osric's two quests |

### The map

- The grid is a 300 m square; the ground you can walk is 300 × 252 m (x −150 to 150, y −150 to
  102). The draft's north edge at −160 was further than the castle needs. South of 102 is forest.
- **The ground is flat.** The game has no terrain heights, so there is no hill under the castle and
  no knoll under the outpost. The quarry's face and the cave are forged rock standing on the flat.
- **Aldric's Hold** stands 5 m east of where the draft's rule put it, so its ditch clears the old
  road. Its walls follow the draft's plan at 0.8; its towers and buildings are full size, so they
  are placed by hand inside the wards. The postern is in the north-west wall, reached from the old
  road north by a bridge over the ditch. The keep has a door at ground level (no forebuilding).
- **Ditches** (the castle's outer and cross ditches, the outpost's) are dry channels nobody can
  enter; a road crosses one by a bridge. The map on M still draws them in the water's blue.
- **St Osyth's Abbey**: no fishponds (there is no water on the map); herb beds instead. The Order
  and the Sultan's men fight in the cloister before the church doors.
- **Rock Woods**: the cave is a forged building of rock set into the quarry face. Spoil banks close
  the yard, with one way in from the east.
- **The West Road Inn** stands 6 m west of the draft (it ran into the undercroft); the lodge ride
  goes round it; the **West Bar** moved west along the road to make room for it.
- **The Refugee Camp** uses the burnt boathouse as its store.
- **Taken out of the old village:** the river and its bridge, the open fields, the two soldiers'
  camps, and the eight old ways out. A few old stores were moved out from under the new walls.
- **The cellar** is a hatch in the yard behind the burnt alehouse. You come up there. It takes you
  out only once you have stepped away from it, so you cannot leave by standing still.

### The bandits

- A band's leader sits in his hold with a guard and fights only whoever comes into it.
- Each party a band buys is of a kind picked at random from those its bank can pay for. A
  lieutenant's party is of the band's own kind.
- With one party's worth left, the leader comes out himself with his guard and nothing is bought.
- **The hoard** holds half the bank as silver when the raid begins. What you take comes off the
  bank at once. Bandit parties never loot a hold.
- **Killing a leader** breaks the band for the rest of the raid (its men run) and empties the hold
  for one or two nights, whoever killed him. There is no lieutenant to take over any more.
- **Income** is paid at 0, 10 and 20 minutes of the raid.
- **Black Tom** is no longer one of the four bands. When he is dead, half the raids find a new
  boss in the hall: a random kind, a random name, a few men, and no memory from raid to raid.
- Bandit parties keep out of the castle, the abbey's cloister, the Reeve's Hall and each other's
  holds.
- An old save's gangs take the holds in order; Black Tom's old gang is dropped.

### The Duke

- **Pressure:** he may field 4 at first (one patrol on the castle road). Each 10-minute tick adds
  6, each fight his men hear adds 1 (at most once a minute), and a beaten party adds half its cost
  as before. A wave is at most two parties and comes out of the lower ward.
- **The garrison** is three parties: a sergeant's squad at the gatehouse, three men-at-arms at the
  inner gate, a captain's squad at the keep door. They cost him nothing, never leave, and fight
  only inside the castle.
- **Errands, in order:** avenge a beaten party; go to where bandits were heard in the last three
  minutes; once he may field 10, every third party goes to a hold (nearest the castle first) and
  searches it for two minutes; otherwise hold a loot place near the castle, or walk a road.
- He does not post men on the alehouse.

### Loot

- Quality leans a table rather than replacing it: rows worth 40 silver or more are up to twice as
  likely at the castle and half as likely at 200 m; empty and near-worthless rows the other way.
  Counts lean the same way.
- With one tier-1 map left, the richer rows had nowhere to appear. Quality 0.5 opens tier-2 rows
  and the rich band opens tier-3 rows (a great helm, plate greaves).
- The rule covers every container that is not in a hold, out of doors too. It does not cover what
  the dead carry.
- Each new place has goods of its own from items the game already had (venison at the lodge,
  charcoal at the burners', wool as cloth at the sheepfold).

### Carrying

- Belts hold one row more. Bandit men carry twice the cells. The stash is 10 × 44 (was 10 × 24).
- What you wear counts in the free load (25 kg since 2026-12-07, 50 kg as first built). Getting
  going and stopping feel a load from 15 kg (it was from nothing, with 10 kg free).

### The cart

- Four stages in a fixed order: frame, axle, wheels, ironwork. Each needs its one part. A part is
  found once: it is not there again while you hold it or once it is built in.
- Osric's two cart quests are reworded for the parts. Ysolde's courier now lies on the south road.
- **The final mission is a placeholder.** Setting out shows a line saying so and ends the campaign
  as before.

### Found while playing it headless, and put right

- A 28-minute raid run headless with nobody at the keyboard showed parties standing for minutes
  against the doors of houses they had looted, at a bridge set askew to the compass, and in huts
  set askew. Doors now open away from whoever opens them; every bridge and every small new
  building is square to the compass (the bridge rule is checked: `MapRules.bridges`); and a party
  that still cannot find its way home gets there unseen once no player is within 60 m.
- The Duke could not afford any party when his one patrol died early (a third of what he may
  field was less than his cheapest party). He can always send his cheapest now.

### Not done

- The party systems (the user's later pass), the abbey's quest chain, the cart's deeper pass.
- The user has not reviewed any of the new pieces. They are a first pass, made to be walked round.
- Co-op was not tried on the new map.
- `docs/big-map-performance.md` (branch `claude/big-map-perf-1da12d`) is not merged. A raid opens
  with about 45 men standing and holds real time at 30 fps on the user's PC; later waves add to it.

## The second pass (2026-12-07)

The user played the first build and gave seven directions. Each is Decided in the user's words
and built on the same branch.

### Levels

> "I want to add levels, the castle should be on a hill with a ditch around it. The quarry should
> be in the ground with the boss in the underground area. This adds better themes."

- **Decided, built.** The land is no longer flat: a village's plan names hills, pits and ramps
  (`relief`, `Relief`; how it works is in [systems.md](systems.md), "The land has levels").
- **Aldric's Hold** stands on a hill 6 m high. Its level top holds the whole castle and the ring
  ditch round it; the sides fall to the ground over 12 m (about 37° at the steepest, so they can
  be walked, and lead only to the ditch). The castle road climbs it to the drawbridge, the
  postern path to its own, and both are cut level across the slope. *Proposed, for the user to
  judge:* the height (6 m), and that the ditch is cut into the hilltop rather than dug at the
  hill's foot.
- **Rock Woods** is a bowl cut 4 m into the ground, about 40 m across, rock faces standing on its
  floor all round and rising 4 m above the land outside. One ramp comes down into it from the
  east. The shed with the cart's axle and the hut are on its floor; the cave is cut into its north
  face, its roof level with the ground above, and the band's leader sits in it. The sides are
  cliffs: nobody walks them, you can drop in from the rim.
- Sight and hearing are still worked out flat.

### The holds: who stands where

> "The Lieutenant should be guarding the gate to the bandit base and the Bandit boss should be
> inside the main house of the bandit base. All the rest of their parties are going to go out
> into the world."

- **Decided, built.** The leader and his guard are inside the hold's main house and fight
  whoever comes into it (8 m about its middle), and nobody outside. The first lieutenant and the
  band's cheapest party keep the gate, and fight whoever comes into the hold. Every party bought
  goes out.
- The main houses: the cave at Rock Woods; the hall inside the stockade at the Fortified Outpost;
  a longhouse at the Forest Camp and at the Refugee Camp, each put where a hut stood (*Proposed:*
  the two longhouses are the piece the game already had).
- A lieutenant no longer leads a party out when the band runs short. A band with no lieutenant
  left has its men keep the gate without one, and finds a lieutenant overnight.
- A map's rule holds every leader's place to be inside a building (`MapRules.indoors`).

### What the bands buy, and the Duke's ladder

> "I like the randomness, but I'd want it to stay balanced in party types if it can afford to do
> so for bandits. For the Duke it should keep a hierarchy of parties. Ex at least 2 lower parties
> before it can buy the next level."

- **Decided, built: the bands.** Of the kinds of party its bank can pay for, a band buys the one
  the four bands together have sent fewest of this raid; between kinds sent as few, any. *Proposed:*
  the balance is kept across all four bands, not within each, so the map as a whole holds a mix.
- **Decided, built: the Duke.** His parties stand on rungs: patrol; guarding and hunting; combat;
  linemen; captain's squad; lance. He buys a party of a rung only while two parties of the rung
  below stand in the field. *Proposed:* "stand in the field" means alive and out of the castle
  now (the garrison does not count), and two of a rung open the next rung for any number of
  parties, not one each.

### A band whose leader dies

> "If the Bandit boss is forced to come out and dies that bandit group is destroyed and a new one
> rises in its place. For now it'll just start at the default amount and we can revisit the
> bandit flow later."

- **Decided, built.** The band is broken for the rest of that raid, as before. After it a new
  band holds the place at once, with a new gang's bank; no hold stands empty for a night or two.
  The same happens to a band that can no longer pay for a party, and to a leader killed in his
  house without being forced out.

### Black Tom

> "Black Tom is no longer one of the four bands and is specifically just a boss for quests and
> later other boss candidates will take the place in that hall."

- **Decided, built.** Whoever keeps the Reeve's Hall is the first of `HallBosses.CANDIDATES` not
  yet killed. Black Tom is the only one for now, so once he is dead the hall stands empty. The
  random boss that followed him half the time is gone. The gangs keep no record of him.

### The Duke's numbers

> "We may need to up the dukes numbers, I still want him to be sending out patrols to guard the
> loot initially so its not so uncontested by the player."

- **Decided, built.** He may field 16 from the start (it was 4). Each 10-minute tick adds 6 and
  sends a wave of up to two parties whatever stands. *Proposed:* the figures 16 and 6.
- What he fields with it was changed later the same day: see "What the Duke's men are for".

### What the Duke's men are for

> "Lets have the Dukes Patrols follow the roads, this should bring them into conflict more often.
> The Dukes mens goal is to protect the village from looting by having 2-3 guarding units in high
> value areas and 2-3 patrols on the roads."
>
> "I'd want them to fight but the fights should be more purposeful."
>
> "Ex The Mayors house and Toll house should have guards there to defend it."

- **Decided, built: guards.** Two or three guard parties (rolled each raid) keep the places worth
  most, in this order: the mayor's house, the toll house (the West Bar), the church, the tithe
  barn, the smithy, the mill, the inn. *Proposed:* the order after the first two.
- **Decided, built: patrols.** Two or three patrols (rolled each raid) follow the roads: at the
  end of a road a patrol takes up one that meets it there and goes on. *Proposed:* no patrol's
  road runs into the bandit lord's sight, into a hold (it turns 10 m short of the hold's ground)
  or to the abbey church.
- **Decided, built: purposeful fights.** *Proposed, as the meaning of "purposeful":* the two
  sides fight over the loot.
  - A patrol that sees a band's party at its looting within 35 m goes to stop it.
  - A band's party comes for loot the Duke's men guard only if it would take that guard on by
    its kind's nerve and the odds; otherwise it loots elsewhere, as every party did before.
  - The Duke no longer sends a party against a hold. In a test raid the one that went lost six
    men at the gate and killed one.
- As the tick raises what he may field, a wave's parties avenge a beaten party, go where bandits
  were last seen, take a guard's place that stands empty, or join the patrols on the roads.

### Carrying

> "We can drop the player back to 25kg."

- **Decided, built.** 25 kg before your load slows you. The bags, the stash and the bandits'
  sacks stay as the first build made them.

### 144 frames a second, and the freezing

> "Lets increase the FPS to 144hz at max and check for lag, I noticed some freezing."

- **Built.** The game's own cap was 144 already (`Options.MOST_FPS`); the copy left running for
  the user had been started at 30. It is no longer started that way.
- The freezing was real and had three causes, all put right; the frame rate at the cellar went
  from 52 to about 120 to 130. What was found, measured and done is in
  [big-map-performance.md](big-map-performance.md), "The wider map, 2026-12-07".
- `claude/big-map-perf-1da12d` is merged into this branch (parties have bodies only near a
  player or a fight).

### A loading screen, and the bandits' prices

> "Lets add a load screen into the game when going into raid so we can preload all of the
> resources required and sync the networked players. This should reduce loading in game. We can
> keep the bandit income and remove the discount they get on gear."

- **Decided, built: the loading screen.** See [systems.md](systems.md), "The loading screen", and
  for a party [coop.md](coop.md), "Going up". *Proposed:* a host waits 60 s at most for a guest
  that is still building, then begins without it; the guest comes in when it is ready.
- **Decided, built: no discount.** A band pays a man's rank price and all his kit is worth.
  *Proposed, as the meaning of "the discount they get on gear":* both of the two discounts went,
  the kit at half its worth and the 30% off every man (the brutes' half). The holds' income is
  as it was. What this does and does not do to the banks is in
  [enemies-and-factions.md](enemies-and-factions.md), "Out to get rich".

### Bigger sacks, longer forays, each kind its own goods

> "I think the pouch size for the bandits should be increased as well to allow them to
> meaningfully carry looted items and fight over a long period rather than just staying near their
> bases. We should retune the bandits for what they loot for specific types of items again."

Measured first (a full raid, seed 3, nobody interfering): the four bands sent 22 parties, five or
six each, one at a time; a party was out 3.0 minutes on average and went 50 m from its gate.

- **Decided, built: bigger sacks.** *Proposed, the numbers:* a levy 16 cells, a marauder or a
  raider 24, a thrall 32, a lieutenant or a boss 16 (8, 16, 24 and 12 before).
- **Decided, built: longer forays.** *Proposed, the numbers:* a party goes home four fifths full
  (half), after eight minutes' looting (three), or carrying what it cost its gang (three tenths
  of it).
- **Decided, built: each kind its own goods.** *Proposed, which:* brutes arms and iron, knifemen
  silver, deserters arms, armour and medicine, rabble food, crows silver and medicine, fenmen food
  and stores ([enemies-and-factions.md](enemies-and-factions.md), "The gangs' ways").
- *Proposed:* a party goes through the nearest houses, one of a kind that does not keep its goods
  counting as three times as far; it passes over what its own gang has picked clean; the village
  church is a house a gang may search (the Duke's men guard it); a man who falls has his share of
  the haul on his own body, whose grid is made as deep as it needs.
- With nobody fought, ten days leave the banks where they were (about 14,000 to 23,500;
  `tools/economy_days.gd`), with three parties a band a raid in place of five. What the map
  holds by place and kind: `tools/loot_by_place.gd`.
- **Measured, the same raid with these rules:** 13 parties, out 7.1 minutes and 94 m from their
  gate on average, three or four in the field 77% of the raid (42% before). But 7 of the 13 were
  wiped out, five with nothing on them.

> "Yes, look into it" (why some parties loot nothing in a long foray)

- **Found: a party went round the same guard all foray.** Its chest stood 24 m from the Duke's
  guard at the mayor's house: outside the 20 m it keeps its looting from a guarded place, inside
  the 20 m at which it sees a party and goes round it. It went round, came back to the same
  chest, and did so for eleven minutes until a patrol cut it down. **Built:** men it will not
  fight turn it back for good; it gives up every container within 30 m of them for that foray
  (`LootObjective.turned_back`). *Proposed: the 30 m.*
- **Found: a prowling party (the crows' kind) never went through a house.** It went from one
  hiding place to the next for up to fourteen minutes and had only what it stripped from the dead.
  **Built, *proposed*:** it goes quietly from house to house for what its kind comes for and lies
  low 25 to 60 s in each; a fight's noise still draws it off (`ProwlObjective`).
- **Built, *proposed*:** a party that chose guarded loot because it would take the guard on
  (`RaidGangs.shies_from`) does take the guard on when it gets there
  (`_came_for_its_charge`); it used to roll again, three in ten at best, and mostly go round.
- **Measured after (seeds 3 and 5):** no party is at one container longer than two minutes, the
  prowlers go through 3 to 20 places, and 17 parties go out in each raid, for 4.9 and 5.5 minutes
  and 77 m on average. Nine parties got home in each, with hauls of 17 to 824 silver (1,963 and
  3,311 in all; 1,264 from six parties before the fix). Eight and seven of the 17 were wiped out.
- **Not put right, found in the same replays:**
  - the band at the Fortified Outpost lost five parties of six, and four of five, within two
    minutes of leaving its gate, empty-handed: the gate is 33 m from the toll house's guard and
    opens on the West Road, which the Duke's patrols and his men come to avenge their dead walk.
    The simplest cure is for a party to wait at its gate until none of the Duke's men on the move
    is near; not built, the user has not been asked;
  - a party of four and a party of the Duke's stood in a fight at the farm, two metres apart,
    for the last seven and a half minutes of a raid with nobody falling (seed 3, 1,341 s on).
- Nobody has played any of this.

### The Duke's men patrol or guard, and nothing else

> "Can you investigate whats going on for the frozen fight and why is the fortified outpost dying
> at its gate? Is it the toll house? The Dukes men should be patrolling the road or guarding. The
> avengers should walk to the lost guard spot and reguard it." "The better question is why does
> the Duke keep sending patrols and troops there? Is it just the avenger loop?"

- **Found: not the toll house's guard, and not only the avengers.** Of the outpost band's 32 dead
  in two raids, road patrols killed 20, avengers 8, guards 4 (the toll house's own guard 1). The
  Duke's men spent 17 and 42 party-minutes within 45 m of its gate, against 0 to 8 at the other
  holds' gates: the toll house's guard stands 33 m from it all raid; the outpost's own track
  joins the West Road at a three-way junction 25 m from the gate, and the patrols walked that
  track too, to within 10 m of the gate; and every fight there brought a party to hunt where his
  men fell, or where bandits were last seen, which then took up the nearest road.
- **Decided, built:** his men guard or walk the roads. The first party of a wave walks to the
  place of a guard that was cut down and guards it again; nobody hunts where a party fell or
  where bandits were seen (`RaidHost._give_an_errand`; `AvengeObjective` is gone).
- **Built, *proposed*:** no patrol walks a track that leads into a hold (`RaidHost.roads`).
- **Kept, not asked about:** a patrol still comes to a horn of his and to bandits it sees looting
  within 35 m, then goes back to its road.
- **Measured (seeds 3 and 5):** his men are only ever guarding, walking a road or falling back.
  The outpost band's parties are out 4.2 and 3.9 minutes on average (1.4 and 2.9 before) and
  three of five and four of five are still wiped out (five of six and four of five before): its gate
  still opens 25 m from a junction his patrols pass and 33 m from the toll house. 17 parties go
  out in each raid, eight are wiped out, nine get home with 46 to 895 silver.
- **Decided, built (the user: "Yes, build it"): a party waits at its gate.** While any of the
  Duke's men on the move is within 45 m of a hold's gate, the party owed from it stays in
  (`RaidGangs.gate_is_clear`); a guard standing at his place does not count, or the outpost
  would never open. *Proposed: the 45 m.* The parties that set out as the raid opens do not
  wait. Measured (seeds 3 and 5): the outpost band loses three of four and one of three
  parties, out 5.7 and 6.3 minutes on average; over all bands 15 and 13 parties go out, for 5.8
  and 6.6 minutes, and seven and five are wiped out.
- **The frozen fight is not explained.** The two parties stood either side of the farm house's
  north doorway. The same fight staged there by day and after dark was over in about a minute
  both times, and no fight lasted over four minutes in the two replays since.
- `--navmap` printed nothing since the loading screen (it asked for the player before he was
  put in the raid); it prints once the raid stands.

### Not done in the second pass

- The user has not seen the hill or the quarry. Both are a first laying-out.
- Nobody was fought on a slope or in the quarry by a person; the headless raids show parties
  walking in and out of both, and the map's rules hold every place there to be reachable.
- Co-op is still untried on this map.

## The holy war (proposed 2026-12-08)

> "In raid traders, lets go forward with this. Make it similar to Tarkov where the Mamluk and Order
> have bases on the map you have to visit and can only complete one step of the quest each raid."
> (the user)

**Built 2026-12-08** on branch `holy-war` (the user: "Lets build it now"); what was built, what was
not, and where it differs from what is written here is in "As built" at the end of this section. It replaces the
church war as it stood (`ChurchWar`, `RaidChurch`, `Standing`, Brother Anselm's `ChurchService`)
and is the abbey's quest chain that was put off above. The user's answers of that day are worked
in; where a later answer took back an earlier one, only the later is written here.

**What is wrong with it today:** the two sides meet at the abbey once a raid, one wins, both walk
off, and overnight the balance drifts back to even. Nothing you do lasts, the abbey stands empty
after the clash, and the Gilded Casket is settled at camp through Brother Anselm.

### The shape, in short

- **Decided:** each side has a **base on the map**, with a man in it who trades and gives you the
  side's quests. You deal with him there, in a raid, in person. Nothing of it is done at camp.
- **Decided:** a side's quests come one after another, with **no limit on how many in a raid**
  ("they can progress as fast as they want"; the one-a-raid limit in the words above was taken
  back). What this section first called a "step" is one of those quests.
- **Decided:** **taking a side's kill quest chooses your side.** The other side is your enemy from
  then on and its trader is closed to you.
- **Decided:** **no siege, and no stages.** Neither base is attacked until the end.
- **Decided:** the end is the casket. The moment you hand it to a commander, **the other side
  comes against that base with its full strength**: the final challenge. Then both sides leave
  the map.
- **Decided:** the side you helped gives you a set of its gear and offers to go up against the
  castle with you. After both are gone, bandits take the abbey as a hold, the camp is left
  abandoned, and the Bandit King's quests begin.

### The two bases

| Side | Base | Where | Its man | Its commander |
|---|---|---|---|---|
| The Order of the White Hart | St Osyth's Abbey | as built, east of the village | the Order's **quartermaster**, in the cellarer's house by the stores | the **Preceptor**, in the abbey church |
| The Sultan's men | **the Sultan's camp** (new) | on the heath south of the abbey | the Emir's **dragoman** (his go-between), at the store tent | the **Emir**, in his pavilion |

- **Decided: the two men are the Order's quartermaster and the Emir's dragoman** (an interpreter
  and go-between). The house the quartermaster stands in keeps its name, the cellarer's house.
- **Proposed:** "Preceptor" for the Order's commander: what a military order calls the head of a
  house. The men's own names are the user's to give.
- **Proposed: the Sultan's camp** stands about 60 m south of the abbey's middle, near (100, 78) on
  the plan: about 135 m from the green and 160 m from the cellar, on ground that is empty today.
  Pavilions round a fire, a store tent, the Emir's pavilion, a ditch and a stake fence with one
  way in, facing the abbey. It is to be forged (`forge/works.py`) and drawn on the map draft first.
- **Proposed:** each base keeps a **garrison that stays at home**, as the castle does: the gate,
  the commander's guard. They are apart from the parties each side sends out.
- **Proposed:** like the holds, the two bases are left out of the loot bands: what they hold is
  their own.
- **Proposed:** the cart's frame, in the abbey's barn, is not the Order's. On its side you may
  take it; against it, the barn is one more thing to break into.

### Whose side you are on

- **Decided (2026-12-08):** "The player takes the kill quest they should automatically become
  hostile to the faction they need to kill from that point forward." Taking the quest does it,
  before a blow is struck, and it is for good.
- **Decided (2026-12-08):** "The player should lose access to the trader on the opposite side."
- **Proposed: before you choose,** both bases let you in with your weapon put up, both men trade,
  and the first quest of each (a gift of goods) can be done for both.
- **Proposed: after,** your side's men fight for you wherever they see you set on, and its base is
  a place to run to. The other side's base is an enemy's: its garrison comes for you on sight.
- **Proposed:** strike a side's men before you have chosen and that side turns on you just the
  same. Brother Anselm can mend it for a blood price, once a side; he cannot mend a kill quest.
- **Proposed:** this is all that is left of `Standing`: a side is open to you, yours, or your
  enemy. The scores, and the errand of three kills, go.

### Taking a quest and handing it in

- **Decided:** "You should be forced to visit their camp to get the quest and hand it in." A quest
  is **taken from the man and handed in to the man**, at his base, in a raid.
- **Decided:** "A step is completed only if you succeed and make it back to the quest giver."
  Doing what it asks is not enough: it is done when you stand before him again with it done. Fall
  on the way back and it is not done.
- **Decided:** "Handing it in successfully is fine, don't have to make it home." It counts the
  moment it is handed in. *Proposed:* what he pays you is in your pack and has to be carried home
  like anything else.
- **Proposed:** handing one in, he gives you the next there and then, and it can be done and
  handed in that same raid if you can manage it. What holds you back is the ground: each quest is
  a walk out from the base and a walk back to it, and the raid's 30 minutes.
- **Decided:** in co-op the quests are **the host's**: they are tracked for the host and not for
  the partners. *Proposed:* a partner's kills and finds count toward the host's quest, and only
  the host can take one or hand one in.
- **Proposed:** six quests a side. From the third on, every one is done in or against the other
  side's base, which by then is an enemy's.
- **Proposed:** no prisoners to free in either chain, to keep the rule that only traders are ever
  held captive.

**The Order's quests** (from the quartermaster):

| # | Quest | What it asks | Kind |
|---|---|---|---|
| 1 | Bread for the Brothers | six portions of food found that raid, brought to the abbey | hand, at the base |
| 2 | The Pickets | four of the Sultan's men killed. **Taking it makes the Sultan's men your enemies** | kill |
| 3 | The Emir's Standard | his standard, taken from his pavilion in the camp | hand, found |
| 4 | Fire in the Lines | the camp's store tent set alight | new: burn |
| 5 | The Emir's Captain | the captain who leads the Sultan's search parties, killed | kill_boss |
| 6 | The Hiding Place | the casket fetched from where the Order hid it, and brought to the Preceptor. **Handing it in brings the assault** | hand, found |

**The Sultan's quests** (from the dragoman):

| # | Quest | What it asks | Kind |
|---|---|---|---|
| 1 | A Stranger's Gift | bandages and honey for their wounded, brought to the camp | hand, at the base |
| 2 | The Foragers | four of the Order's men killed. **Taking it makes the Order your enemy** | kill |
| 3 | The Keys of St Osyth | the abbey's keys, taken from the cellarer's house | hand, found |
| 4 | The Sacristan's Book | the abbey's inventory, from the sacristy the keys open: it names where the casket was hidden | hand, found |
| 5 | The Marshal | the Order's marshal, who leads its foragers, killed | kill_boss |
| 6 | The Casket | the casket fetched from its hiding place, and brought to the Emir. **Handing it in brings the assault** | hand, found |

### A window for each quest

> "We can add popups for quests similar to the stained glass. Show me with screenshots when you
> build it." (the user, 2026-12-08)

- **Decided:** a quest is shown in a popup like the story's stained glass pages (`StoryPages`,
  `StoryPictures`).
- **Decided:** when it is built, the user is shown it in screenshots.
- **Proposed:** each of the twelve quests has its own window of glass, drawn by `StoryPictures` as
  the prologue's are. The popup comes up when the man offers the quest: the window, the quest's
  name, his words, what it asks, and "Take it" or "Not now".
- **Proposed:** the kill quest's popup says in plain words what taking it costs: the other side
  your enemy from then on, its trader closed to you.
- **Proposed:** handing a quest in shows its window again with what he gives you. The assault and
  the war's end get a window each.

### Trading in a raid

- **Proposed:** each man barters his own side's goods, for what is in your pack. What you buy goes
  into your pack. His stock grows with each quest you hand in, as a camp trader's does with his works.

  | Man | Sells | Besides |
  |---|---|---|
  | The quartermaster | mail, the Order's helms, maces, shields, poultices | once you are the Order's, the infirmarer binds your wounds once a raid |
  | The dragoman | sabres, lamellar, kaftans, turban helms, physic | buys what you carry for silver, so you can empty your pack partway through a raid |

- **Proposed:** while a base is being fought in, its man bars his door until the fight is over.
- **Proposed:** this needs a talk-and-barter screen in the raid, made from the camp's trader panels.

### No siege until the end

> "This changes the siege, it shouldn't come under siege until the end with no stages in the siege,
> it'll be an assault on the home base of the side the player chooses as soon as they hand in the
> casket by the opposite sides full strength as a final challenge." (the user, 2026-12-08)

- **Decided:** neither base comes under siege before the end, and the war has no stages. The
  staged siege first written here is dropped.
- **Proposed:** `ChurchWar.power` and its nightly dice go with it. Nothing about the war changes
  between raids but your quests.
- **Proposed:** the fight at the church partway through every raid (`RaidChurch`'s assault) goes
  too. The two sides meet only where their parties cross on the map.

### The war on the map

Each side sends one party out a raid with an errand, as a bandit party has.

| Side | Errand | Where it goes |
|---|---|---|
| The Order | forage: food and physic, carried home to the abbey | the tithe barn, the mill, the farm |
| The Sultan's men | search for the casket, taking silver and relics as they go | the parish church, the hermit's cell, the mayor's house, and on |

- **Proposed:** both compete with you for those places' loot, and what a party carries home you can
  take off it on the road. They are the men the two kill quests send you after.
- **Proposed:** where the two sides' parties meet, they fight.
- **Decided:** the Duke fights neither side: "he only cares about the bandits." His patrols and
  the two sides' men pass each other by. The one thing that ends it is the side you helped coming
  with you against the castle ("What a side gives you for it", below).
- **Proposed:** the bandits leave both sides be as well, as now (`FactionDb.will_quarrel`).

### The casket

- **Decided:** "The casket should only spawn as a quest item once the quest is accepted." Until
  you have taken a side's casket quest (the sixth of either chain) it is nowhere on the map: it
  cannot be come upon by chance or fetched early.
- **Proposed:** it is no longer in the abbey church's chest (`MapDb` "extras"). In the story the
  Order has **hidden it** in one of several places, rolled once for a campaign (the hermit's
  cell, the parish church, the lime kiln, the tithe barn's undercroft). The Preceptor names the
  place when he gives the Order's last quest; the Sultan's men learn it from the sacristan's book.
- **Proposed:** it is there from the moment the quest is taken, so it can be fetched and handed
  in that same raid, or carried home and kept.
- **Proposed:** it is a real load: about 9 kg and 3 × 2 in the pack (2 × 1 and 2 kg today).
- **Decided:** while you carry it in a raid, "the side you are not carrying it for will send
  patrols to hunt you while the other side will send patrols to defend you." *Proposed:* your
  side's patrol makes for you and walks with you to its base; the other's makes for you to take
  it; where the two meet, they fight.
- **Decided:** you may keep it. Taking it down to the cellar "just lets them store it long term
  and no other consequences": it lies in the stash like anything else, and the war goes on until
  you carry it out again to your side's commander.

### The final assault

- **Decided:** as soon as you hand the casket in, the other side assaults the base of the side
  you chose, with its full strength, as the final challenge.
- **Proposed: when.** That same raid. A horn sounds as the casket changes hands, and you have two
  minutes to make ready: the man's stock, the infirmarer, a place on the wall.
- **Proposed: full strength.** Their commander himself with his guard, and three parties, coming
  in two waves by the nearest road. A first guess, to be tuned on arena runs with these exact
  parties.
- **Proposed: who stands with you.** The base's garrison and its commander. Your side's man bars
  his door.
- **Proposed: won** when the other side's commander is dead or his men have broken and run.
- **Proposed:** the raid does not end at dusk while the assault is on.
- **Decided (2026-12-08): it is fought once.** If you fall in it, it does not come again.
  *Proposed:* the casket was already handed in, so the war ends the same way: the base is taken
  to have held, the other side is gone by your next raid, and the commander gives you the gear
  and makes his offer the next time you stand before him. What you carried when you fell is lost
  as in any raid.
- **Decided:** "Once either side has the casket they both leave the map." *Proposed:* the beaten
  side is gone by your next raid.
- **Decided:** "The winning side will stay until the player agrees to the castle raid." It keeps
  its base, its man goes on trading, and it waits on you for as long as you like.

### What a side gives you for it

> "The reward for helping either side should be they give you a set of their gear and offer to help
> you raid the castle which turns both them and the Duke's forces hostile." (the user, 2026-12-08)

- **Decided:** the side whose chain you finish gives you **a set of its gear**.
- **Decided:** it then **offers to help you raid the castle**. Taking the offer makes that side and
  the Duke's men enemies of each other.
- **Proposed:** both come from the commander once the assault is beaten.
- **Proposed: the sets,** what each side's best man wears today (`UnitKits`):

  | Side | Head | Body | Legs | Shield | Weapon |
  |---|---|---|---|---|---|
  | The Order (its knight's) | great helm | plate harness under the Order's surcoat | plate greaves | heater shield | war hammer |
  | The Sultan's men (a royal mamluk's) | turban helm | lamellar coat | mail chausses | buckler | flanged mace, and a sabre |

- **Proposed: the offer** is taken from the commander at his base, in a raid, like everything else
  of theirs. It stands until you take it: he does not withdraw it and his side does not leave
  before.
- **Decided (2026-12-08):** it is "just a one time large assault group to help the player take
  the castle." Whether the raid succeeds or fails changes nothing that comes after.
- **Proposed: taken,** the group sets out with you from the base that raid, goes up the castle
  road and fights at your side against the garrison. *Proposed size:* the side's full strength,
  as in the final assault: its commander with his guard and three parties (a party is the Order's
  knight, two men-at-arms and a halberdier, or a royal mamluk and four halqa). They take their
  share of the castle's goods; quest pieces (the cart's iron fittings, in the castle smithy) are
  left for you.
- **Proposed: from then on,** for as long as that side is still on the map, the Duke's patrols
  and its men fight on sight, and the Duke sends patrols against its base as he does against a
  hold. It cannot be taken back.
- **Proposed:** it is the last thing that side does here: after that raid it leaves the map like
  the other, however the raid went.
- **Proposed:** the quartermaster and the dragoman go with their sides, so their trade ends when
  their side leaves.

### After the war: the Bandit King

> "Once both sides are gone bandits will take both and we begin a new quest chain called the bandit
> king to give the player a second chance at the castle if they failed earlier." (the user,
> 2026-12-08)

- **Decided:** a new quest chain, **The Bandit King**, begins once the Order and the Sultan's men
  are both gone. It is another go at the castle.
- **Decided (2026-12-08):** "If the raid on the castle succeeds, the Bandit King will still
  spawn." The chain begins however the castle raid went.
- **Decided (2026-12-08):** "The Abbey will be a hold with a higher income than the rest and the
  Camp becomes abandoned." Bandits take the abbey only (this takes back "bandits will take both").
- **Proposed:** the abbey earns 600 every 10 minutes, against the four holds' 200 to 500. It is a
  hold like the others in every other way: a leader, a bank, parties sent out, a hoard.
- **Proposed:** the camp is left as the Sultan's men struck it: the ditch, the stakes, cold
  fires, a few things left behind. Nobody holds it; it is an ordinary loot place.
- The chain itself is not designed yet. What follows is a first sketch, all Proposed:
  - The Bandit King is the abbey's leader, one lord over the bands, with his seat in the abbey
    church. The four holds answer to him or defy him, each by its leader.
  - He is dealt with as the two sides were: a man of his at the abbey gives the quests and
    barters, in a raid, in person.
  - The quests have you bring the holds to heel for him (a leader won over or killed, a hoard
    brought in), and end with the bands going up against the castle with you.
  - Helping him sets the Duke harder on the bandits, which is the Duke's whole business anyway.

### The commanders

- **Proposed:** the Preceptor and the Emir are named bosses, hardened as a gang's boss is, each
  with a piece nobody else wears, given the way `GangLeaders` gives a boss his: the Preceptor a
  white mantle and a crested great helm, the Emir a gilded helm with a mail curtain and a
  brocade robe. Both to be forged.
- **Proposed:** the other side's commander keeps to his base until the final assault, which he
  leads. Kill him in his base before then and a lesser man leads it in his place.

### What becomes of what is there now

| Today | Proposed |
|---|---|
| `ChurchWar.power`, a number a map that drifts to even | gone: nothing swings; the war is where your quests have brought it |
| `RaidChurch`: a holder at the church, an assault partway, both leave | garrisons at both bases, an errand party a side, the patrols round the casket, the final assault |
| `Standing`: scores, an errand of three kills, relics, the casket | three states a side: open, yours, your enemy |
| Brother Anselm (`ChurchService`): carries relics and the casket to either side | he tells you where you stand, and takes a blood price to mend a brawl once a side; the casket goes by your own hand |
| `a_ledger` (Anselm) teaches the two sides | it sends you to both bases to meet their men |
| Dunmere's parish church | an ordinary loot place, and one the casket may be hidden in |
| `QuestDb` | two chains of six; `hand` learns "at a base"; a new kind `burn`; a quest that turns a side on you when taken |
| `StoryPages`, `StoryPictures` | a window for each quest, the assault and the end |

### Left for later

A burial truce after a fight between their parties; the crows coming for the dead; errands for you
beyond the quests (a message through the lines).

### Open

Nothing is open as of 2026-12-08. Everything marked Proposed above is still to be confirmed by the
user, in the building or before it.

### As built (2026-12-08, branch `holy-war`)

The user has not played it. The logic is under test (1679 tests pass, the map's rules hold); the
raid was looked at in pictures and run through from the command line, not by hand.

**Where it lives**

| What | Where |
|---|---|
| The war's state: side chosen, quests, the casket, the assault, the kit, the castle, who has gone | `systems/campaign/holy_war.gd` (`Campaign.war`, saved as "war") |
| The two chains of six, their words, pay and windows; the kits | `systems/quests/war_quests.gd` |
| Handing in, his pay, the barter, silver for valuables, out of your pack | `systems/campaign/war_dealing.gd` |
| Where the things to fetch and the casket lie | `systems/raid/war_places.gd` |
| The war in a raid: garrisons, commanders, errands, stances, the casket's patrols, the assault, the march on the castle | `systems/director/in_raid/raid_war.gd` (`RaidDirector.war`), `ShadowObjective`, `AssaultObjective` |
| The two men, E, the talk, the store tent's fire | `game/raid/war_man.gd`, `game/raid/scene/raid_war_dealings.gd` |
| The talk screen and the fourteen windows | `ui/raid/war_talk.gd`, `ui/raid/war_windows.gd` (through `StoryPictures.draw`) |
| The camp, the sacristy, the camp track | `tools/lay_out_world.py` (`sultan_camp`, `abbey`), `forge/goods.py` (pavilion, standard, store tent whole and burnt), `forge/works.py` (stakes) |
| The bases on the map, the abbey as a hold | `MapDb` "war" and "holds"; `Gangs.open_hold`, `Gangs.KINGS_HOLD` |
| Brother Anselm's part | `ui/camp/services/church_service.gd`, `Campaign.pay_blood_price` |

Gone: `ChurchWar`, `RaidChurch`, `Standing`, the casket in the abbey church's chest, relics sent
to either side (a relic is a valuable now and nothing more).

**Looking at it**

- `raid.tscn -- --no-save --war=open` (both sides on the map), `--war=order:3` (three of the
  Order's quests handed in, the fourth in your hand), `order:1:offered`, `order:6:assault`,
  `order:6:owed`, `order:6:castle`, `--war=over`.
- `--speak=order` (or `mamluks`) opens the talk at once; `--press=take,hand,gear,castle,close,burn`
  presses its buttons in turn; `--carry=bread:6,gilded_casket` puts found things in your pack.
- `godot --path . -s tools/war_windows_sheet.gd` writes every window to `shots/war/windows.png`.

**Where it differs from what is written above**

- **Everything is done through the side's man.** The casket is handed to the quartermaster or the
  dragoman, and the kit and the castle offer come from him in his commander's name. The commander
  stands at his post with his guard and is not spoken to.
- **The sixth quest's words** send you to the man, not into the commander's own hands.
- **The Sultan's third quest pays the sacristy's key** off the ring you brought him, which the
  fourth needs: the sacristy is a small stone house east of the abbey church, kept locked.
- **The Emir's standard lies in the coffer by his pavilion** while its quest is in hand. The
  standard that stands before the pavilion is the camp's own and stays.
- **The casket's hiding places** are the hermit's cell, the parish church, the lime kiln and the
  tithe barn; it is laid in disturbed earth where the place has it, else an altar, chest or sack.
- **The castle offer is made from the raid after the assault**, when the other side has gone. Said
  yes to in a raid, they set out at once from their base.
- **The assault:** the raid is given eight minutes at least from the horn. The first wave is two
  fresh parties and whichever of theirs was abroad; a minute on, the commander with his own and
  his gate's guard. It ends when every attacker is dead or broken (their commander's fall breaks
  them all) or when nobody of your side is left.
- **A side you strike before choosing** turns on you when one of its men falls to you, not at the
  first blow. Your own side's men, struck, turn for that raid only.
- **Your side's men come to your aid only against the other side** (and the Duke's men, once
  they are at war with him), not against bandits.
- **The camp is left out of the loot rule; the abbey is not.** The abbey's stores still follow
  their distance from the castle.
- **The abbey's income as a hold is 600**; it has no hoard to rob.

**Not built**

- The commanders' own pieces (the Preceptor's mantle and crested helm, the Emir's gilded helm and
  robe): each wears his kind's kit.
- The infirmarer binding your wounds once a raid.
- The Bandit King's quests. The abbey is taken by a band whose leader bears the name; that is all.
- A window for the war's end.
- Co-op: only the host can deal with the two men. A guest's own map is built from the guest's own
  campaign, so a side that has left the host's map may still have its tents on the guest's.

**Not verified**

- Nobody has played a chain through by hand. Each step was run from the command line.
- The final assault and the march on the castle were not watched as fights; the numbers (two
  parties, then the commander; three parties with him against the castle) are first guesses and
  want arena runs.
- The store tent burning, and the casket's two patrols finding you, were not seen in pictures.
