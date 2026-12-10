class_name Treatment
extends RefCounted
## What a medicine does to a body (its ItemDb "fx": bleed, heavy, heal from its pool, frac,
## surgery, pain), why one would do nothing now, and what a body needs first. A bandage stops a
## light bleed and only slows a heavy one; a ligature stops either; a poultice or a salve mends the
## worst hurt from its pool; a splint sets a break; a surgeon's roll brings a ruined limb back,
## smaller than it was; willow or poppy numbs the pain a while.

const SURGERY_KEEPS := 0.85     # of a ruined part's whole, what the needle leaves it
const SURGERY_ORDER := ["belly", "left_leg", "right_leg", "right_arm", "left_arm"]   # the ruined part the needle goes to first, then the next
const POT_MOST := 35.0          # health a pot gives at one use, whatever is left in it
const POT_PARTS := 8            # times a pot goes on to the next worst part at one use, at most
const POT_DRY := 0.5            # health left in what a pot gives below which it is used up
const MENDED_WITHIN := 0.5      # health short of its whole at which a part needs no mending
const VITALS_FIRST := 0.7       # a hurt head or chest counts this much worse than any other part


## Why a medicine would do nothing now, or "" if it would help. fx: the item's "fx".
static func problem(body: Body, fx: Dictionary) -> String:
	if fx.has("bleed") or fx.has("heavy"):
		return "" if body.is_bleeding() else "You are not bleeding."
	if fx.has("heal"):
		for p in Body.PARTS:
			if body.hp[p] > 0.0 and body.hp[p] < body.max_hp[p] - MENDED_WITHIN:
				return ""
		return "Nothing a poultice can mend."
	if fx.has("frac"):
		return "" if body.has_fracture() else "Nothing is broken."
	if fx.has("surgery"):
		for p in Body.LIMBS + ["belly"]:
			if body.ruined(p):
				return ""
		return "No limb needs the needle."
	if fx.has("pain"):
		return ""
	return "That does nothing for a wound."


## Applies a medicine. pool: what is left in the pot (a salve's or poultice's health). Returns
## {"spent": how much of the pool it used, "text": what happened}.
static func apply(body: Body, fx: Dictionary, pool := 0.0) -> Dictionary:
	if fx.has("bleed"):
		var worst := ""
		for p in Body.PARTS:
			if body.light[p] > 0 and (worst == "" or body.light[p] > body.light[worst]):
				worst = p
		if worst != "":
			body.light[worst] = 0
			return {"spent": 1.0, "text": "You bind your %s.%s" % [Body.NAMES[worst], " You are still bleeding elsewhere." if body.is_bleeding() else " The bleeding stops."]}
		for p in Body.PARTS:
			if body.heavy[p]:
				body.heavy[p] = false
				body.light[p] = Body.MAX_LIGHT_BLEEDS
				return {"spent": 1.0, "text": "Linen will not stop a wound like the one in your %s. It slows it. It wants a ligature." % Body.NAMES[p]}
	if fx.has("heavy"):
		for p in Body.PARTS:
			if body.heavy[p] or body.light[p] > 0:
				body.heavy[p] = false
				body.light[p] = 0
				return {"spent": 1.0, "text": "You twist the ligature tight on your %s." % Body.NAMES[p]}
	if fx.has("heal"):
		var left: float = minf(pool, POT_MOST)
		var used := 0.0
		for i in POT_PARTS:
			var worst := _worst_hurt(body)
			if worst == "" or left <= POT_DRY:
				break
			var amount: float = minf(left, body.max_hp[worst] - body.hp[worst])
			body.hp[worst] += amount
			left -= amount
			used += amount
		return {"spent": maxf(1.0, roundf(used)), "text": "It burns, then eases."}
	if fx.has("frac"):
		for p in Body.LIMBS:
			if body.broken[p]:
				body.broken[p] = false
				return {"spent": 1.0, "text": "You set your %s and bind it tight." % Body.NAMES[p]}
	if fx.has("surgery"):
		for p in SURGERY_ORDER:
			if body.ruined(p):
				body.max_hp[p] = roundf(body.max_hp[p] * SURGERY_KEEPS)
				body.hp[p] = 1.0
				body.broken[p] = false
				return {"spent": 1.0, "text": "You sew your %s back into use. It will never be what it was today." % Body.NAMES[p]}
	if fx.has("pain"):
		body.numb = maxf(body.numb, float(fx.pain))
		return {"spent": 1.0, "text": "The pain goes somewhere far away."}
	return {"spent": 0.0, "text": problem(body, fx)}


## What H treats first: heavy bleeds, then bleeds, breaks, ruined limbs, hurts, pain. Returns
## the fx keys in that order of need.
static func needs(body: Body) -> Array[String]:
	var out: Array[String] = []
	var b := body.bleeding()
	if b.y > 0:
		out.append_array(["heavy", "bleed"])
	if b.x > 0:
		out.append_array(["bleed", "heavy"])
	if body.has_fracture():
		out.append("frac")
	for p in Body.LIMBS + ["belly"]:
		if body.ruined(p):
			out.append("surgery")
			break
	if _worst_hurt(body) != "":
		out.append("heal")
	if body.in_pain():
		out.append("pain")
	return out


## The part a poultice should go to first: the most hurt, the head and chest before the rest.
static func _worst_hurt(body: Body) -> String:
	var best := ""
	var best_score := INF
	for p in Body.PARTS:
		if body.hp[p] <= 0.0 or body.hp[p] >= body.max_hp[p] - MENDED_WITHIN:
			continue
		var score: float = body.hp[p] / body.max_hp[p] * (VITALS_FIRST if p == "head" or p == "chest" else 1.0)
		if score < best_score:
			best_score = score
			best = p
	return best
