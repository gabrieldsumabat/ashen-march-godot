# Combat

The model is Vermintide: copy its mechanics, never its names, characters or art. It runs at
Ashen March's pace, with fewer, tougher enemies and more depth.

## The player's moves (decided, built)

| Move | How it works |
|---|---|
| Light attacks | A chain of cuts, each weapon its own. Light attacks flow into one another. |
| Heavy attacks | Hold to charge. A heavy grows out of a light wind-up: at its top, the held swing turns into the heavy. While the attack is held the weapon is drawn straight for that heavy, not for the light blow first (`WindUp`). |
| Block | A guard raised with RMB. |
| Push | RMB+LMB shoves enemies back and costs breath. |
| Push attack | An attack straight out of the push. |
| Dodge | Space plus a direction. Each dodge in a row is shorter. |
| Cancel | A wind-up can be cancelled into the guard. |
| Movement | Walk, crouch and jump. The user found dodges went "way too far" at first, so keep movement weighty. |

## Breath

Breath is a 50-point stamina bar (built; more with Vigor).

- **Costs:** every swing, block and push costs breath, and heavier weapons cost more.
- **A swing is paid for as the blow falls** (decided 2026-11-27), yours and the enemy's: winding
  up, holding a heavy and feinting cost nothing. A light is paid when its wind-up ends, a heavy
  when you let it go.
- **Out of breath:** the blow and your recovery from it come slowly, and leave you open.

## Blocking (decided)

- **Coverage:** every side, at a price by the side the blow comes from (decided 2026-12-01,
  replacing "360 degrees with hits to the back costing twice as much"): "Guard should be a 90
  degree cone infront costs 1/2 the block, the sides cost normal and the back 90 degress should
  cost double." The front cone is 45 degrees either side of where you face
  (`BlockRules.side_of`). This is your guard's rule: an enemy's breath is tuned as his guard's
  while he faces his man, so a blow from his front still costs him the whole of a block.
- **A held guard always stops the blow it meets** (2026-12-01). The user found "I'm dying to
  light hits even while holding my guard": a guard without the breath for a blow was beaten
  down and let half the blow through, breath then waited 2.5 s to come back, and blows come
  quicker than that, so every blow after the first got through. An elite's ordinary blow also
  cost more than a full bar (56 for a halberdier, 65 for a knight, of 50), so no guard could
  hold one. Now your guard beaten down still stops that blow, as the browser version's does:
  you lose your breath and stagger for 0.9 s with the guard gone, and that is the opening. An
  enemy's beaten guard still lets half your blow through. From the front a full bar holds any
  man's ordinary blow (`tests/raid/combat/test_breath_rules.gd`).
- **Holding the guard through a blow** brings it up as soon as the blow is spent, as pressing
  it then would: before, a guard pressed during the blow waited out the whole recovery.
- **Parry:** "parrying only working if u face your target". A parry beats even a glinting heavy.
- **Plain guard:** it must stop heavies too, but with consequences (below).
- **Blocked blows (built):** the weapon jolts, sparks fly and you hear a clang. You're shoved
  back according to the attacker's weight, so bigger weapons stagger you more.
- **Broken guard (decided, built):**
  - **Cause:** blocking a yellow (glinting) heavy breaks your guard, and so does taking any heavy
    hit. The blocked one does you no harm.
  - **Effect:** your breath goes to zero and you stagger back for 1.5 s.
  - **Recovery:** breath doesn't start coming back for 2.5 s.

## Enemy attacks (decided)

**A blow reaches as far as the weapon is seen to (2026-12-01).** An enemy's blow lands on whoever
his weapon's tip came to during the strike (`BlowReach`: the tip's furthest flat distance from him
plus a body's half-width, never past his kind's reach), not on anyone inside a fixed radius: a
sword cut reaches about 1.5 m middle to middle, a knife about 1.1 m. He creeps and steps in to
just inside that reach. Your own weapon hits what it is drawn across out to its `view_reach`,
which is now the furthest its drawn tip gets from the eye in its swings (sword 2.0 m, axe 1.6,
spear 2.15), no further, and a weapon on that rig by its own length (`WeaponStats.reach`). His
reach, harm and pace are his weapon's by the same rule as yours (`WeaponStats`), and his footwork in a fight is about your walk, slower for every kilo he
wears (`Burden.fight_speed`).

