# Enemies and factions

## Roster structure (decided)

Vermintide's structure: weak fodder aiding tough, armoured elites, with our own equivalents.
Weights: levy 0.9 and thrall 1.1 (fodder); marauder and raider 1.0 (mid-tier); halberdier 1.4
(armoured polearm elite, kettle hat, brigandine); knight 1.7 (super-armoured, great helm, plate).

- **Armour:** Vermintide-style armour, poise and armour-piercing; elites shrug off light blows.
- **Difficulty:** three tiers of map (beginner, intermediate, expert). Higher tiers bring harder
  enemies and better loot, and gate which enemy types appear, not just their numbers.

## How they fight (decided)

> "I dont want the player to feel like they're getting swarmed by enemies constantly the enemy AI
> should use a state system for attacking. One should flank, another should guard the other side
> and slowly push up. The player should feel pressured in movement and need to fight better to
> survive."

- **Squad roles:** one presses you, one works round your side, the rest wait for you to be busy.
- **Attack tokens:** two or three attack at once, by the party's tactic (one more when savage).
- **Senses:** sight cones, walls, dusk, crouching; awareness that builds; coming to look;
  searching where you were lost.
- **Morale:** when an elite falls, fodder may flee. **Yielding:** enemies may yield and be sent
  off. **Feints** are part of the target depth.
- **Breath** is by rank: rank 5 has yours (50), each rank down 15% less. A man keeps back the
  breath to block one light blow (at most a quarter of his bar); winded, he gives ground with his
  guard down.
- **Guard:** raised to a blow he sees coming 45% of the time at rank 1, 65% at rank 3, 85% at
  rank 5; a rank 5 man dodges instead 30% of the time. He reads every wind-up aimed at him.
- **Choosing a foe** between parties: whoever is at his throat, then his place in the formation,
  then a foe in range his fellows are not on.

## Factions (decided)

> "Enemies belong to different factions and are not friendly to one another. The different
> factions should fight differently representing their lore."

Each faction has its own silhouette, colours, tells and tactics: the Duke's Host, the Hill
Bandits, the Order of the White Hart and the Sultan's men. The game has only men, no beasts. The
Host and the bandits fight wherever they meet. The Order keeps St Osyth's Abbey and the Sultan's
men a camp on the heath; they fight each other and nobody else. Their war is designed in
[world-redesign.md](world-redesign.md) under "The holy war".

**Proposed:** Ash cultists, the story's antagonists: fewer but stranger, with fire, smoke and
ambushes.

## The director (decided)

> "a system called the director its responsible for controlling the flow of the game. Rather than
> static enemies guarding certain areas I want the different npc enemies to have objectives when
> they enter the map and react to the player."

It is the spine of every raid: it gives the factions incentives to move and sets how each party
fights ("a flanking party, a full rush, guarding a spot or looting") by its faction and make-up.

## The bandits

> "Each faction can spawn parties into the raid that have their own goals to collect and extract
> with. This is what is competing with the player for resources."

Each band keeps a hold; its parties set out from it and walk home to it. The leader and his
guard are in the hold's main house (at Rock Woods, the quarry cave) and fight whoever comes in.
The first lieutenant and the cheapest party keep the gate. Every party bought goes out. A band
with no lieutenant finds one overnight.

**Black Tom** is "specifically just a boss for quests". He keeps the Reeve's Hall apart from the
four bands; his men set on nobody but who comes in, and no gang goes in. The hall is kept by the
next hall boss not yet killed (only him so far), else it stands empty.

| Unit | Kit | Rank | Body | Sack |
|---|---|---|---|---|
| Levy | cheap steel, rags | 1 | yours | 16 |
| Thrall | light, fast, a sack | 1 | yours | 32 |
| Marauder | a thrall with a belt and a shield | 1 | yours | 24 |
| Raider | leather or old mail, shield, sword, axe or spear | 2 | 1.5× | 24 |
| Lieutenant | mail, a polearm; strikes from behind his men | 3 | 1.5× | 16 |
| Boss | mail, kite shield, a good weapon; middle of the line | 4 | 2× | 16 |

