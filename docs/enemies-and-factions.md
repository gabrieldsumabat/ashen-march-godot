# Enemies and factions

## Roster structure (decided)

Vermintide's structure: weak fodder aiding tough, armoured elites. The user's examples of what
they want to see are Vermintide's armoured elites and chaos knights, aided by its clan rats and
marauders. We use our own equivalents.

| Type | Role | Weight | Built |
|---|---|---|---|
| Levy | Fodder | 0.9 | Yes |
| Thrall | Fodder | 1.1 | Yes |
| Marauder | Mid-tier fighter | 1.0 | Yes |
| Raider | Mid-tier fighter | 1.0 | Yes |
| Halberdier | Armoured polearm elite (kettle hat, brigandine) | 1.4 | Yes |
| Knight | Super-armoured elite (great helm, plate) | 1.7 | Yes |

- **Armour (decided):** Vermintide-style armour, poise and armour-piercing. Weapons differ against
  armour, and elites shrug off light blows.
- **Difficulty (decided, from the browser version):** three tiers of map: beginner, intermediate
  and expert. Higher tiers bring harder enemies and better loot. The tiers should gate which
  enemy *types* appear, not just their numbers. Enemy archers appear only from the second tier
  up.

## How they fight (decided)

> "I dont want the player to feel like they're getting swarmed by enemies constantly the enemy AI
> should use a state system for attacking. One should flank, another should guard the other side
> and slowly push up. The player should feel pressured in movement and need to fight better to
> survive."

- **Squad roles (built):**
  - **Press:** one enemy presses you.
  - **Flank:** one works round your side.
  - **Hold:** the rest wait for you to be busy.
- **Attack tokens:** two or three attack at once, by the party's tactic (one more when savage).
- **Senses (built):** sight cones, walls, dusk, crouching; awareness that builds; coming to look,
  searching where you were lost (from the browser version).
- **Morale (built):** when an elite falls, fodder may lose heart and flee.
- **Yielding (decided, from the browser version):** enemies may yield and can be sent off.
- **Feints:** part of the target depth.

## Factions (decided)

> "Enemies belong to different factions and are not friendly to one another. The different
> factions should fight differently representing their lore."

Factions fight each other on sight. Each has its own silhouette, colours, tells and tactics.

**From the browser version (decided):**
- **Bandits** circle and scatter.
- **Raiders** fight as a drilled line and lose heart when their sergeant falls.
- **The Duke's men** fight bandits on sight.
- **Hounds** go for bandits, and **wolves** go for any man.

**The faction set for this version (proposed):**

| Faction | Character |
|---|---|
| Raiders | The current cast: levies and marauders backed by elites. The army that sacked the village. |
| A militant order | Disciplined knights and halberdiers who fight in formation. |
| Ash cultists | The story's antagonists. Fewer but stranger: fire, smoke and ambushes. |
| Beasts | Wolves and boar. They don't want loot, but they punish noise and blood. |
| Rival scavengers | AI looters on the same map. Neutral until provoked, and they can beat you to the good loot. |

## The director (decided, from the browser version)

> "a system called the director its responsible for controlling the flow of the game. Rather than
> static enemies guarding certain areas I want the different npc enemies to have objectives when
> they enter the map and react to the player."

This is meant to be the spine of every raid. Extend the director rather than placing static
spawns. The user's examples:

- **Searching:** after a patrol is killed, the Duke's men search from where you were last seen.
- **Rival looting:** bandits roam for loot or captives and compete with you.
- **Closing in:** wolves slowly circle into the town.
- **Infighting:** bandit groups may fight each other.
- **Rising pressure:** more groups arrive as the clock runs down.
- **Bosses:** notable bosses may arrive.

**Built (2026-11-26):** the director runs every raid; the arena still spawns test waves. The user
asked for it to generate and control the factions in the campaign and on the map, give them
incentives to move, and coordinate how each enemy party fights ("a flanking party, a full rush,
guarding a spot or looting"), from a pattern for each party type based on the strategies its
faction and make-up allow. How it is built is in [systems.md](systems.md).

**The faction set built so far:** the Duke's Host, the Hill Bandits, the Order of the White Hart
and the Sultan's Mamluks (both come to Dunmere on day 5 and fight over its church). Wolves and
hounds were built and then removed on 2026-11-29: the game has only men.
The Ash cultists are still proposed.

## The bandits' raid (decided and built 2026-12-02)

> **Changed 2026-12-07 by the world redesign** ([world-redesign.md](world-redesign.md)): parties
> no longer come in by the ways into the map. Each band keeps a hold, its leader at home in it, and
> its parties set out from the hold and walk home to it. Black Tom is apart from the four bands.
> What follows describes the party rules, which stand, and the old arrivals, which do not.
>
> **Changed again 2026-12-07** (the user: "The Lieutenant should be guarding the gate to the bandit
> base and the Bandit boss should be inside the main house of the bandit base. All the rest of
> their parties are going to go out into the world."): the leader and his guard are inside the
> hold's main house and fight whoever comes into it (`RaidGangs._keep_the_house`, 8 m about its
> middle); the first lieutenant and the band's cheapest party keep the gate and fight whoever comes
> into the hold (`_keep_the_gate`); every party bought goes out. At Rock Woods the house is the
> cave at the bottom of the quarry. Black Tom is "specifically just a boss for quests": whoever
> keeps the Reeve's Hall is `HallBosses`' next candidate not yet killed (only him, for now), and
> with none left the hall stands empty. The random boss that followed him is gone.

> "Each faction can spawn parties into the raid that have their own goals to collect and extract
> with. This is what is competing with the player for resources."

**How a raid opens:** the Duke's Host holds the village (see below); the bandit lord sits in the
Reeve's Hall, and his men set on nobody but who comes into it (`Raider.home_ground`,
`RaidGangs.hall_allows`), and no other gang's party goes into it (`RaidGangs.may_go`, the user,
2026-12-03); and
a party of one of the gangs comes in by each road into the map, never by yours nor within 60 m of
it (`RaidGangs.send_in_by_the_ways`). The Order and the Sultan's men are left out for now
(`FactionDb.church_war`). Parties fall on each other from the first moment (the 90 s quiet start
was dropped 2026-12-04: patrols walked past gangs).

