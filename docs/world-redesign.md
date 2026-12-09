# The world redesign

Dunmere as the game's one map: four bandit holds, the Duke above them in his castle, the holy war at
the abbey, longer raids for bigger hauls. Marks as in [README.md](README.md): **Decided** is the
user's word, **Proposed** is a suggestion to confirm, **Open** is a question for the user. The
layout is drawn in [world-map-draft.html](world-map-draft.html).

## The map

- **Decided:** "There will be only one map that the player will play on." The abbey and the castle
  are places on it. The village keeps its 25 buildings; the new places stand round them, all near
  the centre: no empty fields, no river.
- **Decided:** the alehouse cellar is the only way out, every raid. Nobody chases you to it.
- **Proposed:** the walkable ground is 300 × 252 m, forest to the south; most places stand 95 to
  135 m from the green. No water: the ditches are dry. You come up at the cellar hatch and leave
  only after stepping away and back.

### Levels

> "I want to add levels, the castle should be on a hill with a ditch around it. The quarry should
> be in the ground with the boss in the underground area. This adds better themes."

- **Decided:** the castle's hill holds the castle and its ring ditch on its level top; the sides
  fall over 12 m, walkable, to the ditch. **Proposed:** the hill is 6 m high and the ditch is cut
  into its top.
- **Decided:** Rock Woods is a bowl 4 m deep and about 40 m across, ringed by rock faces, with one
  ramp in from the east. Its sides are cliffs you can drop down but not climb. The leader sits in a
  cave in its north face.

## The four bandit holds

> "The bandit types are now types of parties that can be produced by the bands that hold each of
> the four locations." "The bandits are intended to contest the player for loot." (the user)

- **Decided:** four holds, each with a leader whose camp pays him every 10 minutes for parties sent
  out to raid. The six gang styles (brutes, knifemen, deserters, rabble, crows, fenmen) become
  party types; the fenmen keep their name. For now the party flow stays as it was (a bank buys a
  party, it loots, its haul grows the bank); it is to be reworked from scratch later.

| Hold | Where | From the castle gate | What it is |
|---|---|---|---|
| Rock Woods | north-west, the old quarry | about 155 m | a quarry bowl and cave |
| The Forest Camp | east wood, above the heath road | about 65 m | lean-tos under the trees, no wall |
| The Fortified Outpost | south-west corner | about 195 m | palisade, corner towers, ditch, watchtower |
| The Refugee Camp | south of the village | about 165 m | tents and carts; bandits only |

- **Decided:** the Forest Camp, nearest the castle, feels the Duke first; that does not make its
  loot better.

### Who stands where

> "The Lieutenant should be guarding the gate to the bandit base and the Bandit boss should be
> inside the main house of the bandit base. All the rest of their parties are going to go out
> into the world."

