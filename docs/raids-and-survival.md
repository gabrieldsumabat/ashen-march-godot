# Raids and survival

## The loop

**Camp → raid → extract (or die) → camp.** The loop itself is decided; the details below are
proposed.

1. **At camp:** pick a map and a loadout from your stash, eat, and patch wounds.
2. **In the raid:** scavenge, fight, keep fed and watered, and decide when to leave.
3. **Extract** at one of the map's exits and keep everything you carried. **Die** and lose what
   you brought in, except a small secure pouch.
4. **Back at camp:** sell, craft, upgrade the camp, and move the story on.

The tension is Tarkov's: the longer you stay, the more you find and the more you risk.

## Saving (decided, from the browser version)

- **When:** saving is possible only out of a raid.
- **One-life mode:** "up to the player to honor". Don't try to enforce it against save files.
- **Old saves:** no migration code for old saves is wanted.

## Maps

- **Decided (2026-12-06): one map.** Dunmere and the land round it is the only ground in the game;
  the abbey and the castle are places on it. See [world-redesign.md](world-redesign.md). What
  follows is the earlier thinking.
- **Static, hand-shaped maps (decided, from the browser version).** They don't need procedural
  generation.
- **Three tiers (decided):** beginner, intermediate and expert, with harder enemies and better
  loot at each step.
- **Map ideas (proposed):** a burned village, a marsh road, a monastery, a mine. The block style
  makes these quick to build in code.
- **The browser version's maps (decided there):** the beginner map was Dunmere. Each raid had
  captives to cut loose, a daily "word from the hills" event per map, and rewards at the Hollow,
  the home base, for the folk you freed.

## Extraction

- **Decided (2026-12-06): one way out.** The alehouse cellar in the middle of the village, always
  open, every raid. The exits below are gone. See [world-redesign.md](world-redesign.md).
- **Decided (from the browser version):** "only the boss and one of the other random ones should
  be open and accessible", with ways round the boss. That gives two open exits per raid.
- **Proposed:** exits with conditions:
  - a toll bridge (pay coin);
  - a postern gate (needs its key);
  - a ferry (only at dusk);
  - a cliff path (no heavy armour).

## The clock (proposed)

Night falls during a raid. Darkness brings worse enemies, and a torch makes you visible. The
director sends in more groups as time runs down (decided).

## Weather (decided, from the browser version)

Rain and weather change during a raid.

## Survival needs

Survival is decided ("searching for items, food and water to help you survive long term"); the
mechanics are proposed.

- **Hunger and thirst** drain slowly. Running low cuts breath recovery first, then health.
- **Water** from streams needs boiling at a fire, or you risk sickness.
- **Wounds:** the limb wounds in [combat.md](combat.md). Bandages and splints patch them in the
  field, and the camp's healer mends them properly.
  - **Starting kit (decided, from the browser version):** you start with healing. The user went
    in with only bandages and couldn't mend a hurt chest.
- **Cold (optional):** at night, or when you're wet, warmth matters and a fire helps.

## Inventory (proposed)

- **Grid inventory:** items take up space in a grid, Tarkov-style, and carry weight.
- **Weight:** a heavy load slows you and costs breath.
- **Secure pouch:** a small pouch that survives death.

## Other raid features (decided, from the browser version)

- **Stealth:** made easy to use.
- **Throwing:** Q throws the sidearm.
- **Using items:** E uses.
- **Leaning:** removed.
- **Quests:** icon-led, with "less reliance on text".

## Co-op (decided 2026-11-26 and 2026-11-28)

- Drop-in co-op on the host's session, by address and port: a LAN, the same machine or a
  forwarded port. No Steam.
- **The host owns** the raid, the director, every enemy, and the campaign that moves on (day,
  quests, factions). **Each player owns** their own body, kit, stash, levels and save.
- **Each extra player is a full share:** a party of two meets twice a solo raid's men, four four
  times, as bigger parties (up to 12 men) and never more parties or tougher men. A guest who
  drops in brings a party of reinforcements by a road.
- Esc does not pause a raid with a party in it.
