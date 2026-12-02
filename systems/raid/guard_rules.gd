class_name GuardRules
extends RefCounted
## What a blocked blow does to the one who blocked it, as in Vermintide: the guard holds, but the
## blow lands like a hit. You are shoved back off your feet and stunned for a moment, with no
## swing and no dodge until you find them again. A heavier weapon hits the guard harder; a heavier
## weapon of your own braces it.

const STUN_LIGHT := 0.4     # seconds rocked by a blocked light blow of an arming sword
const STUN_HEAVY := 0.55    # and by a blocked heavy
const PUSH := 2.6           # m/s of shove from a blocked light blow of an arming sword
const HEAVY_PUSH := 1.9     # a heavy shoves this many times harder
const FROM_BEHIND := 1.3    # caught on the guard from the side or behind: twisted round, rocked more


## Seconds you are stunned. weights: 1 is an arming sword.
static func stun(attacker_weight: float, own_weight: float, heavy: bool, behind := false) -> float:
	var t := (STUN_HEAVY if heavy else STUN_LIGHT) * sqrt(_hit(attacker_weight)) / _brace(own_weight)
	return t * (FROM_BEHIND if behind else 1.0)


## How hard you are shoved back, in m/s.
static func push(attacker_weight: float, own_weight: float, heavy: bool, behind := false) -> float:
	var v := PUSH * _hit(attacker_weight) / _brace(own_weight) * (HEAVY_PUSH if heavy else 1.0)
	return v * (FROM_BEHIND if behind else 1.0)


static func _hit(weight: float) -> float:
	return clampf(weight, 0.6, 2.0)


static func _brace(weight: float) -> float:
	return sqrt(clampf(weight, 0.8, 1.6))


# ------------------------------------------------------------------ a man saving his life
# How an enemy meets a blow he sees coming (the browser version's raid-ai.js): his guard comes up
# by his skill, and the more he is hurt the harder he tries, a man fighting for his life; if not,
# he may step back out of reach. Badly hurt, he fights warily: gives ground more, swings less.

const BLOCK_SKILL := 0.85      # his skill, as a chance to get his guard up
const DESPERATE := 0.45        # added when he is all but dead
const MOST_BLOCK := 0.9
const STEP_BACK_SKILL := 0.35
const STEP_BACK_HURT := 0.25
const WARY_HURT := 0.55        # this much of his life gone, and he fights warily


## hurt: how much of his life is gone, 0..1. shielded: a shield on his arm (SHIELD_BLOCKS).
static func block_chance(skill: float, hurt: float, shielded := false) -> float:
	var c := skill * BLOCK_SKILL + DESPERATE * clampf(hurt, 0.0, 1.0) + (SHIELD_BLOCKS if shielded else 0.0)
	return clampf(c, 0.0, MOST_BLOCK)


## If his guard does not come up, the chance he steps back out of reach.
static func step_back_chance(skill: float, hurt: float) -> float:
	return clampf(skill * STEP_BACK_SKILL + STEP_BACK_HURT * clampf(hurt, 0.0, 1.0), 0.0, 0.6)


## After a swing, the chance he gives ground before the next.
static func give_ground_chance(hurt: float) -> float:
	return 0.3 + (0.4 if hurt >= WARY_HURT else 0.0)


## How much longer he waits for his next swing.
static func patience(hurt: float) -> float:
	return 1.0 + (0.8 if hurt >= WARY_HURT else 0.0)


# ------------------------------------------------------------------ breath: swinging and guarding
# A swing costs the swinger breath by his weapon (ItemDb "stam"), a heavy more than twice a light.
# A blocked blow takes breath from the blocker: a heavy more than twice a light, more from a
# heavier weapon (its weight against an arming sword's), more or less by the side it comes from
# (side_cost), more with a bad arm, and less behind a weapon that guards well (ItemDb "guard":
# 0.65 a longsword, 1.2 a hatchet).

const LIGHT_SWING := 0.75
const HEAVY_SWING := 1.65
const GUARD_LIGHT := 12.0
const GUARD_HEAVY := 26.0
const REFERENCE_KG := 1.2      # an arming sword
const BAD_ARM := 0.25


## Breath a swing costs, from the weapon's stamina figure.
static func swing_cost(weapon_stam: float, heavy: bool) -> float:
	return weapon_stam * (HEAVY_SWING if heavy else LIGHT_SWING)


## Breath a blocked blow takes from the blocker. from_side: what the side it comes from makes of
## the cost (side_cost); 1 is what a block costs.
static func guard_damage(attacker_kg: float, heavy: bool, guard: float, from_side := 1.0, arms_bad := 0) -> float:
	var weight := clampf(attacker_kg / REFERENCE_KG, 0.6, 2.5)
	return (GUARD_HEAVY if heavy else GUARD_LIGHT) * weight * guard * from_side * (1.0 + BAD_ARM * arms_bad)


