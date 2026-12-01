# Roadmap

The build order. Each step should leave the game playable.

1. **Combat slice: mostly done.** Four weapons, blocking, the broken guard, six enemy types and
   squad tactics are all built.
   - **Left to do:** rebuild the remaining cuts to the swing rules in [combat.md](combat.md), and
     carry over the limb wound penalties.
2. **The playable demo: built (2026-11-26).** The browser version's systems, ported into the
   five systems in [systems.md](systems.md), each tested headless:
   - the camp: stash, kit, traders, quests, the journey;
   - one complete raid on Dunmere: dynamic loot, exits by rule, captives, hunger and thirst,
     extraction, gear lost on death;
   - the director: factions with playbooks of strategies, parties with objectives and tactics,
     alarms, looting rivals, arrivals, dusk, infighting; factions moving between days;
   - the party session for drop-in co-op (logic only, no network yet).
3. **The browser version's look and features (2026-11-26).** After testing the demo the user
   found it worse than the browser version. Ported: Dunmere's exact tile layout, the Poly Haven
   world, item pictures, the seven-part body, the Tarkov-style inventory, bodies that keep all they
   wore, and the browser's keys.
4. **Flesh out one system at a time (next).** The user's plan: take each system in turn. The
   "Next steps" in [systems.md](systems.md) list what each one is missing.
5. **More maps:** wire up St Osyth's Abbey and Aldric's Hold (their tile layouts are exported to
   `data/maps/`, their factions are in the data), then the world changing with the story, and night.
6. **Camp depth:** the camp works and crafting are ported (five works, seven recipes); still to
   come are the browser version's gleaners and insurance.
7. **Co-op over the network:** ENet transport for the party session.

The browser version's systems not ported yet: skills that grow with use, the hearth, rain butt,
pell and boy's perch works, insurance, gleaners (sending a villager up), the boy's scavenging runs,
saved kits, feints and yielding. Wolves and other beasts are out (2026-11-29: men only).

**The graphics (2026-11-29 to 2026-12-01):** rebuilt outside this order, with the user: block
people and the tile world replaced by a realistic forged body, wardrobe, moves, weapons and
village. Done for everything a player sees; see
[equipment-graphics-plan.md](equipment-graphics-plan.md). The Abbey and the Hold (step 5) will be
built as forged villages like Dunmere, not wired up from their tile layouts.
