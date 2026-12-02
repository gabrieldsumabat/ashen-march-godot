# Roadmap

The build order. Each step should leave the game playable. [STATUS.md](../STATUS.md) says what
exists today.

1. **Combat slice: built.** Weapons on nine movesets, blocking, parries, the broken guard,
   shoves, six enemy types and squad tactics.
   - **Left to do:** rebuild the remaining cuts to the swing rules in [combat.md](combat.md), and
     carry over the limb wound penalties.
2. **The playable demo: built (2026-11-26).** The browser version's systems, ported into the
   five systems in [systems.md](systems.md), each tested headless: the camp, one complete raid on
   Dunmere, the director, and the party session for drop-in co-op.
3. **The graphics: forged (2026-11-29 to 2026-12-01).** A realistic body wearing forged pieces,
   forged moves, weapons and a village laid out off any grid. See [graphics.md](graphics.md).
4. **Co-op over the network: built.** ENet by address and port; see [coop.md](coop.md).
5. **Flesh out one system at a time (next).** The user's plan: take each system in turn. The
   "Next steps" in [systems.md](systems.md) list what each one is missing.
6. **More maps:** St Osyth's Abbey and Aldric's Hold, laid out as forged villages like Dunmere
   (their factions and exits are already in `MapDb`), then the world changing with the story, and
   night.
7. **Camp depth:** the camp works and crafting are ported (five works, seven recipes); still to
   come are the browser version's gleaners and insurance.

The browser version's systems not ported yet: skills that grow with use, the hearth, rain butt,
pell and boy's perch works, insurance, gleaners (sending a villager up), the boy's scavenging runs,
saved kits, feints and yielding. Wolves and other beasts are out (2026-11-29: men only).
[browser-parity.md](browser-parity.md) goes through it system by system.
