# Combat

The model is Vermintide: copy its mechanics, never its names, characters or art. It runs at
Ashen March's pace, with fewer, tougher enemies and more depth.

## The player's moves (decided)

| Move | How it works |
|---|---|
| Light attacks | A chain of cuts, each weapon its own, flowing into one another. |
| Heavy attacks | Hold to charge. While the attack is held the weapon is drawn straight for the heavy, not for the light blow first. |
| Block | A guard raised with RMB. |
| Push | RMB+LMB shoves enemies back and costs breath. |
| Push attack | An attack straight out of the push. |
| Dodge | Space plus a direction. Each dodge in a row is shorter. |
| Cancel | A wind-up can be cancelled into the guard. |
| Movement | Walk, crouch and jump. Dodges went "way too far" at first, so keep movement weighty. |

## Breath

Breath is a 50-point bar, more with Vigor.

- Every swing, block and push costs breath; heavier weapons cost more.
- **Decided:** a swing is paid for as the blow falls, yours and the enemy's. Winding up, holding
  a heavy and feinting cost nothing.
- Out of breath, the blow and your recovery from it come slowly and leave you open.

## Blocking (decided)

- **Coverage:** "Guard should be a 90 degree cone infront costs 1/2 the block, the sides cost
  normal and the back 90 degress should cost double." This is the player's rule; an enemy's
  block from the front costs him the whole of it.
- **A held guard always stops the blow it meets.** Without the breath for it, your guard is
  beaten down: you lose your breath and stagger 0.9 s with the guard gone. An enemy's beaten
  guard lets half your blow through. From the front a full bar holds any man's ordinary blow.
- Holding the guard through a blow brings it up as soon as the blow is spent.
- **Parry:** "parrying only working if u face your target". A parry beats even a glinting heavy.
- **Blocked blows:** the weapon jolts, sparks fly, a clang; you are shoved back by the
  attacker's weight.
- **Broken guard:** blocking a glinting heavy, or taking any heavy hit, breaks your guard. The
  blocked one does no harm. Breath goes to zero, you stagger back 1.5 s, and breath does not
  start coming back for 2.5 s.

## Enemy attacks (decided)

- **Pace:** "slow and deadly rather than fast chip damage."
- **Wind-up:** every attack has one, "so the human has a chance to block before it strikes".
  Heavies glint yellow or red; landing either breaks your guard.
- **Movement:** "Their movement can speed up and be more human." In a fight an enemy's footwork
  is about your walk, slower for every kilo he wears.
- **Reach is the weapon's.** A blow lands on whoever the weapon's tip came to during the strike:
  a sword cut about 1.5 m middle to middle, a knife about 1.1 m. His reach, harm and pace come
  from his weapon by the same rule as yours. Your own weapon hits what it is drawn across, out
  to the furthest its drawn tip gets from the eye.
- **Spacing** goes by the reach of the blow he means to strike next:
  - footwork in a band 0.35 to 1.05 m outside that reach; a man waiting his turn stands 1.5 m
    outside it;
  - he commits only from where the blow will land when it falls, reckoning his own approach and
    his man's movement;
  - a man who backs away is followed at a run, gaining a metre a second if his burden allows (a
    knight in plate cannot catch a man walking backwards; a levy can);
  - a blow with no hope of arriving (his man more than half a metre beyond it) is checked, not
    swung; a last-moment sidestep or step back still makes him miss;
  - he creeps to 0.2 m inside his reach while winding up;
  - he does not swing across a table or a wall: he comes round first.
- **Greatswords and polearms are told like a Stormvermin's blows.** "I'm ok with them winding up
  to the top and then a small pause that totals 0.5-0.75 seconds then a fast swing downwards."
  - A wide arc: the weapon is carried back behind the man and swings through 108 to 130 degrees.
  - Wind-up 0.4 s for a light, 0.5 for a heavy; it hangs 0.12 or 0.2 s, then falls in 0.16 s.
    Gathering and hanging together are never under 0.5 s or over 0.75.
  - He turns to face you while gathering and hanging, not once it falls, so a last-moment
    sidestep takes you out of its way.
  - One-handed weapons keep their pace.

## Wounds (decided, from the browser version)

- A badly hurt leg limps and cannot run.
- A hurt left arm makes blocking 50% slower.
- A hurt right arm makes attacks 20% slower.

## Weapons (decided)

Weapons are data. Each defines its light chain, heavies, push attack, speed, reach, damage,
cleave, stagger and weight, so a new weapon means a new playstyle.

| Weapon | Feel | Weight |
|---|---|---|
| Arming sword | Quick, flowing cuts and a thrust | 1.0 |
| Bearded axe | Slower, hits hard, overhead chops | 1.2 |
| Spear | Reach, thrusts, a lunge | 0.9 |
| Greatsword | Two-handed, wide sweeps both ways | 1.6 |

**Proposed:**
- Maces and hammers crush armour.
- Shields: a block-heavy style.
- Throwables: knives and firepots.
- Weapon condition: edges dull and hafts crack, which gives the camp's forge a purpose.

## How a swing should move (decided)

The sword's left light swing and left heavy are the approved model. Every cut follows these rules:

1. **The hand stays low,** in the lower part of the view and in front of the player.
2. **The cut travels in a straight line.** The blade holds its angle and does not wheel round:
   "Swords cut straight."
3. **The pommel leads:** the fist drives the cut with the blade angled back behind it; the blade
   comes past the hand only in the follow-through.
4. **One grip, wrist in line,** knuckles straight on from the forearm, never bent back or out.
5. **A full sweep:** the blade enters from the screen's edge and leaves it after the blow.
6. **The fist is not flipped:** thumb on top by the guard, inside; fingers round the outside.
7. **A heavy is wider and more level than its light,** and never drawn by way of the light
   blow's start.
8. **A cut that crosses the body comes home,** spent with the hand near and low. No elbow comes
   into view at any moment of any blow: "it throws off the immersion cause the elbow is at an
   odd angle".
9. **A thrust goes forward:** drawn back along its line and driven home along it, the eye
   leaning in a little.
10. **A sword always swings edge first** and does not turn over on its way back to the ready.
11. **Human motion:** the blade lags the wrist and whips through; the wind-up overshoots slightly;
    momentum carries the follow-through; the hands dip a little on recovery; the torso coils on
    the camera. All scale with weapon weight.

The weapon and arms are drawn through a lens of their own (62 degrees), so a pose is judged in
that view. Change one cut at a time: changing a shared rule globally once broke approved cuts.