# ------------------------------------------------------------------ the side a blow comes from
# A raised guard covers every side, at a price by where the blow comes from (decided 2026-12-01):
# from the quarter before you, 45 degrees either side of where you face, it costs half what a
# block costs; from either flank, what a block costs; from the quarter behind you, twice that. A
# kite (ItemDb "flank") covers the left flank as it does the front.
#
# An enemy's guard differs in two things. His breath is tuned as his guard's while he faces his
# man (Raider.TYPES), so a blow from his front costs him the whole of a block. And when his guard
# is beaten down for want of breath, half the blow gets through it; yours still stops the blow it
# met, as a guard smashed aside by a flared heavy does.

const FRONT := "front"
const FLANK := "flank"
const BACK := "back"
const QUARTER := 45.0          # degrees either side of straight ahead, and of straight behind
const SIDE_COST := {"front": 0.5, "flank": 1.0, "back": 2.0}
const BEATEN_LETS := 0.5       # of a blow gets through an enemy's guard as it is beaten down


## The side of a guard a blow comes from: FRONT, FLANK or BACK. facing, to_attacker: flat,
## normalised.
static func side_of(facing: Vector3, to_attacker: Vector3, shield: Dictionary) -> String:
	var ahead := facing.dot(to_attacker)
	var quarter := cos(deg_to_rad(QUARTER))
	if ahead >= quarter:
		return FRONT
	if ahead <= -quarter:
		return BACK
	var on_left := Vector3.UP.cross(facing).dot(to_attacker) > 0.0
	return FRONT if on_left and shield.get("flank", false) else FLANK


## What a blow on a guard costs from that side, as a multiple of what a block costs. yours: the
## guard is a player's, not an enemy's.
static func side_cost(side: String, yours: bool) -> float:
	var cost := float(SIDE_COST[side])
	return cost if yours else maxf(1.0, cost)


## The share of a blow that gets through a guard beaten down for want of breath.
static func through_beaten(yours: bool) -> float:
	return 0.0 if yours else BEATEN_LETS


# ------------------------------------------------------------------ shields
# A shield on the arm takes the blow instead of the weapon: its figure (ItemDb "block": a buckler
# 0.6, a heater 0.35) replaces the weapon's guard, and it opens the parry window (ItemDb "parry",
# seconds added: a buckler 0.15, a kite 0.04). Small shields parry, big ones block: a round shield, a
# kite or a heater can even hold a flared heavy, which breaks any other guard, at a heavy price in
# breath (CRUSH_ON_SHIELD). It needs a hand free (Loadout.shield_in_use). Each blow it takes wears it; worn through, it splits.

const PARRY_WINDOW := 0.2       # seconds after the guard comes up in which a blow is parried
const SHIELD_BLOCKS := 0.2      # a man with a shield gets his guard up this much more often
const SHIELD_PARRIES := 2.0     # and parries this much more often for each second it adds
const MOST_PARRY := 0.85
const SHIELD_WEAR := 0.0016     # condition a shield loses for each point of a blow it stops
const FLANK_COS := 0.3          # a kite counts a blow from this far round on its side as from the front (from_front)
const CRUSH_ON_SHIELD := 2.5   # a flared heavy held on a big shield (ItemDb "holds") costs this many heavies
const CRUSH_DRAIN := 1.5        # a mace (ItemDb "crush") that lands knocks this many times its swing's breath out of a man with no shield


## The parry window behind this shield ({} for none).
static func parry_window(shield: Dictionary) -> float:
	return PARRY_WINDOW + float(shield.get("parry", 0.0))


## What a blocked blow costs, as a multiple: the shield's figure, or the weapon's without one.
static func guard_of(weapon_guard: float, shield: Dictionary) -> float:
	return float(shield.get("block", weapon_guard))


## An enemy's chance to time his guard for a parry, with this shield on his arm.
static func parry_odds(parry_skill: float, shield: Dictionary) -> float:
	return minf(MOST_PARRY, parry_skill + SHIELD_PARRIES * float(shield.get("parry", 0.0)))


## Condition a shield loses stopping a blow of this damage.
static func shield_wear(damage: float) -> float:
	return damage * SHIELD_WEAR


## Whether a blow that lands comes from the front (one from behind lands harder: Fighter). facing,
## to_attacker: flat, normalised. A kite (ItemDb "flank") covers the left side as well.
static func from_front(facing: Vector3, to_attacker: Vector3, shield: Dictionary) -> bool:
	if facing.dot(to_attacker) > 0.17:
		return true
	return shield.get("flank", false) and Vector3.UP.cross(facing).dot(to_attacker) > FLANK_COS


# ------------------------------------------------------------------ footwork in a swing
# A blow plants your feet: you slow to a shuffle while you swing, more for a heavy and a heavier
# weapon, and backing away while you swing halves it again, so nobody fights walking backwards.

const SWING_FEET := {"light": 0.45, "heavy": 0.25, "recover": 0.65}
const FEET_PER_KG := 0.06          # less for each kg of weapon over an arming sword's
const BACKING_AWAY := 0.5