**Where he stands and when he commits (2026-12-01).** The user found the enemy swinging short
and asked for "a full overhaul on pathing ... and their combat AI". Everything a man does about
distance now goes by the reach of the blow he means to strike next, which he settles before he
strikes it (`RaiderBlows.plan`, `Spacing`, `tests/raid/combat/test_spacing.gd`), not by a figure for
his kind:

- **Footwork** is done in a band from 0.35 m to 1.05 m outside that reach (a sword at about
  1.85 to 2.55 m, a halberd at 2.6 to 3.3 m, where every kind used to stand at 1.9 to 2.6 m);
  a man waiting his turn stands 1.5 m outside it. Holding, a line's place, a captain's, a
  flanker's ring and a harrier's falling back are all measured from the same reach.
- **He commits only from where the blow will land when it falls**, reckoning how far he comes on
  while he winds up and how far his man will have gone by then: on a standing man from about
  half a metre outside his reach, on a man backing away at a walk only from the edge of it.
- **A man who backs away is followed at a run, not at footwork pace**: fast enough to gain a
  metre a second on him, if he can run so fast under what he wears (a knight in plate cannot
  catch a man walking backwards; a levy can). He winds up as he comes. Walking backwards no
  longer makes every blow fall short; a dodge, a guard or a run still does.
- **A blow with no hope of arriving is checked, not swung**: if during the wind-up his man has
  got more than half a metre beyond where the blow will reach (knocked back by another man's
  blow, or away at a run), he lets it go unswung and comes on. A last-moment sidestep or step
  back out of reach still makes him miss: that is your dodge, and he does not take it back.
- **He creeps to a hand inside his reach** (0.2 m, it was 0.05) while he winds up, and believes
  a shorter reach than he knew at once but a longer one only a little: the same cut reaches
  from 1.2 to 1.6 m from one swing to the next, and blows used to fall 2 to 5 cm short.
- **With a table or a wall between you he does not swing across it**: he comes round first.
- The wind-ups, the hang at the top and the fall are as they were: nothing is quicker.

Measured in the arena over 2400 frames (`--passive`, `--retreat`; every blow prints `BLOW`):
on a bot standing still 13 of 14 blows came to it before and 13 of 13 after; on a bot walking
backward from whoever comes near, a levy never got near enough to begin a blow in 35 s before
(and a brute swung once, short), and after, 8 of 8 and 7 of 7 blows landed.

- **Pace:** "slow and deadly rather than fast chip damage."
- **Wind-up:** every attack has one, "so the human has a chance to block before it strikes".
  Heavies glint yellow or red; landing either one breaks your guard.
- **Greatswords and polearms are told like a Stormvermin's blows** (decided 2026-12-01). The
  user found "they take a very small swing that doesnt give the player enough time to react.
  I'm ok with them winding up to the top and then a small pause that totals 0.5-0.75 seconds
  then a fast swing downwards. Refer to Stormvermin as an example." So:
  - **A wide arc:** the weapon is carried back behind the man before it comes: a halberd's head
    up over and behind his right shoulder for the chop, away behind his right side for the
    sweep; a greatsword back behind his head, or past either shoulder. From the top of the
    wind-up to where the blow lands it swings through 108 to 130 degrees (it was 45 to 105).
  - **Gathered, hung, let fall** (`SwingTell`): the wind-up to the top takes 0.4 s for a light
    blow and 0.5 for a heavy, the weapon hangs there 0.12 or 0.2 s, and then falls in 0.16 s. A
    slower man (a knight) takes a little longer, but the gathering and hanging together are
    never under 0.5 s or over 0.75. Measured in the game: a halberdier's light blow is told for
    0.53 s and his heavy for 0.70; a knight's for 0.58 and 0.75. They were 0.30 to 0.38 s for a
    light blow, with no pause, and 0.5 for a heavy.
  - **He still turns to face you** while he gathers and while the weapon hangs, and not once
    it falls, so a sidestep at the last moment takes you out of its way.
  - One-handed weapons keep the pace they had.
- **Movement:** "Their movement can speed up and be more human."

## Wounds (decided, from the browser version)