**Ways in (the user, 2026-12-04):** every party, the gangs', the Duke's and the church sides', comes
in by a road (`RaidArrivals.roads_in`: the starts and the exits whose rule is "road"), never by a way
out with a condition (the ferry, the undercroft tunnel, the mill race; the Old Road and the Drovers'
Gate count as roads), and never by a road with a party within 20 m of it (`road_free`).

**The church is left to its two sides (the user, 2026-12-04):** no gang's party goes into the
church (`RaidGangs.may_go`); a fight between the Order and the Sultan's men draws neither the gangs
nor the Duke's men, by its noise to a party (`RaidDirector.noise_near`) or by its clash to a man
(`RaiderSenses.hear`: he turns his head, and stays); their dead are not picked over by anyone but the
other church side (`LootObjective.its_to_take`); and blows between sides that will not quarrel pass
through (`Raider.spares`).

**Looting:** each kind of party comes for its own goods (`GangStyles` "wants", `FactionDb.WANTS`;
the user, 2026-12-07: "retune the bandits for what they loot for specific types of items again"),
as in the table below. From 2026-12-04 till then every gang took anything it could carry; before
that each had an agenda, and the brutes' silver was nearly all in the church and the strongroom,
out of their reach. A band buys parties of every kind in turn (`RaidGangs._kind_to_buy`), so what
is carried off stays as mixed as the kinds in the field. The Butcher has half again the breath and
gets it back twice as fast, so his heavies come (`GangLeaders` "breath", "breath_back").

A party's sacks hold its men's cells (`FactionDb.UNITS` "carry": a levy 16, a marauder or a raider
24, a thrall 32, a lieutenant or a boss 16; half that, the thrall 24, until 2026-12-07). It makes
for home once they are four fifths full (`LootObjective.EXTRACT_AT`; half full till then), once it
carries what it cost its gang (`GangBank.CASH_OUT`), or after eight minutes' looting with anything
at all (`STAY_MOST`; three till then). A man who falls has his share of the haul on him, by the
size of his sack, and the last man all that is left (`Warband.fallen_share`); a body's grid is made
as deep as it needs to hold it (`RaidContainer.hold`, 12 rows at most). Until 2026-12-07 the last
man's body had the whole haul and what did not fit in its 20 cells was lost.

**Nerve** (`BanditNerve`): meeting another party or you, a gang's party weighs its men's ranks
against theirs, its gang's way (`GangStyles` "nerve"), what it has to lose (fuller sacks want better
odds) and whether the foe is busy with someone else. It fights, goes round (`Detour`), or, carrying
enough, runs round them for a way out. A party already in the fight fights.

**The bandits' own men** (`FactionDb.UNITS` "side": bandits; rank fixed, `CombatRank.FIXED`):

| Unit | Kit | Rank | Body |
|---|---|---|---|
| Levy | cheap steel, rags | 1 | yours |
| Thrall | light, fast, a sack | 1 | yours |
| Marauder | a thrall with a belt and a shield | 1 | yours |
| Raider | leather or old mail, a shield, sword, axe or spear | 2 | 1.5× |
| Lieutenant | mail and a polearm; strikes from behind his men (`CombatRole.SECOND`) | 3 | 1.5× |
| Boss | mail, a kite shield, a good weapon; the middle of the line | 4 | 2× |

**The gangs' ways** (`GangStyles`):

| Gang | Men | Fights | Loots |
|---|---|---|---|
| Brutes | 2 marauders and raiders, axes, heavy blows (the user: 1–2 until 2026-12-04, too few to carry a haul; 2–3 until 2026-12-05) | a tight line | arms and iron (`iron`): the smithy, the strongroom, the kiln, the burners' huts, the lodge, the wagons |
| Knifemen | 2–4 levies, cheap blades, no armour | stalk: round to your back, then arms and legs; run when evenly matched | anything worth silver (`silver`): the church, the strongroom, the mayor's hall, the abbey, the toll house, the inn |
| Deserters | levies, marauders, raiders, ranks 5 at most | a tight line covering each other | arms, armour and medicine (`kit`): the smithy, the abbey, the hermit's cell, the strongroom, the lodge |
| Rabble | levies with clubs | a mob, each at the nearest man | food (`food`): the farm, the mill, the barns, the inn and its undercroft, the abbey, the houses |
| Crows | thralls and marauders | keep to the dark, from house to house; drawn by a fight or a light after dusk; fall on what is left | silver and medicine (`pickings`): the church, the abbey, the mayor's hall, the strongroom, the hermit's cell, the toll house, the inn |
| Fenmen | always three marauders with polearms | close together at the length of their weapons | food and stores (`forage`): the barns, the farm, the mill, the undercroft, the burners' huts, the kiln, the sheepfold, the wagons |

