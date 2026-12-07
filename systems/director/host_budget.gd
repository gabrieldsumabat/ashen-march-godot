class_name HostBudget
extends RefCounted
## What the Duke can field in a raid: the pressure he puts on the land round his castle (the user,
## 2026-12-03 and 2026-12-06). Each of his parties costs what its template says (FactionDb "cost");
## "most" is the most he may have out at once. It starts fresh and small each raid (START: a patrol
## on the castle road) and only grows: on the raid's ten-minute tick and with every fight his men
## hear (RaidHost), and every party of his that is beaten adds half its cost to it (BEATEN_SHARE), so
## the longer things go on and the more he loses, the more he sends and the stronger. Once what he has standing falls below half of it, he sends a fresh
## wave up to it, no party in it costing more than a third of it (or than his cheapest, while a third
## of it would buy nobody), out of the castle gate.

const START := 4.0
const SEND_BELOW := 0.5        # of the most: below this standing, a fresh wave
const LARGEST_SHARE := 1.0 / 3.0   # of the most: the dearest party a wave may hold
const BEATEN_SHARE := 0.5      # a beaten party adds this share of its cost (the user, 2026-12-05: its full cost and one more grew him into six waves a raid)

var most := START


func _init(start := START) -> void:
	most = start


## What a party of this template costs the Duke.
static func cost_of(template: Dictionary) -> float:
	return float(template.get("cost", 0.0))


## What a party standing in the field counts for: its cost by the share of its men still up.
static func standing_worth(cost: float, alive: int, of: int) -> float:
	return cost * float(alive) / float(maxi(of, 1))


## The dearest party he may send in one wave.
func dearest() -> float:
	return most * LARGEST_SHARE


static func _cheapest(templates: Array) -> float:
	var least := INF
	for t: Dictionary in templates:
		least = minf(least, cost_of(t))
	return least if least < INF else 0.0


## A party of his was beaten: he can field that much more.
func beaten(cost: float) -> void:
	most += cost * BEATEN_SHARE


## The pressure rises by so much (the tick, a fight heard).
func grow(by: float) -> void:
	most += by


## Whether what he has standing is low enough to send a fresh wave.
func wants_more(standing: float) -> bool:
	return standing < most * SEND_BELOW


## The templates of a fresh wave, filling the most from what stands (standing): each one he can still
## afford and no dearer than a third of the most, the dearer the likelier (so the more he has lost, the
## stronger his parties). first: a template to send first if he can afford it (a hunting party to
## avenge a beaten one), "" for none. parties: the most it holds, -1 for as many as fit.
func wave(templates: Array, standing: float, dice: Dice, first := "", parties := -1) -> Array:
	var out := []
	var left := most - standing
	var cap := maxf(dearest(), _cheapest(templates))   # while he may field little, a third of it would buy nobody
	if first != "":
		for t: Dictionary in templates:
			if t.id == first and cost_of(t) <= minf(left, cap):
				out.append(t)
				left -= cost_of(t)
	while parties < 0 or out.size() < parties:
		var fits := templates.filter(func(t: Dictionary) -> bool: return cost_of(t) <= minf(left, cap) and t.id != first)
		if fits.is_empty():
			break
		var t: Dictionary = dice.pick_weighted(fits, fits.map(func(x: Dictionary) -> float: return cost_of(x)))
		out.append(t)
		left -= cost_of(t)
	return out