| Gang | Men | Fights | Loots for |
|---|---|---|---|
| Brutes | 2 marauders and raiders, axes | a tight line, heavy blows | arms and iron (smithy, strongroom, kiln, wagons) |
| Knifemen | 2 to 4 unarmoured levies, cheap blades | round to your back, then arms and legs; run when evenly matched | silver (church, strongroom, mayor's hall, toll house) |
| Deserters | levies, marauders, raiders, ranks 5 at most | a tight line, covering each other | arms, armour, medicine (smithy, abbey, hermit's cell) |
| Rabble | levies with clubs | a mob, each at the nearest man | food (farm, mill, barns, inn, houses) |
| Crows | thralls and marauders | dark, house to house; drawn by a fight or a light after dusk; fall on what is left | silver, medicine (church, abbey, mayor's hall, hermit's cell) |
| Fenmen | always 3 marauders with polearms | close, at the length of their weapons | food, stores (barns, farm, mill, undercroft, sheepfold) |

### Leaders

Each boss has an edge and a weakness to learn; his lieutenant is a lighter version.

| Gang | Boss and kit | Edge | Weakness |
|---|---|---|---|
| Knifemen | the Quick Knife: rondel, jack | 20% faster; dodges all he can; feints; goes for limbs | never blocks: a parry stuns him 1.5 s |
| Brutes | the Butcher: poleaxe, brigandine over mail, great helm | every blow a heavy, a quarter unblockable; half again the breath, back twice as fast | 15% slower, open 1.8 times as long after a swing |
| Deserters | the Sergeant: arming sword, heater, kettle helm, mail | his men keep a shield line, block 15% more, never break | they break the moment he falls |
| Rabble | King of the Ditch: great club or maul, a body a quarter bigger | his weight knocks men down; his men never run while he lives | no armour, never parries |
| Crows | the Carrion Lord: falchion, buckler, hood | joins fights others began; goes for a man reeling or down | frail; flees below half health, gone for good |
| Fenmen | the Fen Warden: bill or fork longer than a halberd | holds you at his reach; his heavy drags a guard aside 0.8 s, landing trips 1.3 s | helpless close in: will not swing inside 1.4 m |

### Looting

Each party comes for its gang's goods: "retune the bandits for what they loot for specific types
of items again".

- It goes through the nearest houses in turn; a place that does not keep its goods counts as
  three times as far, and containers its gang already emptied are passed over.
- Indoors only, and quest items are left for you. The crows go quietly, lying low 25 to 60 s in
  each house.
- It makes for home at four fifths full, once it carries what it cost, or after eight minutes'
  looting with anything: "meaningfully carry looted items and fight over a long period rather than
  just staying near their bases".
- A fallen man carries his sack's share of the haul; the last man all that is left.

### Nerve

Meeting a party or you, a party weighs ranks, its gang's way, what it has to lose and whether the
foe is busy. It fights, goes round from 20 m (giving up every container within 30 m of them), or,
carrying enough, runs for home. A party that came for what a Duke's guard keeps takes the guard on.

Gangs fight each other by chance, rolled once within 20 m (0.4 keen at that range, keener
nearer): a grudge when near even; another gang only when clearly stronger, likelier the more it
carries; the Duke's men seldom (at best 0.3). **Daring**, the chance of falling on an even party
with a small edge: rabble 0.35, brutes 0.3, deserters 0.2, knifemen and crows 0.1, fenmen 0.05,
a third of that against the Duke's men.

## The gangs' economy (decided)

> "Their goal should be to maximize increasing their value so each time they extract successfully
> they can 'level' up their party."

Each gang is a business run from its **bank**, in silver. A party lives for one raid: the gang's
wealth put to work. "Levelling up" is the gang growing richer and buying better parties.

- **A man costs** 50 a rank plus his kit's full value, the same for every gang: "We can keep the
  bandit income and remove the discount they get on gear." Three knifemen cost about 220, three
  rabble 180, two brutes 600 to 800, three deserters 1,000 to 1,300.
- **Income:** each hold pays at 0, 10 and 20 minutes of a raid (400, 300, 500 or 200 by hold).
  Half the bank lies in the hold's hoard; what you take from it the bank loses.
- **Buying:** "I like the randomness, but I'd want it to stay balanced in party types if it can
  afford to do so." Of the kinds it can afford, a band buys the one the bands have sent fewest of
  this raid.
- **Home:** the men who get home return their cost, and what they carried counts **twice**. A
  party wiped out loses its cost and brings in **half** what it had looted when its last man
  fell. Only loot taken in the raid counts, never its own kit, and stripping the bodies changes
  nothing.
- **The leader comes out** with his guard when the bank can pay for one more party. "If the
  Bandit boss is forced to come out and dies that bandit group is destroyed and a new one rises in
  its place. For now it'll just start at the default amount": broken for the rest of the raid, a
  new band takes the hold after it. No hold stands empty overnight.
- **Between raids:** upkeep each night for the men kept. A new gang starts with six of its
  cheapest parties. Renown stays beside the bank (it sizes a boss and weighs fights off the map).
  **Open:** folding renown into the bank.

## The Duke's Host (decided)

The Host holds Aldric's Hold and loots nothing; its garrison never leaves the castle. "The Dukes mens goal is to protect the village from looting by having
2-3 guarding units in high value areas and 2-3 patrols on the roads."

| Unit | Kit | Rank | Body |
|---|---|---|---|
| Levy | hatchet, seax, cudgel or spear; a jack at most | 1 | yours |
| Footman | axe, mace or spear, round shield, padded, nasal helm or coif | 2 | yours |
| Sergeant | sword, heater, mail or padded, a helm; leads a small party | 3 | 1.5× |
| Man-at-Arms | sword, axe or mace, kite shield, mail; the surer parry | 3 | 1.5× |
| Halberdier | halberd, poleaxe or bill, mail; strikes over his men | 3 | 1.5× |
| Captain | sword or war hammer, kite shield, brigandine or mail, bascinet; leads | 4 | 2× |
| Knight | greatsword, longsword or poleaxe, plate; leads | 5 | 2× |

| Party | Men | Cost | Rung |
|---|---|---|---|
| Patrol | 2 to 3 levies | 2 | 1 |
| Guarding | a footman, 1 to 2 levies | 3 | 2 |
| Combat | a sergeant, a footman, 2 levies | 5 | 3 |
| Linemen | 3 men-at-arms | 7 | 4 |
| Captain's squad | a captain, 2 men-at-arms, a halberdier | 12 | 5 |
| Lance | a knight, a halberdier, a captain, 2 men-at-arms | 20 | 6 |

"It should keep a hierarchy of parties. Ex at least 2 lower parties before it can buy the next
level." A rung is bought only while two parties of the rung below stand in the field.

- **Pressure:** he may field 16 from the start: two or three patrols and two or three guard
  parties, rolled each raid. Guarded places, in order: the mayor's house, the toll house, the
  church, the tithe barn, the smithy, the mill, the inn. At 10 and 20 minutes he may field 6 more
  and sends up to two parties: the first retakes a guard post that was cut down, the rest guard
  or patrol. None avenge, hunt or go against a hold.
- **Patrols** follow the roads, at each end taking the road fewest patrols walk, else turning
  back; never into the bandit lord's sight, within 10 m of a hold, or to the abbey church.
- **Purposeful fights:** "I'd want them to fight but the fights should be more purposeful." A
  patrol that sees a band looting within 35 m goes to stop it.
- **Holding ground:** a guard party never leaves the 15 m round its place for a fight it hears.
- **In a fight** a party keeps close about its best man and blows its horn; the nearest patrol
  comes and searches, then returns to its road. Below half its men, a party falls back.

## The holy war's men (decided)

| Unit | Kit | Rank | Body | Fights |
|---|---|---|---|---|
| Man-at-Arms (Order) | mail, kite shield, sword, axe or mace | 3 | 1.5× | beside the knight; surer parries |
| Halberdier (Order) | mail, a polearm | 3 | 1.5× | behind the knight, over the line |
| Knight (Order) | plate and greatsword, or war hammer and shield | 5 | 2× | middle of the line; his men within 4.5 m |
| Halqa (Sultan) | light armour, turban helm, shield, sabre or flanged mace | 3, 15% more breath | 1× | hit and spring back; parry rather than block; pair up |
| Royal Mamluk (Sultan) | lamellar, buckler, war hammer or mace, turban helm | 4 to 5 | 2× | duels the strongest foe |

The Order fields a knight, two men-at-arms and a halberdier; the Sultan a royal mamluk and four
halqa. Balance is judged by rounds won; at this make-up they win evenly.
