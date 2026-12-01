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

- **Coverage:** "should be like vermintide and be 360 degrees with hits to the back costing
  twice as much."
- **Parry:** "parrying only working if u face your target". A parry beats even a glinting heavy.
- **Plain guard:** it must stop heavies too, but with consequences (below).
- **Blocked blows (built):** the weapon jolts, sparks fly and you hear a clang. You're shoved
  back according to the attacker's weight, so bigger weapons stagger you more.
- **Broken guard (decided, built):**
  - **Cause:** blocking a yellow (glinting) heavy breaks your guard, and so does taking any heavy
    hit.
  - **Effect:** your breath goes to zero and you stagger back for 1.5 s.
  - **Recovery:** breath doesn't start coming back for 2.5 s.

## Enemy attacks (decided)

- **Pace:** "slow and deadly rather than fast chip damage."
- **Wind-up:** every attack has one, "so the human has a chance to block before it strikes".
  Heavies glint yellow or red; landing either one breaks your guard.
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
8. **Human motion (built):**
   - the blade lags the wrist and whips through;
   - the wind-up overshoots slightly before settling, the weapon turning as fast as the hand goes;
   - momentum carries the follow-through;
   - the hands dip a little on recovery, which is quick at first and settles slowly;
   - the torso coils on the camera.
   All of these scale with weapon weight.

**How to work on swings:**
- Change one cut at a time and measure it: the fist's turn per frame, how well the wrist lines up
  with the forearm, and the blade's travel.
- Then look at slowed frames from the eye.
- Changing a shared rule globally once broke cuts the user had already approved.
- Since the first-person view was rebuilt (2026-11-30) every cut is four keys in `ViewMoves`,
  one set for each hold, and the user added two rules: a sword always swings edge first, and it
  does not turn over on its way back to the ready. `tests/view/` holds them and
  `tools/view_report.gd` measures them; see "The first-person view, rebuilt" in
  [equipment-graphics-plan.md](equipment-graphics-plan.md).
- The weapon and arms are drawn through a lens of their own (62 degrees), so a key's place is
  judged in that view, not the game's.