- **Decided:** the leader and his guard fight only whoever enters the main house (the cave; the
  outpost's hall; **Proposed** a longhouse at the other two). The first lieutenant and the cheapest
  party keep the gate. Every party bought goes out.
- **Proposed:** a band without a lieutenant keeps its gate without one and finds one overnight.
  When it can pay for only one more party, the leader comes out with his guard.

### Money

- **Decided for now**, to be tuned by raid logs: income each 10 minutes of Rock Woods 400, the
  Forest Camp 300, the Fortified Outpost 500, the Refugee Camp 200. **Proposed:** paid at 0, 10 and
  20 minutes of the raid; nightly upkeep between raids.
- **Decided:** "We can keep the bandit income and remove the discount they get on gear." A band
  pays a man's rank price and his kit's full worth (**Proposed:** both old discounts gone).
- **Decided:** "I like the randomness, but I'd want it to stay balanced in party types if it can
  afford to do so for bandits." A band buys, of the kinds it can afford, the one sent fewest this
  raid. **Proposed:** counted across all four bands.
- **Proposed:** a party walks home to its hold and can be cut off on the road; its haul counts
  twice, plus the men's price back. The hoard is half the bank in silver at the raid's start; what
  you take comes off the bank. Bandits never loot a hold.

### A band whose leader dies

> "If the Bandit boss is forced to come out and dies that bandit group is destroyed and a new one
> rises in its place. For now it'll just start at the default amount and we can revisit the
> bandit flow later."

- **Decided:** the band breaks and runs for the rest of the raid; after it a new band holds the
  place with a default bank. The same for a band that can no longer pay, or a leader killed indoors.

### Parties out in the world

> "I think the pouch size for the bandits should be increased as well to allow them to
> meaningfully carry looted items and fight over a long period rather than just staying near their
> bases. We should retune the bandits for what they loot for specific types of items again."

- **Decided:** bigger sacks, longer forays, each kind its own goods. **Proposed:** sacks of 16 cells
  (levy), 24 (marauder, raider), 32 (thrall), 16 (lieutenant, boss). A party goes home four fifths
  full, after eight minutes' looting, or carrying what it cost. Goods: brutes arms and iron,
  knifemen silver, deserters arms, armour and medicine, rabble food, crows silver and medicine,
  fenmen food and stores.
- **Proposed:** parties loot the nearest houses, one without their goods counting three times as
  far, and skip what their gang picked clean. Crows go quietly house to house, lying low 25 to 60 s
  in each. A fallen man carries his share of the haul.
- **Proposed:** parties fight each other and the Duke's men by chance, the odds and what they carry.
  A party goes for guarded loot only if it would take the guard on, and then does; men it will not
  fight turn it away from everything within 30 m of them for that foray.
- **Decided:** a party waits at its gate while any of the Duke's men on the move is within 45 m; a
  guard at his post does not count. **Proposed:** the 45 m; the raid's first parties do not wait.
- **Proposed:** bandits keep out of the castle, the Reeve's Hall and each other's holds.

## Black Tom and the Reeve's Hall

> "Black Tom is no longer one of the four bands and is specifically just a boss for quests and
> later other boss candidates will take the place in that hall."

- **Decided:** Black Tom keeps the hall as a quest boss; once killed he is gone for good. The hall
  goes to the next candidate not yet killed. He is the only one so far, so then it stands empty.

## The Duke

> "The Duke holds the Castle and sends patrols down from the castle to control the bandit
> population. … the Duke's troops act as ever increasing pressure to activities." (the user)

- **Decided:** he holds **Aldric's Hold**, a small enclosure castle on the hill north of the
  village: keep, upper ward, rock-cut ditch, lower ward, twin-towered gatehouse, postern. His men
  come down from it and press harder as the raid goes on; the pressure starts fresh each raid.
- **Decided:** "We may need to up the dukes numbers, I still want him to be sending out patrols to
  guard the loot initially so its not so uncontested by the player." **Proposed:** he may field 16
  at the start; each 10-minute tick adds 6 and sends a wave of up to two parties.
- **Decided:** "For the Duke it should keep a hierarchy of parties. Ex at least 2 lower parties
  before it can buy the next level." Rungs: patrol; guarding and hunting; combat; linemen;
  captain's squad; lance. **Proposed:** two of a rung alive and out of the castle open the next.
- **Proposed:** his men are hostile to you. The castle's garrison costs nothing and never leaves: a
  sergeant's squad at the gatehouse, three men-at-arms at the inner gate, a captain's squad at the
  keep door.

### Guards and patrols

> "The Dukes mens goal is to protect the village from looting by having 2-3 guarding units in high
> value areas and 2-3 patrols on the roads." "I'd want them to fight but the fights should be more
> purposeful." "Ex The Mayors house and Toll house should have guards there to defend it."

- **Decided:** his men guard or walk the roads, nothing else. Guards keep the mayor's house and the
  toll house (the West Bar), then **Proposed** the church, tithe barn, smithy, mill, inn. Patrols
  follow the roads end to end. A wave's first party re-guards a post whose guard fell. Nobody hunts,
  and no party is sent against a hold.
- **Proposed:** no patrol walks into a hold, a hold's track, a bandit leader's sight or the abbey
  church. A patrol answers his horn and bandits looting within 35 m, then returns to its road.

## Loot by distance from the castle

> "Loot closer to the castle should be better and loot further from the castle should be worse."
> (the user)

- **Decided:** the rule covers every place that is not the bandits'; a hold's loot is its own. The
  mayor's house stands just under the castle, about 58 m from the gate.
- **Proposed:** quality runs from rich within 80 m of the gate to poor at 200 m. It leans each
  container's own table: rows worth 40 silver or more up to twice as likely near the castle, half as
  likely far off, near-worthless rows the other way, counts likewise. Quality 0.5 opens tier-2 rows,
  the rich band tier-3. It does not cover what the dead carry.

  | Band | From the gate | Places |
  |---|---|---|
  | Rich | under 80 m | the castle, the Reeve's Hall, the mayor's house, the sheepfold, the green |
  | Good | 80 to 120 m | the smithy, the church, the alehouse, the waylaid wagons, the hermit's cell, the mill, the abbey |
  | Fair | 120 to 160 m | the lime kiln, the forester's lodge, the inn, the windmill, the farm, the West Bar |
  | Poor | over 160 m | the charcoal burners |

## Carrying and raid length

> "We are going to increase the size of the bags significantly and the player's carrying capacity
> to help encourage longer raids." (the user)

- **Decided:** every raid is 30 minutes. 25 kg carried before you slow ("We can drop the player
  back to 25kg"), worn kit included; Packhorse and Might add to it.
- **Proposed:** each 45 kg past it costs a pace; fights feel every kilo, starting and stopping from
  15 kg. Bags: Grain Sack 4×4, Satchel 5×6, Rucksack 7×7, Pack Frame 8×9; belts one row more; the
  stash 10 × 44.

## The cart

- **Decided:** building the cart is how you get away; its parts are quest items behind the map's
  places, and a final mission follows. **Decided for now:** the frame in the abbey's barn, the axle
  in Rock Woods' shed, the wheels at the Fortified Outpost, the iron fittings in the castle smithy.
- **Proposed:** built in that order, each part found once.

## The holy war

> "In raid traders, lets go forward with this. Make it similar to Tarkov where the Mamluk and Order
> have bases on the map you have to visit and can only complete one step of the quest each raid."
> (the user)

- **Decided:** the Order of the White Hart and the Sultan's men each have a base with a man who
  trades and gives quests in a raid, in person; nothing is done at camp. Quests have no limit a raid
  ("they can progress as fast as they want"). Taking a kill quest chooses your side. No siege and no
  stages until the casket is handed in.

| Side | Base | Its man | Its commander |
|---|---|---|---|
| The Order | St Osyth's Abbey, its gate facing the village | the **quartermaster**, in the cellarer's house | the **Preceptor**, in the church |
| The Sultan's men | the Sultan's camp, about 60 m south of the abbey | the Emir's **dragoman**, at the store tent | the **Emir**, in his pavilion |

- **Proposed:** all dealings go through the man; the commander stays at his post with his guard.
  Each base has a home garrison. The camp is pavilions, a store tent, a ditch and stakes with one way
  in, and is left out of the loot rule.

### Sides and quests

- **Decided:** "The player takes the kill quest they should automatically become hostile to the
  faction they need to kill from that point forward." "The player should lose access to the trader
  on the opposite side."
- **Proposed:** before you choose, both men trade and both first quests can be done. A side turns on
  you if one of its men falls to you; your own side's men, struck, turn for that raid. Your side
  aids you against the other (and the Duke, once at war). Brother Anselm mends a brawl for a blood
  price once a side, never a kill quest. While a side lets you be your blows pass through its men,
  so this can hardly happen. **Decided (2026-12-09):** both stay as they are ("Leave them in").
- **Decided:** "You should be forced to visit their camp to get the quest and hand it in." "A step is
  completed only if you succeed and make it back to the quest giver." "Handing it in successfully is
  fine, don't have to make it home." In co-op the quests are the host's.
- **Proposed:** the next quest is given on hand-in; the pay goes in your pack. A partner's kills and
  finds count.

| # | The Order (quartermaster) | The Sultan's men (dragoman) |
|---|---|---|
| 1 | Bread for the Brothers: six portions of food | A Stranger's Gift: bandages and honey |
| 2 | The Pickets: four of the Sultan's men killed; **taking it makes them your enemies** | The Foragers: four of the Order's men killed; **taking it makes them your enemies** |
| 3 | The Emir's Standard: from the coffer by his pavilion | The Keys of St Osyth: from the cellarer's house; pays the sacristy key |
| 4 | Fire in the Lines: the store tent set alight, for good | The Sacristan's Book: from the locked sacristy; names the casket's place |
| 5 | The Emir's Captain, who leads the search parties, killed | The Marshal, who leads the foragers, killed |
| 6 | The Hiding Place: the casket. **Handing it in brings the assault** | The Casket: the casket. **Handing it in brings the assault** |

### Windows and trade

- **Decided:** "We can add popups for quests similar to the stained glass."
- **Proposed:** each quest has its own window with his words, what it asks, "Take it" or "Not now";
  the kill quest's states its cost; hand-in shows the pay. The assault has a window.
- **Proposed:** each man barters for what is in your pack, his stock growing with each quest, and
  bars his door while his base is fought in. The quartermaster sells mail, helms, maces, shields,
  poultices, and his infirmarer binds your wounds once a raid. The dragoman sells sabres, lamellar,
  kaftans, turban helms, physic, and buys valuables for silver.

### On the map

- **Proposed:** each side sends one party a raid: the Order forages at the tithe barn, mill and farm;
  the Sultan's men search the parish church, hermit's cell, mayor's house and on. They compete for
  loot and fight each other.
- **Decided:** the Duke fights neither side: "he only cares about the bandits." **Proposed:** nor do
  the bandits.

### The casket

- **Decided:** "The casket should only spawn as a quest item once the quest is accepted."
- **Proposed:** hidden in one of the hermit's cell, the parish church, the lime kiln or the tithe
  barn, rolled once a campaign; 9 kg, 3 × 2.
- **Decided:** "the side you are not carrying it for will send patrols to hunt you while the other
  side will send patrols to defend you." You may keep it in the stash with "no other consequences".

### The final assault

> "This changes the siege, it shouldn't come under siege until the end with no stages in the siege,
> it'll be an assault on the home base of the side the player chooses as soon as they hand in the
> casket by the opposite sides full strength as a final challenge." (the user)

- **Decided:** fought once; fall in it and it does not come again. "Once either side has the casket
  they both leave the map." "The winning side will stay until the player agrees to the castle raid."
- **Proposed:** a horn, two minutes to make ready, the raid kept going at least eight minutes. Two
  fresh parties and any of theirs abroad come first, the commander and his guard a minute later; he
  keeps to his base till then. It ends when the attackers are dead or broken (their commander's
  fall breaks them) or your side is gone. If you fall the base holds. The beaten side is gone by
  your next raid.

### The reward

> "The reward for helping either side should be they give you a set of their gear and offer to help
> you raid the castle which turns both them and the Duke's forces hostile." (the user)

- **Decided:** the offer is "just a one time large assault group to help the player take the
  castle"; how it goes changes nothing after.
- **Proposed:** the kit: the Order's knight's (great helm, plate under the surcoat, plate greaves,
  heater shield, war hammer) or a royal mamluk's (turban helm, lamellar, mail chausses, buckler,
  flanged mace and sabre).
- **Proposed:** the offer comes the raid after the assault and stands until taken. The commander,
  his guard and three parties (a knight, two men-at-arms and a halberdier; or a royal mamluk and
  four halqa) go up with you, leave quest pieces to you, and the side leaves after that raid.

## After the war

> "Once both sides are gone bandits will take both and we begin a new quest chain called the bandit
> king to give the player a second chance at the castle if they failed earlier." (the user)

- **Decided:** The Bandit King begins once both sides are gone, "If the raid on the castle
  succeeds, the Bandit King will still spawn." "The Abbey will be a hold with a higher income than
  the rest and the Camp becomes abandoned."
- **Proposed:** the abbey earns 600 every 10 minutes, has no hoard, and the Bandit King leads its
  band. The camp is left struck, held by nobody. Sketch: his man at the abbey gives quests to bring
  the holds to heel, ending with the bands going up against the castle with you.

## Not built

The party rework; the cart's final mission; hall bosses after Black Tom; sight and hearing over the
land's height; the commanders' own pieces (the Preceptor's white mantle and crested helm, the
Emir's gilded helm and brocade robe); the infirmarer; a window for the war's end; the Bandit King's
quests; co-op on this map. Later: a burial truce, crows for the dead, errands beyond the quests.

## Open

1. The cart's parts, in the user's deeper pass.
2. The party systems' rework.
3. The Bandit King's chain.