- **Leg:** a badly hurt (blacked) leg limps and can't run.
- **Left arm:** a hurt left arm makes blocking 50% slower.
- **Right arm:** a hurt right arm makes attacks 20% slower.
- **The Godot version:** has hit zones; the limb penalties still need carrying over.

## Weapons (decided)

Weapons are data. Each one defines its light chain, heavies, push attack, speed, reach, damage,
cleave, stagger and weight, so a new weapon means a new playstyle.

| Weapon | Feel | Weight |
|---|---|---|
| Arming sword | Quick, flowing cuts and a thrust | 1.0 |
| Bearded axe | Slower, hits hard, overhead chops | 1.2 |
| Spear | Reach, thrusts, a lunge | 0.9 |
| Greatsword | Two-handed, wide sweeps both ways | 1.6 |

**Proposed** additions:
- **Maces and hammers:** crush armour.
- **Shields:** a block-heavy style.
- **Throwables:** knives and firepots.
- **Weapon condition:** edges dull and hafts crack, which gives the camp's forge a purpose.

## How a swing should move

The user tuned this cut by cut through many rounds. The sword's left light swing (`diag_l`) and
left heavy (`left_heavy`) are the approved model. Build every new cut to these rules:

1. **The hand stays low:** in the lower part of the view, never up beside the face, and in front
   of the player.
2. **The cut travels in a straight line:** the sword holds its angle and travels along one line.
   The blade must not wheel round between key poses: "Swords cut straight."
3. **The pommel leads:** the fist drives the cut with the blade angled back behind it. The
   blade comes round past the hand only after the blow, in the follow-through.
4. **One grip, wrist in line:** the fist holds one grip through the cut, with the knuckles
   straight on from the forearm. The wrist never bends back or flexes outward, including in the
   follow-through.
5. **A full sweep:** the blade travels as far as the other swings, entering from the screen's edge
   and leaving the screen after the blow.
6. **The fist is not flipped:** the thumb sits on top by the guard, on the inside, and the
   fingers wrap round the outside.
7. **A heavy is wider and more level than its light.** A heavy is never drawn by way of the
   light blow's start: the user found a greatsword's second heavy, from above, "switches to the
   left ... making a very awkward transition before switching back to a top strike"
   (2026-11-30). A held attack waits a moment, in which a quick press is let go, and is then
   drawn straight to where its heavy starts (`WindUp`).
8. **A cut that crosses the body comes home** (2026-12-01): it is spent with the hand near you
   and low, as an arm folds across the chest at the end of a cut. Spent out at arm's length
   the hand drops out of sight while the elbow behind it stands up alone in the bottom of the
   view, and the user found "it throws off the immersion cause the elbow is at an odd angle".
   No elbow comes into view at any moment of any blow (`Stroke`, `tests/view/test_stroke.gd`).
9. **A thrust goes forward** (2026-12-01): the weapon is drawn back along its own line and
   driven home along it, the hand that leads going visibly away from you, and the eye leans in
   with it a little. A spear only swung round to point at its mark did not read as a thrust:
   "it doesnt feel like the moves forward on the jab" (`Stroke.driven`, `Stroke.leant_in`).
10. **Human motion (built):**
   - the blade lags the wrist and whips through;
   - the wind-up overshoots slightly before settling, the weapon turning as fast as the hand goes;
   - momentum carries the follow-through;
   - the hands dip a little on recovery, which is quick at first and settles slowly;
   - the torso coils on the camera.
   All of these scale with weapon weight.

**How to work on swings:**
- Change one cut at a time and measure it: the fist's turn per frame, how well the wrist lines up
  with the forearm, and the blade's travel.
- Then look at slowed frames from the eye, and run `tools/view_watch.gd`: it plays every move
  in the game and says how near the view an elbow comes and how long the view is empty.
- Changing a shared rule globally once broke cuts the user had already approved.
- Since the first-person view was rebuilt (2026-11-30) every cut is four keys in `ViewMoves`,
  one set for each hold, and the user added two rules: a sword always swings edge first, and it
  does not turn over on its way back to the ready. `tests/view/` holds them and
  `tools/view_report.gd` measures them; see "First person" in
  [graphics.md](graphics.md).
- The weapon and arms are drawn through a lens of their own (62 degrees), so a key's place is
  judged in that view, not the game's.
