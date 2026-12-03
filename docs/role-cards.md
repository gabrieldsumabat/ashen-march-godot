# Role cards (exploration, 2026-12-02)

Nothing here is built. This is the first pass at the user's idea, to be argued over before code.

> "We need to redo the party tactics with smaller squads. I want to do a card system where the
> director draws certain role cards based on the deck available to each party."

## What it replaces

Today a party picks one tactic for the whole fight (`StrategyBook.TACTICS`: line, rush, flank,
skirmish, harry). The tactic deals a fixed pattern of roles down the line of men
(`StrategyBook.roles_in_order`), redealt each second (`BridgeFights`). Every party of a faction looks
alike in a fight. The roles were made for fighting the player, so in a brawl between parties each
man just goes at the nearest foe.

The parts that stay: the roles' bodies (`RaiderRoles`: press, flank, hold, wait, line, captain,
harry, break), attack tokens, `CombatRank`, morale.

## The idea in one paragraph

Each faction has a **deck** of role cards. A party's **own deck** is the faction's deck less the
cards none of its men can play. When a fight starts, the director **draws a hand**, one card per man
who can fight, and gives each card to the man best suited to it. A card holds until something
**redraws** it: its man falls, is winded, the foe is busy with someone else, the card's own time
runs out, or a leader calls a new play. So a fight changes shape as it goes, and two parties of one
faction need not fight alike: it depends on the draw and on the men.

## Smaller squads

Two to four men, one of them leading in most. That is what makes a draw readable: three cards are
something you can see and answer ("one pins me, the other goes round"). Big groups become two
squads that move together, each drawing its own hand, rather than one party of six.

## A card

| Field | Meaning |
|---|---|
| `role` | The body it plays (`CombatRole`), or a new one. |
| `needs` | Who may hold it: fodder or elite, shield, polearm or two-handed weapon, rank, leader. |
| `fit` | How well each man suits it, to give it to the best one (distance, weapon, breath). |
| `holds` | Until what: seconds, a blow landed, a blow taken, the foe turning away. |
| `tokens` | Whether it claims an attack token (how many swing at once stays capped). |
| `then` | What it becomes when done, if anything (bait turns into press once you follow). |

## A first set of cards

| Card | What the man does | Needs |
|---|---|---|
| Press | Closes in and attacks. | — |
| Pin | Stands just outside reach, in front, guard up; comes in when you turn away. | — |
| Flank | Works round your weak side, attacks when you face the presser. | — |
| Shield wall | Shoulder to shoulder, shields up, walking in (today's line). | shield |
| Harry | Darts in, one blow, out of reach and round. | light |
| Break | Drives straight in and does not back off. | heavy, elite |
| Bait | Gives ground to draw you onto a flanker, then turns. | rank 3+ |
| Captain | Stays behind his men, comes in when you are busy or they fall. | leader |
| Guard | Keeps between you and the captain or a wounded man. | — |
| Regroup | Falls back to the others to get breath and re-form. | — |
| Horn | Calls the nearest friendly party; once a fight. | leader |
| Wait | Hangs back until a card falls to him. | — |

## Decks, by what each side is

The numbers are copies in the deck, so they set the odds of a draw.

| Side | Deck | How it reads |
|---|---|---|
| Duke's Host | Press 3, Pin 3, Shield wall 2, Flank 1, Captain 1, Horn 1 | Soldiers: steady, calls for help. |
| Order of the White Hart | Shield wall 4, Pin 2, Captain 2, Guard 2, Press 1 | Never flanks, never runs. |
| Sultan's Mamluks | Harry 4, Flank 3, Break 2, Bait 1, Captain 1 | Hit, fall back, a heavy to break you. |
| Bandits: brutes | Press 4, Break 2, Flank 1 | All in. |
| Bandits: knifemen | Flank 3, Bait 2, Harry 2, Regroup 1 | Never in front of you. |
| Bandits: crows | Flank 3, Pin 2, Press 1, Bait 1 | Ambushers. |
| Bandits: rabble | Pin 3, Regroup 2, Press 1 | Hold you off, don't commit. |
| Bandits: deserters, fenmen | Press 2, Pin 2, Flank 2, Shield wall 1 | Ex-soldiers or rough; a mix. |

## Against another party, not just you

A card names its **mark**: the foe man the role is played against. Against the player the mark is the
player. Against a party the draw picks marks too: Pin the foe's front man, Flank onto the one he
fights, Break into their shield wall, Guard your captain against theirs. This fixes the gap that
brawls have now (each man taking the nearest foe), and it makes a fight between two parties look like
two plans meeting.

## Where it sits in the code

- `systems/director/role_cards.gd` (`RoleCards`): the cards and the decks, as data. Like
  `StrategyBook`, nothing in it touches the scene.
- `systems/director/role_draw.gd` (`RoleDraw`): a party's own deck, its draw pile and discard,
  dealing a hand to men and redrawing on events; rolled with the party's `Dice`, so a replay draws
  the same.
- `BridgeFights` asks `RoleDraw` for each man's card instead of `StrategyBook.roles_in_order`;
  `RaiderRoles` plays it against its mark.
- `StrategyBook` keeps the objectives (patrol, loot, guard, hunt, assault); its tactics go.

## Questions to settle before building

1. **Can you see the cards?** The cards could be hidden (you read them from the men's movement),
   shown as a tell (a shout or a gesture as a card is played: "Round him!"), or shown on screen.
2. **What draws a new hand?** On events only, on a timer too, or does the captain "call" a draw
   (so killing him freezes the party on its last cards)?
3. **Deck growth.** Should a side's deck grow with the campaign? For example, the Host adds Horn and
   Bait as it hunts you (`HostNotice`), and a gang adds cards as its renown grows.
4. **Squad size.** Two to four, and big groups split into squads. Or keep today's sizes and draw
   more cards?
5. **Player cards in co-op.** With several players, does a hand mark one player per card, or does
   the whole hand go at whoever the party minds?