**In a fight between parties** every man is given his foe afresh twice a second (`FoeChoice`):
whoever is at his throat, whoever his fellows are not on yet, by his party's way (the rabble the
nearest man, the knifemen a turned back).

## The gangs' economy (decided and built 2026-12-03)

> **Changed 2026-12-07 by the world redesign** ([world-redesign.md](world-redesign.md)): each hold
> pays its band an income at 0, 10 and 20 minutes of a raid (400, 300, 500, 200); a party is of a
> kind picked at random from those the bank can pay for; half the bank lies in the hold's hoard,
> and what you take from it the bank loses; a leader's death breaks the band and empties its hold
> for a day or two. The prices, the cash-out rule and what a party brings home stand as below.
>
> **Changed again 2026-12-07** (the user): "I like the randomness, but I'd want it to stay balanced
> in party types if it can afford to do so": of the kinds its bank can pay for, a band buys the one
> the bands together have sent fewest of this raid, any of those sent as few
> (`RaidGangs._kind_to_buy`). No lieutenant leads a party bought any more: he keeps the gate. With
> one party's worth left the leader is forced out of his house with his guard, as before. "If the
> Bandit boss is forced to come out and dies that bandit group is destroyed and a new one rises in
> its place. For now it'll just start at the default amount": the band is broken for the rest of
> the raid, and after it a new band takes the hold at once with a new gang's bank
> (`Gangs._replace`, `GangBank.start`). No hold stands empty overnight. A band with no lieutenant
> finds one overnight.

> "Their goal should be to maximize increasing their value so each time they extract successfully
> they can 'level' up their party." (the user)

Each gang is a business. What it fields, how good its men are and when its leaders come out all
follow from one number, its **bank**, counted in silver like everything its men carry. A gang you let
slip away with full sacks comes back stronger; a gang you bleed sends out its lieutenant, then its
boss, then breaks.

**Parties are spent, not kept.** A party lives for one raid only: it is the gang's wealth put to
work, not a band of named men that comes back. "Levelling up" is the gang growing richer and so
buying bigger and better parties.

**What a man costs** is his rank and his kit together: a price for his rank (`RANK_PRICE` a rank, a
first guess 50) plus the silver value of what he is armed and dressed in (`ItemDb` "value", which
already runs from a rough hatchet's 0 to a great helm's 420). A party costs its men. For a sense of
the range, with today's kits:

| Party | Men | Cost, about |
|---|---|---|
| Knifemen, three | levies with a seax and no armour (50 + 24 each) | 220 |
| Rabble, three | levies with cudgels (50 + 10 each) | 180 |
| Deserters, three | a levy, a marauder and a raider, shields, gambeson or mail | 1,000 to 1,300 |
| Brutes, two | a marauder and a raider with axes, gambeson or mail | 600 to 800 |

So better kit is a thing a gang buys: the same three knifemen with falchions and jacks cost more
and are worth more dead.

**What a party brings home:**
- **It gets out by a way out:** its men come home, so what they cost goes back to the bank, and the
  bank gains **twice the value of what it looted**.
- **Some fall and the rest get out:** the living men's cost comes back, the fallen men's is lost, and
  what it carried out counts twice.
- **It is wiped out:** what its men cost is lost, and the bank gains **half the value of what it had
  looted** at the moment its last man fell.
- **What was looted** is only what the party took in the raid, never the kit it came in with, and it
  is counted at the moment of death: what you strip from the bodies afterwards changes nothing. (So a
  gang cannot be drained by being robbed of its own gear, and you are not made its banker.)

**Sending parties.** A gang buys the best party it can afford with a third of its bank (`GangBank.SPEND_SHARE`) from its style's roster and kits,
without spending itself down into its lieutenant's ground on purpose. Each gang that can afford a
party puts one in a queue; each of the Duke's waves takes **three** from the queue, round the gangs
in turn, each by its own way in (`RaidHost` waves). The opening is the same: a party from the queue
by each way in, as now. Three a wave is a starting point, to be watched in the raid log and tuned.

**When the leaders come out**, by what is left in the bank:
- it can afford only **two more** of its cheapest party: its **lieutenant** comes out with the next
  one, to look after what is left;
- it can afford only its **last** party: the **boss** comes out with it, everything on one throw;
- the boss falls, or the bank is empty: the gang is **broken**, swallowed by whoever broke it or
  scattered, and a new gang takes its place in the hills (as `Gangs` does now).

This takes the place of today's chain (a party of scouts wiped out sends for the lieutenant, his
death for the next, the last for the boss): a rich gang never needs its leaders, a poor one is down
to them.

