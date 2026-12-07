# Story and progression

## The premise (decided 2026-11-26)

> "We are going to adjust the story that you were a mercenary who lost a battle and fled into a
> ruined village from the looting. Now you protected the survivors and forage for food in the
> hopes that you all survive. The goal is to build up enough supplies to be able to survive a
> long journey to safer lands."

> **Retold 2026-12-07:** "You are a mercenary hired to fight against an invading army. The Duke
> has invaded with a large host ... you are a mercenary hired to defend the town. The mercenary
> group was wiped out and your only goal is to escape further south back to your homeland and
> escape the dukes men." The words shown to the player are `Prologue.PAGES`, a page at a time with a picture each (`StoryPages`), each a window of stained glass drawn by `StoryPictures` (the user, 2026-12-07: first "on a parchment telling the story visually", then "make it out of stained glass and way higher def").

- **You:** a mercenary of the Grey Company, hired to defend Dunmere against the Duke. The Company
  was wiped out north of the town; you got away south and went to ground in Dunmere. Your homeland
  lies further south, and getting there, out of the Duke's reach, is all you want.

## The tutorial (built 2026-12-07)

The main menu also has it on its own (Tutorial): played from there it begins nothing, touches no
campaign and ends back at the menu. A separate, controlled scene before a new campaign, which New game offers (ticked) and which can
be skipped there or from its pause menu. It is the backstory played:

1. **The captain's ring.** Captain Garrick checks your training, one lesson at a time, each with
   your own keys for it: look, walk, run, crouch, jump, dodge, light blows, a heavy, a thrust,
   guard, parry, push, feint, dodging a red blow, the torch. Wat spars with a blunted blade and
   nobody is the worse for it. A lesson not passed in 75 s is waved on.
2. **The scouts.** The Duke's scouts (two levies and a footman) come out of the north wood; you
   and the Company beat them.
3. **The warning.** A Company scout comes running: the battle is lost, run.
4. **The rout.** The Duke's heavy foot (men-at-arms, halberdiers, a captain, a knight) follow him.
   The Company holds them while you fall back down the south track to the way out, which opens
   only now. Getting out begins the campaign. So does falling, to the scouts or in the rout: "If
   they fall against the scouts the tutorial should just cut short and move on" (2026-12-07). You
   are left for dead and crawl away south; nothing is played over.

**Proposed** (the design was silent): the captain's and the sparring man's names; that searching,
your kit, the map and treating wounds are left to the camp's first quests rather than taught
here (the scene has no pack or map); that it is played at dusk; that no kit is carried out of it.
- **The survivors:** Maud and a handful of villagers hiding in the alehouse cellar. Their number
  only falls (hunger drives them off). Not a colony to manage (decided 2026-11-27).
- **Captives are traders only** (decided 2026-11-27): Osric the smith is held in his smithy; once
  every trader is home, nobody is left to free. Ordinary villagers are never held.

## The traders (decided 2026-11-27)

Each trader is a person, with a way of talking like Vermintide's innkeeper or Tarkov's traders
(`systems/quests/people_db.gd`), and tells their own quests in conversation
(`systems/quests/quest_story.gd`):

- **Maud** keeps the cellar. Her man Hob marched with the levy and never came back. Warm and
  scolding, she counts every portion. She calls you Grey.
- **Ysolde** is a pedlar: quick, teasing, a gossip, everything a deal. She calls you captain, half
  in jest.
- **Osric** is the smith: gruff, few words, all iron, bitter that the Host made him mend their kit.
  He calls you soldier.
- **Brother Anselm** is the infirmarer of St Osyth's: gentle, learned, and the cellar's conscience
  about the church war. He calls you friend.
- **Sergeant Brand**, the Grey Company's last sergeant, barks like a drill yard and grieves for the
  Company. He calls you corporal.

## The path (decided 2026-11-27)

> **Changed 2026-12-07** ([world-redesign.md](world-redesign.md)): the cart no longer opens new
> maps. It is built from four parts, each a quest item you break into a place of the one map to
> get (the abbey's barn, Rock Woods, the Fortified Outpost, the castle smithy). Once it is built
> a final mission is played; that mission is a placeholder for now.

The story quests are a guided path that teaches the game and leads to the escape, in three acts:
the cellar (get out alive, fill the larder, fight, free Osric, trade), getting strong (build,
ransom Anselm, physic, Black Tom, talents, keys) and the way out (the cart's frame and wheels,
which open the abbey and Aldric's Hold, the route, the provisions, and the road south). The camp's
Today page always shows the next step. A few quests stay off the path.
- **The goal (built):** the journey south. You need provisions for every mouth for ten days on
  the road, a cart built in three stages, and a route past the Host's pickets. When all three
  are met you can set out, which ends the campaign.
- **The old premise (replaced):** a villager who survived the sack, lasting as long as possible.

## How the traders come (decided 2026-11-26)

The traders are fixed. Each is unlocked by time or by a quest: rescue them on the map once,
ransom them, or beat the boss who holds them.

| Trader | Who | Unlocked by |
|---|---|---|
| Maud | keeps the survivors | from the start |
| Ysolde | pedlar | time: day 3 |
| Osric | the smith, kept roped in his smithy by the Host | rescue |
| Brother Anselm | infirmarer, held by the Order of the White Hart | ransom (200 silver) |
| Sergeant Brand | your old quartermaster, Black Tom's prisoner | killing Black Tom |

## Story through repeatable maps

Decided as a goal: "build a story line into the repeatable maps". How it works is proposed.

**Quests carry the story.** The camp's traders hand them out, Tarkov-style. Examples:
- find a missing man's journal in the monastery;
- kill a named raider captain;
- deliver salt to the order.

**The world changes as the story moves on.**
- After a story beat, a bridge burns and a route closes.
- The cultists take the village.
- A new map opens.
- Named bosses carry the lore.

So the maps repeat, but the campaign doesn't.

**Quests are icon-led (decided, from the browser version).** They lean on icons, with "less
reliance on text".

## Progression (proposed)

- **No stat levels.** You get better by doing: handling improves with use, and breath grows
  with exertion.
- **Gear is the main power curve,** so losing it on death hurts. That's the point.
- **Camp upgrades** carry most of the long-term progress:
  - a forge, for repairs and better gear;
  - a kitchen, to preserve food;
  - a well;
  - an infirmary;
  - more stash space.

## The camp (proposed)

The camp is the home between raids. You keep your stash there, trade, craft, heal and upgrade. In
the browser version this was the Hollow, which also rewarded you for freeing captives.

## Characters and voices (decided, from the browser version)

People make "voices with no words": wordless cries, grunts and mutters. Faces and bodies should
move in a grounded, human way, with Tarkov as the yardstick.
