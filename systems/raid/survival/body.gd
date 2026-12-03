class_name Body
extends RefCounted
## A body in seven parts, as the browser version had it: head, chest, belly, two arms, two legs,
## each with its own health. Lose the head or the chest and you are dead. A ruined belly or limb
## passes what it takes on to the rest. Cuts and thrusts bleed, lightly (a bandage stops it) or
## heavily (a ligature); blunt blows break limbs (a splint). A surgeon's roll brings a ruined
## limb back, smaller than it was. Painkillers let you ignore broken and ruined limbs a while.

const PARTS := ["head", "chest", "belly", "left_arm", "right_arm", "left_leg", "right_leg"]
const LIMBS := ["left_arm", "right_arm", "left_leg", "right_leg"]
const BASE := {"head": 35.0, "chest": 85.0, "belly": 70.0, "left_arm": 60.0, "right_arm": 60.0, "left_leg": 65.0, "right_leg": 65.0}
const NAMES := {"head": "head", "chest": "chest", "belly": "belly", "left_arm": "left arm", "right_arm": "right arm", "left_leg": "left leg", "right_leg": "right leg"}
const LIGHT_BLEED_PER_SECOND := 0.3
const HEAVY_BLEED_PER_SECOND := 1.05
const MAX_LIGHT_BLEEDS := 1   # a part bleeds once (the user, 2026-12-03): no second bleed on top of the first
const LIMB_PASSES := 1.0      # of what a ruined limb takes, the share the parts still whole take, spread among them
const BELLY_PASSES := 1.5     # and of a ruined belly's
## A cut or thrust can open a bleed only if this much of it got through the armour to the part: a
## light bleed from 10, a heavy one from 20. Chips through plate never bleed a knight out.
const BLEED_FROM := 10.0
const HEAVY_BLEED_FROM := 20.0
const SURGERY_KEEPS := 0.85
const LEG_SLOW := 0.25         # each bad leg takes this much off the pace
const ARM_SLOW := 0.2          # a bad right arm makes blows this much slower
const ARM_WEAK := 0.15         # each bad arm takes this much off a blow and adds it to its recovery
const LEFT_ARM_GUARD := 0.15   # seconds longer a guard takes to come up on a bad left arm
## How many of your body an enemy's is, every part alike, by what he is (for_rank): a plain man
## yours; a lieutenant or a man-at-arms (a raider, a halberdier) half as much again; a knight or a
## boss twice. What he wears does the rest of making him hard to kill.
const SIZES := {"man": 1.0, "lieutenant": 1.5, "man_at_arms": 1.5, "knight": 2.0, "boss": 2.0}
## The kinds who are men-at-arms or knights, whatever their place in the party.
const KIND_RANKS := {"raider": "man_at_arms", "halberdier": "man_at_arms", "knight": "knight",
	"bandit_raider": "man_at_arms", "bandit_lieutenant": "lieutenant", "bandit_boss": "boss",
	"order_man_at_arms": "man_at_arms", "order_halberdier": "man_at_arms", "order_knight": "knight", "royal_mamluk": "knight",
	"host_sergeant": "man_at_arms", "host_man_at_arms": "man_at_arms", "host_halberdier": "man_at_arms", "host_captain": "boss", "host_knight": "knight"}

var hp := {}
var max_hp := {}
var light := {}       # part -> a light bleed (0 or 1; never with a heavy one)
var heavy := {}       # part -> a heavy bleed
var broken := {}      # part -> a broken bone
var numb := 0.0       # seconds left of ignoring pain
var bleed_mult := 1.0  # your hardiness: you bleed this much as fast


func _init(scale := 1.0) -> void:
	for p in PARTS:
		max_hp[p] = BASE[p] * scale
		hp[p] = max_hp[p]
		light[p] = 0
		heavy[p] = false
		broken[p] = false


func is_dead() -> bool:
	return hp.head <= 0.0 or hp.chest <= 0.0


func ruined(part: String) -> bool:
	return hp[part] <= 0.0


func fraction(part: String) -> float:
	return clampf(hp[part] / max_hp[part], 0.0, 1.0)


## A part's health and its whole as whole numbers to show: never more than the whole (hardiness
## makes a part's whole a fraction over its base, 35.4 shown as 35), and a part only just touched
## not yet shown as hurt.
func shown(part: String) -> Vector2i:
	var whole := roundi(max_hp[part])
	return Vector2i(mini(ceili(maxf(hp[part], 0.0)), whole), whole)


func total() -> float:
	var n := 0.0
	for p in PARTS:
		n += maxf(hp[p], 0.0)
	return n


func total_max() -> float:
	var n := 0.0
	for p in PARTS:
		n += max_hp[p]
	return n


## Takes health from one part. A ruined belly or limb passes it on to the parts still whole, spread
## evenly among them: a limb's all of it (the user, 2026-12-03), a belly's half again. So a bleed in a
## ruined limb goes on draining the rest of you until it is treated.
func hurt(part: String, amount: float) -> void:
	if amount <= 0.0:
		return
	var vital := part == "head" or part == "chest"
	if hp[part] <= 0.0:
		if not vital:
			_spread(part, amount * _passed_on(part))
		return
	hp[part] -= amount
	if hp[part] < 0.0:
		var over: float = -hp[part]
		hp[part] = 0.0
		if not vital:
			_spread(part, over * _passed_on(part))


