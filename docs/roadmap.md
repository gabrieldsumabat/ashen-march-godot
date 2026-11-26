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
3. **Flesh out one system at a time (next).** The user's plan: take each system in turn. The
   "Next steps" in [systems.md](systems.md) list what each one is missing.
4. **More maps:** build St Osyth's Abbey and Aldric's Hold in 3D (their layouts and factions are
   already in the data), then the world changing with the story, and night.
5. **Camp depth:** the camp works and crafting are ported (five works, seven recipes); still to
   come are healing between raids and the browser version's gleaners and insurance.
6. **Co-op over the network:** ENet transport for the party session.

The browser version's systems not ported yet: skills that grow with use, the hearth, rain butt,
pell and boy's perch works, insurance, gleaners (sending a villager up), the boy's scavenging runs,
saved kits, feints and yielding, and wolves (no body yet).
