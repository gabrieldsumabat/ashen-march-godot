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

> "Each faction can spawn parties into the raid that have their own goals to collect and extract
> with. This is what is competing with the player for resources."

**How a raid opens:** the Duke's Host holds the village (see below); the bandit lord sits in the
Reeve's Hall, and his men set on nobody but who comes into it (`Raider.home_ground`,
`RaidGangs.hall_allows`), and no other gang's party goes into it (`RaidGangs.may_go`, the user,
2026-12-03); and
a party of one of the gangs comes in by each way into the map, never by yours nor within 60 m of
it (`RaidGangs.send_in_by_the_ways`). The Order and the Sultan's men are left out for now
(`FactionDb.church_war`). Nobody falls on anybody in the first 90 s.

**Looting:** each gang comes for its own agenda (`FactionDb.WANTS`: silver, anything, provisions,
kit, forage). A party's sacks hold its men's cells (`FactionDb.UNITS` "carry": a thrall's sack the
most); once they are more than half full it makes for a way out (`LootObjective.EXTRACT_AT`).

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
| Brutes | 1–2 marauders and raiders, axes, heavy blows | a tight line | valuables |
| Knifemen | 2–4 levies, cheap blades, no armour | stalk: round to your back, then arms and legs; run when evenly matched | anything |
| Deserters | levies, marauders, raiders, ranks 5 at most | a tight line covering each other | food and valuables |
| Rabble | levies with clubs | a mob, each at the nearest man | anything |
| Crows | thralls and marauders | keep to the dark; drawn by a fight or a light after dusk; fall on what is left | arms, armour, medicine |
| Fenmen | always three marauders with polearms | close together at the length of their weapons | food and stores |

**In a fight between parties** every man is given his foe afresh twice a second (`FoeChoice`):
whoever is at his throat, whoever his fellows are not on yet, by his party's way (the rabble the
nearest man, the knifemen a turned back).

## The Duke's Host in a raid (decided and built 2026-12-03)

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
field. A party wiped out adds its cost and one more. Once what it has standing (each party's cost by
the share of its men still up) falls below half of that, a fresh wave comes in 20 to 40 s later, and
never sooner than 120 s after the last, out of your sight: at most two parties toward filling it back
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