**Between raids:**
- the bank pays a little each night for the men it keeps (upkeep), so a gang that only hoards drains
  slowly;
- renown stays for now beside the bank (it still sizes a boss and weighs the gangs' fights off the map);
  what a gang fields in a raid is its bank alone. Folding renown into the bank is still to do;
- a new gang starts poor: six of its cheapest parties (four at first; with a whole bank to spend at
  once it brought out its lieutenant on its second party);
- Black Tom's gang, holding the Reeve's Hall, keeps its boss and guard in the hall as now; its bank
  pays for its parties outside like any other gang's.

**Watching it** (the user: it needs monitoring and testing): the raid log shows each gang's
bank as the raid goes (each party bought, each that gets out or is wiped out, and what that brought
in: the "gang banks" events), so a run can be read for whether gangs grow, bleed or break too fast.

**First guesses to tune:** `RANK_PRICE` 50; twice the haul for getting out, half for being wiped out;
a third of its bank on one party;
three parties a wave (now one party following each one gone, by the gangs' own timers); a new gang's bank of six cheapest parties; the lieutenant at two parties
left and the boss at one; upkeep a night.

**Out to get rich (decided and built 2026-12-04).** Three seeded raids showed no gang party getting
out: 13 of 13 wiped out within two to four minutes, about 8 by the Duke's men and 5 by other gangs,
some still looting with hauls worth 230–555. So (the user):
- **a party cashes out** once what it carries is worth `CASH_OUT` (0.3) of what it cost, once its
  sacks are half full, or after `STAY_MOST` (180 s) looting with anything at all (LootObjective.done).
  **Since 2026-12-07:** what it cost in full, four fifths full, or 480 s, with twice the sacks
  ("Looting" above; the user: "meaningfully carry looted items and fight over a long period rather
  than just staying near their bases");
- **a gang buys its kit at half its worth** (`KIT_SHARE`: stolen or fenced); a man's price is his
  rank's and half his kit's;
- **every gang pays 30% less for its men, the brutes half** (`GangBank.BASE_DISCOUNT`, GangStyles
  "discount", the user, 2026-12-05), to help them keep going; a new gang's bank is still six of its cheapest parties at the
  full price, so its silver buys more men. A party getting out brings back the price its men were bought at;
- **both of those are gone since 2026-12-07** (the user: "We can keep the bandit income and remove
  the discount they get on gear"): a man costs his rank's price and all his kit is worth, the same
  for every gang (`GangBank.man_price`), and a new gang's bank is six of its cheapest parties at
  that price. It makes a party lost cost about twice what it did. It does not by itself stop a
  bank growing: a party that gets home brings its men's price back whatever that price is, so
  with nobody fought the banks reach the same 11,000 to 21,000 by the tenth day
  (`tools/economy_days.gd`);
- **brutes come two to a party (two or three until 2026-12-05), with a daring of 0.3** (2026-12-04);
- **gangs fight each other by chance, not rule** (BanditNerve.fight_chance), rolled once when a
  party comes within 20 m (`NOTICE`; 30 m until the user dropped it, so parties do not find each other from far off) of another and kept 15 s (RaidGangs.weigh):
  - a gang it holds a grudge against: when the two are near even;
  - another gang's party: only when it is clearly the stronger, and the more it carries (against what
    the party itself cost) the likelier, so it goes after a weak party carrying something good;
  - the Duke's men: seldom (at best 0.3), and only at long odds, as they carry little worth the risk;
  - the farther off, the less keen (0.4 at 20 m);
  - each gang's **daring** (GangStyles "daring") is how likely it is to fall on an even party with only
    a small edge: rabble 0.35, brutes 0.3 (0.5 until 2026-12-04: at two or three to a party they fell on every gang they met), deserters 0.2, knifemen and crows 0.1, fenmen 0.05 (a
    third of that against the Duke's men);
- a party that would not fight goes round from 20 m (or off with its loot), not at 12 m when it is
  too late;
- it chooses places to loot no nearer than 20 m to ground the Duke's men hold.
- it goes through the houses nearest it, one after the next, taking what it came for wherever it
  turns up, rather than making across the village for the place its goods are surest to be.
  **Since 2026-12-07** a house of a kind that does not keep what it came for
  (`FactionDb.places_for`) counts as three times as far (`LootObjective.ELSEWHERE`), so it goes by
  the places that keep its goods and still through a cottage on its way. It passes over a
  container a party of its own gang after the same goods left nothing in
  (`RaidGangs.picked_clean`), so each party a band sends looks further from its hold;
- **men it will not fight turn it back for good** (2026-12-07): going round a party, or you, it
  gives up every container within 30 m of them for that foray (`LootObjective.turned_back`) and
  looks elsewhere. Before, it went round and came back to the same chest for as long as they
  stood there: one party circled the sheepfold beside the mayor's guard for eleven minutes and was
  cut down with nothing;
- **a party that came for what the Duke's guard keeps takes the guard on** (2026-12-07,
  `RaidGangs._came_for_its_charge`): it weighed the guard when it chose the place
  (`shies_from`), so it does not roll again as for any of the Duke's men and go round them;
- **a prowling party goes through houses too** (2026-12-07, `ProwlObjective`): quietly, at a
  sneak, for what its kind comes for, lying low 25 to 60 s in each before the next; a fight's
  noise still draws it off. Before, the crows went through no house at all and came home, or
  died, with nothing unless there were dead to strip;
- it searches only indoors (`LootObjective.HOUSES`: houses, the smithy, the hall, barns, the mill,
  the undercroft, the places round the village and, since 2026-12-07, the village church, which
  the Duke's men guard; never the abbey's), never the woods, the green or the camps, and leaves quest items for you (anything
  marked a quest item, and what the map puts out for a quest: Osric's tongs in the smithy's toolbox);
- it leaves by a road, as it came, never by the ferry, a tunnel or the mill race, and a road the
  Duke's men hold or one past a party it went round counts as three times as far, so it goes by
  another (a party once circled the Mill Race beside the Duke's guard for seven minutes);
- gangs with a grudge find each other only within 20 m, not from across the map (90 m before).

**The gangs' own arrivals (the user, 2026-12-04):** the gangs no longer come in with the Duke's waves,
nor in waves of their own. Their parties come in at the start (one by each free road). After that,
each party that is gone from the map, got out or wiped out, is followed by a fresh one 120–150 s later (45–90 s until 2026-12-05: two minutes at least, the user)
(`RaidGangs.REPLACE_AFTER`), so a looting party has time to finish and get away before the next
comes. Parties owed come in one at a time, 20–30 s apart (`ARRIVAL_GAP`), each by the free road the
gangs have gone longest without using. A gang party's coming and a Duke's wave are at least 30 s
apart, either way (`WAVE_GRACE`). Nobody, gang or Duke, comes in by a road a party stands near or is
making for on its way out (`RaidArrivals.road_free`). When the raid ends, every gang party still out
gets away with what it carries and is paid for as if it had left by a road (`RaidGangs.settle_the_rest`).

**Stuck parties (2026-12-04):** a party that makes no headway toward its goal for 12 s gives that
goal up (`RaidDirector.STUCK_AFTER`, `Warband.give_up_goal`): a place it meant to search counts as
searched, a road it meant to leave by is passed over. A looter taken off its way by a fight or a
detour sets out again for the place it was going.

After the change, 2–3 parties of about 16 got out per three raids, each bringing its gang 650–780.
The Duke's patrols and hunters still kill most of the rest: the next thing to look at.

### The gangs' leaders (decided and built 2026-12-03)

Each gang's boss fits its kind, with something that makes him dangerous and a weakness the player
can learn; its lieutenant is a lighter version of him (the same way of fighting, half the edge).

| Gang | Boss | Kit | His edge | How he is beaten |
|---|---|---|---|---|
| Knifemen | the Quick Knife | a fine long knife (the rondel), no shield, a jack | 20% faster than other men; dodges where another would block; feints often; goes for arms and legs | he **never blocks**: a parry stuns him (about 1.5 s), and a blow aimed where he is about to be catches him mid-sidestep |
| Brutes | the Butcher | a two-handed axe, mail under a brigandine, a great helm | every blow a heavy, more of them unblockable; beats guards down; shoves | slow and greedy: about 15% slower, a long recovery after each swing, half again the breath, back twice as fast (2026-12-04); step out of his swing and strike while he recovers |
| Deserters | the Sergeant, a turncoat | arming sword, heater shield, kettle helm, mail | while he stands his men keep a tight shield line, block more and never break | the line is him: he falls, they break at once; ordinary man to man, so get round the line to him |
| Rabble | King of the Ditch | a great club or maul, no armour, a big body (2×) | his shoves knock men down; the men near him are bold and never run while he lives | no armour and no parry: blades cut him up; keep out of his shoving reach and wear him down |
| Crows | the Carrion Lord | falchion and buckler, a dark hood | joins only fights someone else began; finishes men who are staggered or down; slips away hurt and comes back later | frail: little health and only a buckler, and a hard blow drives him off; catch him before he gets away |
| Fenmen | the Fen Warden | a long bill or fork (longer than a halberd), a padded coat | keeps you at the end of his reach; his hook trips you or drags your shield aside | helpless close in: inside his reach he can only shove; get in and stay in |

Black Tom, who holds the Reeve's Hall, stays a boss of his own.

**As built** (`GangLeaders`, each boss's and lieutenant's kit and way; `Muster.lead`): the Quick Knife
never raises a guard and dodges every blow he can (a parry stuns him 1.5 s), 20% faster; the Butcher
has a poleaxe, every blow a heavy and a quarter of them unblockable, 15% slower, open 1.8 times as
long after a swing and his swings take 30% more breath; the Sergeant's men block 15% more while he
stands and break the moment he falls; King of the Ditch is a quarter bigger, wears nothing, never
parries and blocks less, and his men are savage and never break until he falls; the Carrion Lord is
smaller, goes first for a man reeling or down, and runs with his party below half his health; the
Fen Warden gives ground inside three quarters of his billhook's reach and will not swing closer than
1.4 m, and his heavy on a guard drags it aside (0.8 s) and landing trips (1.3 s). The lieutenants
have a lighter version of each. The shoves of King of the Ditch come from his weight alone (his big
body), and the Carrion Lord does not come back once gone. The arena calls each boss up with his
gang's cheapest party (`SandboxParties`, "the Quick Knife (knifemen's boss)" and the rest).
Against a Duke's combat party (headless, one run each): the Quick Knife dodged about every 5 s; the
Butcher fell at 1:57; the Sergeant's men fell before him; King of the Ditch fell at 0:57; the Carrion
Lord slipped away hurt at 1:05; the Fen Warden outlasted them all.

## The Duke's Host in a raid (decided and built 2026-12-03)

> **Changed 2026-12-07 by the world redesign** ([world-redesign.md](world-redesign.md)): the Host
> holds Aldric's Hold. Its garrison never leaves the castle; a raid opens with one patrol on the
> castle road; what it may field starts at 4 and rises by 6 on each 10-minute tick and by 1 for a
> fight its men hear; its waves come out of the castle gate, not in by the roads, and some go out
> against the bandits' holds. Horns, hunting, holding places and falling back stand as below.
>
> **Changed again 2026-12-07** (the user: "it should keep a hierarchy of parties. Ex at least 2
> lower parties before it can buy the next level"; "We may need to up the dukes numbers, I still
> want him to be sending out patrols to guard the loot initially so its not so uncontested"):
> - **The ladder** (`HostBudget.rung_open`, `FactionDb` "level"): patrol 1; guarding and hunting
>   2; combat 3; linemen 4; captain's squad 5; lance 6. He buys a party of a rung only while two
>   parties of the rung below stand in the field (the garrison is not counted; the parties of a
>   wave count for those after them).
> - **What he keeps out** (`RaidHost.open`; the user, later the same day: "The Dukes mens goal is
>   to protect the village from looting by having 2-3 guarding units in high value areas and 2-3
>   patrols on the roads"; "Ex The Mayors house and Toll house should have guards there to defend
>   it"). He may field 16 from the start. Two or three patrols walk the roads and two or three
>   guard parties keep the places worth most, how many of each rolled each raid (`PATROLS`,
>   `GUARDS`). The guarded places are the map's `host_holds`, in its order: the mayor's house, the
>   toll house (the West Bar), the church, the tithe barn, the smithy, the mill, the inn.
> - **A patrol follows the roads** (`RoadNet`, `RaidHost.take_the_next_road`): at the end of the
>   road it walks it takes up a road that meets it there, the one fewest of his patrols walk, and
>   goes on; where no road meets it, it waits a moment and turns back. No patrol's road runs into
>   the bandit lord's sight, within 10 m of a hold's ground, or to the abbey church, so a patrol on
>   the quarry track turns at the lip of Rock Woods, where that band's parties come and go.
> - **The fights are over the loot** ("I'd want them to fight but the fights should be more
>   purposeful"). A patrol that sees a band's party at its looting within 35 m goes to stop it
>   (`_stop_the_looting`). A band's party keeps its looting from a place the Duke's men guard
>   unless it would take the guard on by its kind's nerve and the odds (`RaidGangs.shies_from`);
>   one that would comes for what they guard. Nobody of his is sent against a hold any more: the
>   one party a raid that went was cut down at the gate.
> - **The tick sends a wave** whatever stands: at 10 and 20 minutes he may field 6 more, and
>   sends up to two parties toward it. A party of a wave avenges a beaten party, or goes where
>   bandits were last seen, or takes a guard's place that stands empty, or walks the roads.

**Who fights whom** (the user, 2026-12-03): the Order and the Sultan's men fight each other and
nobody else; neither the Host nor the bandits fall on them, nor they on them (`FactionDb.will_quarrel`,
`RaidChurch.may_fall_out`). The Host and the bandits fight wherever they meet. So each raid holds two
contests, balanced apart: the bandits against the Duke, the Order against the Sultan's men.

**Its own men,** each kind in a fixed kit (`UnitKits.KITS`), so a party is what it says:

| Unit | From | Kit | Rank | Body |
|---|---|---|---|---|
| Levy | bandit levy | hatchet, seax, cudgel or spear; a jack at most | 1 | yours |
| Footman | bandit marauder | axe, mace or spear, a round shield, padded, a nasal helm or coif | 2 | yours |
| Sergeant | bandit raider | sword, heater shield, mail or padded, a helm; leads a small party | 3 | 1.5× |
| Man-at-Arms | Order man-at-arms | sword, axe or mace, kite shield, mail; the surer parry | 3 | 1.5× |
| Halberdier | Order halberdier | halberd, poleaxe or bill, mail; strikes over his men | 3 | 1.5× |
| Captain | bandit boss | sword or war hammer, kite shield, brigandine or mail, bascinet; leads | 4 | 2× |
| Knight | Order knight | greatsword, longsword or poleaxe, plate; leads | 5 | 2× |

**Its parties and what each costs it** (`FactionDb` host templates "cost"):

| Party | Men | Cost |
|---|---|---|
| Patrol | 2–3 levies | 2 |
| Guarding | a footman and 1–2 levies | 3 |
| Hunting | a footman and 2 levies | 3 |
| Combat | a sergeant, a footman and 2 levies | 5 |
| Linemen | 3 men-at-arms | 7 |
| Captain's squad | a captain, 2 men-at-arms and a halberdier | 12 |
| Lance | a knight, a halberdier, a captain and 2 men-at-arms | 20 |

**The budget** (`HostBudget`, `RaidHost`): it may field 12 on Dunmere at first (a map may say
`host_budget`). It opens with three patrols walking the roads and two guarding parties holding the
places that matter (the smithy, the tithe barn, the mill, the green; never the church or the Reeve's
Hall, and nothing in sight of the bandit lord). A party of it down to fewer than half its men falls
back off the map (nothing else breaks it): what it cost is free, but it adds nothing to what it may
field. A party wiped out adds half its cost (2026-12-05; before, its cost and one more, which grew him to six waves a raid). Once what it has standing (each party's cost by
the share of its men still up) falls below half of that, a fresh wave comes in 20 to 40 s later, and
never sooner than 180 s after the last (120 s until 2026-12-05), out of your sight: at most two parties toward filling it back
up, each by a way in of its own, so they never swarm in from one side; no party in it costs more than
a third of it; the dearer a party, the likelier. The same moment, the gangs send two parties in by
other ways still, one a way (the user, 2026-12-03), and only then: a lieutenant or boss a gang has
sent for waits for the next wave and comes as one of its two. So its first waves are levies and footmen, and
the more it loses the stronger its parties.

**Holding ground** (the user, 2026-12-03): the Host loots nothing. A party of it that wins a fight
goes straight back to its errand. A man whose party holds ground (the lord's men their hall, the
church's holders its grounds out to 12 m past them, a party of the Host the 15 m round the place it
holds) never leaves it to go and look at a fight he hears or a body he sees: he turns his head to it,
and stays (`RaidDirector.ground_kept`, `Raider.keeps_to`).

**Each party's errand:** a patrol walks a road up and back (`RoadPatrolObjective`); a guarding party
holds a place; while one of its parties is unavenged, the wave's first party (a hunting party if it
can afford one) goes to where whoever beat it, you or a gang, was last known, searches 2 minutes round
about, and then walks the road nearest it as a patrol (`AvengeObjective`); any other holds a place
nobody of it holds, or walks a road.

**Since 2026-12-07 nobody of his avenges or hunts** (the user: "The Dukes men should be patrolling the road or guarding. The avengers should walk to the lost guard spot and reguard it"): the first party of a wave takes up the place of a guard that was cut down, the rest guard an empty place or walk the roads, and no patrol walks a track into a hold ([world-redesign.md](world-redesign.md), "The Duke's men patrol or guard, and nothing else"). What is said of avenging above and below is how it was.

**A party on its way out** that wins a fight keeps going rather than stopping to strip the dead.

**In a fight** each party keeps close about its best man, in no line (`StrategyBook.CLOSE`,
`PartyFight.anchor_of`). Set upon by you or a party, it blows its horn in a moment, and the nearest
party walking a road comes and searches round the place, then goes back to its road; a guarding
party stays at its place.

**Dropped (2026-12-03):** the Host's ways out held against you, its timed hunting party and named
captain, its runners, and its kit getting better with its notice of you. How its notice of you
feeds the budget is for the faction pass.

## The church sides' own men (decided and built 2026-12-02)

The Order of the White Hart and the Sultan's men are back in the March (`FactionDb.church_war`), each
with its own men (`FactionDb.UNITS`, `UnitKits.KITS`):

| Unit | Kit | Rank | Body | Fights |
|---|---|---|---|---|
| Man-at-Arms (Order) | mail, kite shield, sword, axe or mace | 3 | 1.5× | either side of the knight: surer parries, and a full fighter otherwise (the user, 2026-12-02); keeps near the knight but fights his own foe |
| Halberdier (Order) | mail and a polearm | 3 | 1.5× | behind the knight, striking over the line, teaming up on a foe a fellow is on (`CombatRole.SECOND`, `FoeChoice` team) |
| Knight (Order) | plate and a greatsword, or a war hammer and a good shield | 5 (every knight) | 2× | the middle of the line, aggressive; his men keep within 4.5 m of him (`Raider.anchor`) |
| Halqa (Sultan) | light armour, turban helm, shield, sabre or flanged mace (the maces back, 2026-12-03) | 3, with 15% more breath | 1× | hit and spring back unless parried; parry or spring back rather than block; pair up on a foe or one drawn off (`FoeChoice` pair) |
| Royal Mamluk (Sultan) | lamellar, buckler, war hammer or mace, turban helm | 4–5, rolled | 2× | goes straight at the strongest of the foe and duels him (`PartyFight`) |

The Order fields a knight, two men-at-arms and a halberdier; the Sultan a royal mamluk and four
halqa (the user: five were too many, 2026-12-02; three too few once the enemy kept his breath, then three again for even numbers once he kept less of it, 2026-12-03). Once the Order beats the Sultan's men at the church it strips their dead, takes the church's
goods and leaves. In a fight between parties every man now reads his foe's wind-up as he reads yours,
and guards, parries or springs back from it.

**Balance (2026-12-02, `arena.tscn -- --faction=order --versus=mamluks --rounds=15`, four runs):** the
Order won 31, the Sultan's men 29 against a royal mamluk and three halqa, after the changes of that day (knights rank 5, the halqa with blades, every man fighting, the ranks' tempo, the Order's men each fighting his own foe near the knight).

**Breath and guard (2026-12-03):** an enemy's breath is his rank's: a rank 5 man has yours (50), each
rank down 15% less (42.5, 35, 27.5, 20). He keeps back the breath to block one heavy from his man
(at most half his bar) and will not swing into it; winded, he gives ground behind his guard; a blow
he has not the breath to hold he steps back from rather than be beaten down. He gets his guard up
to a blow he sees coming 45% of the time at rank 1, 65% at rank 3, 85% at rank 5. Re-run: the Order
won 33, the Sultan's men 20, 7 rounds out of time (240 s); fights now last about 150 s, up from
about 100.
A winded man keeps his guard up only while it can hold a light blow from his man, else he only
gives ground; the Order's halberdier strikes any foe in his reach (one nobody else is on first) and
steps in on one just out of it. Re-run: the Order won 52, the Sultan's men 8, fights about 120 s; the
halberdier swings about 19 times a minute (was 6), guards are beaten down well under once a minute
(were 2 to 4.5).
With the fourth halqa back: the Order won 34, the Sultan's men 26, fights about 130 s.
A rank 5 man dodges by your dodge's rules (its breath, sidestep, clear moment and wait): instead of
30% of the blows he would guard, and of every spring or step back. Re-run: the Order won 34, the
Sultan's men 25, one out of time; a knight dodges about once a minute.
Since 2026-12-03 (the user, the knight too defensive): he keeps back only the breath to block one
light blow, at most a quarter of his bar, and winded he gives ground with his guard down, getting his
breath back the sooner (he still raises it against a blow he sees coming and can pay for). Re-run: a
knight with a greatsword swings 16.5 to 19.4 times a minute (was 13 to 18) with his guard up 7 to 12%
of the time (was 8 to 18%); with a war hammer and shield, the Sultan's men's first mark, he is still
winded 30 to 54% of the time and swings about 12.5 times a minute. The Order won 14 of 32, the
Sultan's men 18 (was 23 to 9).
With three halqa again (even numbers): the Order won 25, the Sultan's men 7, fights about 100 s; the
Order kept all four men in 11 of its wins. The knight swings 16 to 20 times a minute, winded 15 to 28%.
With two royal mamluks and two halqa (the user, 2026-12-03), each royal duelling a foe no other royal
duels (both had gone for the knight, the second waiting his turn): the Order won 25, the Sultan's
men 7, fights about 110 s; the royals swing 14 to 16 times a minute (were 10 to 12 while both were on
the knight).
Back to a royal mamluk and four halqa, the halqa a rank higher (4; the user, 2026-12-03): the Order
won 20, the Sultan's men 12, fights about 110 s.
Rank 3 again, each with a sabre or a flanged mace (the user, 2026-12-03): the Order won 20, the
Sultan's men 12, fights about 113 s.
**The balance test** (the user, 2026-12-03): which side wins more of the versus rounds (`VersusBalance`;
the arena prints it as VERSUS BALANCE, rounds out of time counted apart). For a while it was how many
men the winners kept standing (balanced below two on average), dropped the same day: the Order against
a royal mamluk and four halqa kept 2.97.
With the halqa's breath 15% over their rank's (FactionDb "breath": 1.15; the user, 2026-12-03): the
Order won 16, the Sultan's men 16 (the winners kept 2.94 men standing).
The halqa were seldom winded before (2 to 4% of the time), so breath was not what held them back.

**Watching (the arena):** `raid.tscn -- --no-save --arena`: a raid on an empty map, with your own body,
kit and HUD, where nobody comes but whom you call up. The ` key opens its console (`ArenaConsole`):
call up a party, or two to fight each other, ahead of you; clear the field; and switches for whether a
blow can touch you, whether the parties let you be, and whether the gangs weigh the odds.
`--spawn=order,mamluks` calls them up at once (two: one against the other).

**The raid log** (2026-12-03, the user): every raid writes a page that plays it back on the map
(`RaidLog`, `RaidLogFile`) to `%APPDATA%/Godot/app_userdata/Ashen March/raid_logs/`, the newest also as
`latest.html`, every 30 s while it runs and once more at its end; the last 20 are kept. Every 2 s it
takes where each man and each player stands; beside that a timeline of each party coming, taking up a
new errand, coming to blows (counted over after 10 s out of them), breaking, losing men and leaving,
with the Duke's waves (and his budget) and horns (and who answered), and all the director told. Each
party goes by a name no other has (`the Duke's patrol #4`). The page (`data/raid_log/viewer.html`)
plays it at ½–60× (2× at first), steps 5 s either way or to the next or last event (the arrow keys,
, and .), hides a side or a kind of event, and jumps to an event when it is clicked.

**Choosing a foe and guarding** (2026-12-02, the user): a man in a fight between parties goes first for a
foe within his reach (the one who struck him last before the rest), then holds his place in his
formation, then takes a foe within its range (`FoeChoice.pick`); his guard minds every man near him who
is winding up a blow at him, not only his own foe (`RaiderDefence.threats`).