## Your pace in a swing, as a share of your walk. kind: "light", "heavy", "recover", or "" (not
## swinging).
static func footwork(kind: String, weapon_kg: float, backwards: bool) -> float:
	if kind == "":
		return 1.0
	var k := float(SWING_FEET.get(kind, 1.0)) - FEET_PER_KG * maxf(0.0, weapon_kg - REFERENCE_KG)
	return maxf(0.12, k) * (BACKING_AWAY if backwards else 1.0)


# ------------------------------------------------------------------ turning in a swing
# A blow carries you round with it, not the other way: once it is under way you cannot whip it round
# after a man at your side. In a heavy you can hardly turn at all; in a light a little less freely
# than at rest; a longer weapon turns slower still, so a spear swung round no longer sweeps a
# wide arc. Radians a second of turn, by the kind of blow and its part.

const TURN := {
	"light": {"windup": 8.0, "strike": 4.5, "recover": 7.0},
	"heavy": {"windup": 2.5, "strike": 1.0, "recover": 3.0},
}
const TURN_REACH := 2.0        # weapons reaching further than this (view_reach, m) turn slower in proportion


## How fast you can turn, rad/s, in this kind of blow ("light", "heavy") and part of it ("windup",
## "strike", "recover"); INF when you are not swinging. reach: your weapon's, m.
static func turn_rate(kind: String, part: String, reach: float) -> float:
	if not TURN.has(kind) or not (TURN[kind] as Dictionary).has(part):
		return INF
	return float(TURN[kind][part]) * TURN_REACH / maxf(TURN_REACH, reach)


# ------------------------------------------------------------------ breath coming back
# Breath comes back once it has waited: a moment after a swing or a push, longer after a blow or a
# shove taken on the guard (so a guard under blows that keep coming gets nothing back), longest
# after the guard is broken. A raised guard gets it back slowly; a heavy load and hunger slow it
# more.

const BREATH := 50.0           # a man's breath, a full bar of it (enemies have their own, Raider)
const BREATH_BACK := 12.0      # a second, at rest: an empty bar of 50 fills in about four seconds
const GUARDING_BACK := 0.4     # with the guard up
const SPENT_WAIT := 0.7        # seconds before it comes back after a swing or a push
const BATTERED_WAIT := 1.5     # after a blow or a shove taken on the guard
const BROKEN_WAIT := 2.5       # after the guard is broken


## Breath back over dt once the wait is over. recovery: what a heavy load and hunger leave of it.
static func breath_back(guard_up: bool, recovery: float, dt: float) -> float:
	return BREATH_BACK * (GUARDING_BACK if guard_up else 1.0) * recovery * dt


# ------------------------------------------------------------------ shoving: weight against weight
# A shove (RMB with LMB) weighs the shover against the man shoved, each his body and all he wears
# and carries (Burden.BODY_KG + kit): much lighter, he goes down; about as heavy, he is knocked
# back a few steps and staggered; heavier, a step at most; much heavier, he does not move. A raised
# guard takes it on the arms: it costs breath (heavier shovers cost more), braces him one step
# (down becomes knocked back), and if the breath is not there the guard is knocked aside. It is the
# way to wear down a man who will not stop guarding.

const SHOVE_DOWN := 1.08
const SHOVE_AWAY := 0.92
const SHOVE_STEP := 0.8
const SHOVE_BREATH := 25.0     # breath a raised guard loses to a shove from a man of its own weight
const BRACED := {"down": "away", "away": "step", "step": "step", "unmoved": "unmoved"}
const SHOVE_SPEED := {"down": 5.0, "away": 4.5, "step": 2.0, "unmoved": 0.0}   # m/s he is sent back


## What a shove does: "down", "away", "step" or "unmoved". kg: what each wears and carries.
## guarded: he took it on a raised guard, which braces him one step.
static func shove(shover_kg: float, target_kg: float, guarded := false) -> String:
	var r := _heft(shover_kg, target_kg)
	var res := "unmoved"
	if r >= SHOVE_DOWN:
		res = "down"
	elif r >= SHOVE_AWAY:
		res = "away"
	elif r >= SHOVE_STEP:
		res = "step"
	return BRACED[res] if guarded else res


## Breath a shove takes from a raised guard.
static func shove_breath(shover_kg: float, target_kg: float) -> float:
	return SHOVE_BREATH * clampf(_heft(shover_kg, target_kg), 0.6, 1.6)


static func _heft(shover_kg: float, target_kg: float) -> float:
	return (Burden.BODY_KG + shover_kg) / (Burden.BODY_KG + target_kg)


## Whether a blow beats a guard down and comes on through it: a mace's (ItemDb "crush"), on a guard
## held without a shield. A shield holds it.
static func crushes(crush: bool, shield: Dictionary) -> bool:
	return crush and shield.is_empty()


## Whether a man has the breath to begin a blow: all of what it will cost him (swing_cost), never a
## swing he cannot pay for.
static func can_swing(breath: float, cost: float) -> bool:
	return breath >= cost