## How much of what a ruined part takes it passes on.
func _passed_on(part: String) -> float:
	return BELLY_PASSES if part == "belly" else LIMB_PASSES


func _spread(from: String, amount: float) -> void:
	var whole := PARTS.filter(func(p: String) -> bool: return p != from and hp[p] > 0.0)
	for p in whole:
		hp[p] = maxf(0.0, hp[p] - amount / whole.size())


## A blow that got through: kind "cut", "pierce" or "blunt". Returns what it did beyond the hurt:
## "heavy_bleed", "bleed", "broken", "ruined". A part has one bleed at most: a heavy one takes the place
## of a light one, and a part already bleeding heavily or lightly opens no light one more.
func wound(part: String, amount: float, kind: String, dice: Dice) -> Array[String]:
	var out: Array[String] = []
	var was_whole: bool = hp[part] > 0.0
	hurt(part, amount)
	if was_whole and hp[part] <= 0.0 and part in LIMBS + ["belly"]:
		out.append("ruined")
	if kind != "blunt":
		if amount >= HEAVY_BLEED_FROM and not heavy[part] and dice.chance((amount - 14.0) / 55.0):
			heavy[part] = true
			light[part] = 0
			out.append("heavy_bleed")
		elif amount >= BLEED_FROM and not heavy[part] and light[part] < MAX_LIGHT_BLEEDS and dice.chance(amount / 48.0):
			light[part] += 1
			out.append("bleed")
	elif part in LIMBS and amount > 12.0 and not broken[part] and dice.chance(0.36):
		broken[part] = true
		out.append("broken")
	return out


## Bleeding over time, and pain relief wearing off.
func tick(dt: float) -> void:
	numb = maxf(0.0, numb - dt)
	for p in PARTS:
		if light[p] > 0:
			hurt(p, LIGHT_BLEED_PER_SECOND * light[p] * bleed_mult * dt)
		if heavy[p]:
			hurt(p, HEAVY_BLEED_PER_SECOND * bleed_mult * dt)


## [light bleeds in all, heavy bleeds in all]
func bleeding() -> Vector2i:
	var l := 0
	var h := 0
	for p in PARTS:
		l += light[p]
		if heavy[p]:
			h += 1
	return Vector2i(l, h)


func numbed() -> bool:
	return numb > 0.0


## How many arms are broken or ruined (none while numbed): each slows your blows and guard.
func arms_bad() -> int:
	if numbed():
		return 0
	return int(broken.left_arm or ruined("left_arm")) + int(broken.right_arm or ruined("right_arm"))


## One arm ("left" or "right") broken or ruined (not while numbed): a bad right arm slows your
## blows, a bad left arm your guard.
func arm_bad(side: String) -> bool:
	if numbed():
		return false
	return broken[side + "_arm"] or ruined(side + "_arm")


## How many legs are broken or ruined (none while numbed): each slows your feet.
func legs_bad() -> int:
	if numbed():
		return 0
	return int(broken.left_leg or ruined("left_leg")) + int(broken.right_leg or ruined("right_leg"))


## The share of the pace bad legs leave: never less than 0.4.
func pace_mult() -> float:
	return maxf(0.4, 1.0 - LEG_SLOW * legs_bad())


## How many times longer a blow takes: slower on a bad right arm.
func swing_slow() -> float:
	return 1.0 + ARM_SLOW if arm_bad("right") else 1.0


## The share of a blow's harm the arms still put into it.
func harm_mult() -> float:
	return 1.0 - ARM_WEAK * arms_bad()


## Seconds longer the guard takes to come up: a bad left arm.
func guard_delay() -> float:
	return LEFT_ARM_GUARD if arm_bad("left") else 0.0


## An enemy's body by his rank (SIZES), all of it times scale (a fever's toll, a grown gang's boss).
static func for_rank(rank: String, scale := 1.0) -> Body:
	return Body.new(float(SIZES.get(rank, 1.0)) * scale)


## The rank his body is sized by: his place in the party (a lieutenant, a boss), or what his kind
## is (a man-at-arms, a knight), whichever is the bigger.
static func rank_of(kind: String, place := "man") -> String:
	var by_kind := str(KIND_RANKS.get(kind, "man"))
	return by_kind if float(SIZES[by_kind]) > float(SIZES.get(place, 1.0)) else place


func in_pain() -> bool:
	if numbed():
		return false
	for p in LIMBS:
		if broken[p] or ruined(p):
			return true
	return ruined("belly")


func has_fracture() -> bool:
	for p in LIMBS:
		if broken[p]:
			return true
	return false


# ------------------------------------------------------------------ treating

