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
