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

**How a raid opens:** the Duke's Host holds the village (its parties on posts and patrols kept out
of sight of the Reeve's Hall, `RaidGangs.LORD_CLEAR`); the bandit lord sits in the Reeve's Hall; and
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

## The church sides' own men (decided and built 2026-12-02)

The Order of the White Hart and the Sultan's men are back in the March (`FactionDb.church_war`), each
with its own men (`FactionDb.UNITS`, `UnitKits.KITS`):

| Unit | Kit | Rank | Body | Fights |
|---|---|---|---|---|
| Man-at-Arms (Order) | mail, kite shield, sword, axe or mace | 3 | 1.5× | either side of the knight: surer parries, and a full fighter otherwise (the user, 2026-12-02); keeps near the knight but fights his own foe |
| Halberdier (Order) | mail and a polearm | 3 | 1.5× | behind the knight, striking over the line, teaming up on a foe a fellow is on (`CombatRole.SECOND`, `FoeChoice` team) |
| Knight (Order) | plate and a greatsword, or a war hammer and a good shield | 5 (every knight) | 2× | the middle of the line, aggressive; his men keep within 4.5 m of him (`Raider.anchor`) |
| Halqa (Sultan) | light armour, turban helm, shield, sabre or falchion (blades only: the blunt blows are the royal's) | 3 | 1× | hit and spring back unless parried; parry or spring back rather than block; pair up on a foe or one drawn off (`FoeChoice` pair) |
| Royal Mamluk (Sultan) | lamellar, buckler, war hammer or mace, turban helm | 4–5, rolled | 2× | goes straight at the strongest of the foe and duels him (`PartyFight`) |

The Order fields a knight, two men-at-arms and a halberdier; the Sultan a royal mamluk and four
halqa (the user: five were too many, 2026-12-02; three too few once the enemy kept his breath, 2026-12-03). Once the Order beats the Sultan's men at the church it strips their dead, takes the church's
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

**Watching (the arena):** `raid.tscn -- --no-save --arena`: a raid on an empty map, with your own body,
kit and HUD, where nobody comes but whom you call up. The ` key opens its console (`ArenaConsole`):
call up a party, or two to fight each other, ahead of you; clear the field; and switches for whether a
blow can touch you, whether the parties let you be, and whether the gangs weigh the odds.
`--spawn=order,mamluks` calls them up at once (two: one against the other).

**Choosing a foe and guarding** (2026-12-02, the user): a man in a fight between parties goes first for a
foe within his reach (the one who struck him last before the rest), then holds his place in his
formation, then takes a foe within its range (`FoeChoice.pick`); his guard minds every man near him who
is winding up a blow at him, not only his own foe (`RaiderDefence.threats`).