## Why a medicine would do nothing now, or "" if it would help. fx: the item's "fx".
func treat_problem(fx: Dictionary) -> String:
	var b := bleeding()
	if fx.has("bleed") or fx.has("heavy"):
		return "" if b.x + b.y > 0 else "You are not bleeding."
	if fx.has("heal"):
		for p in PARTS:
			if hp[p] > 0.0 and hp[p] < max_hp[p] - 0.5:
				return ""
		return "Nothing a poultice can mend."
	if fx.has("frac"):
		return "" if has_fracture() else "Nothing is broken."
	if fx.has("surgery"):
		for p in LIMBS + ["belly"]:
			if ruined(p):
				return ""
		return "No limb needs the needle."
	if fx.has("pain"):
		return ""
	return "That does nothing for a wound."


## Applies a medicine. pool: what is left in the pot (a salve's or poultice's health). Returns
## {"spent": how much of the pool it used, "text": what happened}.
func treat(fx: Dictionary, pool := 0.0) -> Dictionary:
	if fx.has("bleed"):
		var worst := ""
		for p in PARTS:
			if light[p] > 0 and (worst == "" or light[p] > light[worst]):
				worst = p
		if worst != "":
			light[worst] = 0
			var b := bleeding()
			return {"spent": 1.0, "text": "You bind your %s.%s" % [NAMES[worst], " You are still bleeding elsewhere." if b.x + b.y > 0 else " The bleeding stops."]}
		for p in PARTS:
			if heavy[p]:
				heavy[p] = false
				light[p] = MAX_LIGHT_BLEEDS
				return {"spent": 1.0, "text": "Linen will not stop a wound like the one in your %s. It slows it. It wants a ligature." % NAMES[p]}
	if fx.has("heavy"):
		for p in PARTS:
			if heavy[p] or light[p] > 0:
				heavy[p] = false
				light[p] = 0
				return {"spent": 1.0, "text": "You twist the ligature tight on your %s." % NAMES[p]}
	if fx.has("heal"):
		var left: float = minf(pool, 35.0)
		var used := 0.0
		for i in 8:
			var worst := _worst_hurt()
			if worst == "" or left <= 0.5:
				break
			var amount: float = minf(left, max_hp[worst] - hp[worst])
			hp[worst] += amount
			left -= amount
			used += amount
		return {"spent": maxf(1.0, roundf(used)), "text": "It burns, then eases."}
	if fx.has("frac"):
		for p in LIMBS:
			if broken[p]:
				broken[p] = false
				return {"spent": 1.0, "text": "You set your %s and bind it tight." % NAMES[p]}
	if fx.has("surgery"):
		for p in ["belly", "left_leg", "right_leg", "right_arm", "left_arm"]:
			if ruined(p):
				max_hp[p] = roundf(max_hp[p] * SURGERY_KEEPS)
				hp[p] = 1.0
				broken[p] = false
				return {"spent": 1.0, "text": "You sew your %s back into use. It will never be what it was today." % NAMES[p]}
	if fx.has("pain"):
		numb = maxf(numb, float(fx.pain))
		return {"spent": 1.0, "text": "The pain goes somewhere far away."}
	return {"spent": 0.0, "text": treat_problem(fx)}


## The part a poultice should go to first: the most hurt, the head and chest before the rest.
func _worst_hurt() -> String:
	var best := ""
	var best_score := INF
	for p in PARTS:
		if hp[p] <= 0.0 or hp[p] >= max_hp[p] - 0.5:
			continue
		var score: float = hp[p] / max_hp[p] * (0.7 if p == "head" or p == "chest" else 1.0)
		if score < best_score:
			best_score = score
			best = p
	return best


## What H treats first: heavy bleeds, then bleeds, breaks, ruined limbs, hurts, pain. Returns
## the fx keys in that order of need.
func needs() -> Array[String]:
	var out: Array[String] = []
	var b := bleeding()
	if b.y > 0:
		out.append_array(["heavy", "bleed"])
	if b.x > 0:
		out.append_array(["bleed", "heavy"])
	if has_fracture():
		out.append("frac")
	for p in LIMBS + ["belly"]:
		if ruined(p):
			out.append("surgery")
			break
	if _worst_hurt() != "":
		out.append("heal")
	if in_pain():
		out.append("pain")
	return out


# ------------------------------------------------------------------ between raids

## Each part's health as a share of its full health: what the campaign keeps between raids.
func fractions() -> Dictionary:
	var out := {}
	for p in PARTS:
		out[p] = fraction(p)
	return out


## Each part's share of its full health, in PARTS order: what the wire carries (RaidSync).
func shares() -> Array[float]:
	var out: Array[float] = []
	for p in PARTS:
		out.append(fraction(p))
	return out


## Sets each part to its share of full health, in PARTS order; a list too short is left alone.
func take_shares(s: Array) -> void:
	if s.size() < PARTS.size():
		return
	for i in PARTS.size():
		hp[PARTS[i]] = max_hp[PARTS[i]] * clampf(float(s[i]), 0.0, 1.0)


static func from_fractions(f: Dictionary, scale := 1.0) -> Body:
	var b := Body.new(scale)
	for p in PARTS:
		b.hp[p] = b.max_hp[p] * clampf(float(f.get(p, 1.0)), 0.0, 1.0)
	return b
