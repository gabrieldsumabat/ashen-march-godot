class_name HostBudget
extends RefCounted
## What the Duke can field in a raid: the pressure he puts on the land round his castle (the user,
## 2026-12-03 and 2026-12-06). Each of his parties costs what its template says (FactionDb "cost");
## "most" is the most he may have out at once. It starts fresh each raid (START: enough for three
## patrols on the roads and three guard parties) and only grows: on the raid's ten-minute tick and
## with every fight his men hear (RaidHost), and every party of his that is beaten adds half its
## cost to it (BEATEN_SHARE), so the longer things go on and the more he loses, the more he sends
## and the stronger. Once what he has standing falls below half of it, or the tick has raised it, he
## sends a fresh wave up to it, no party in it costing more than a third of it (or than his
## cheapest, while a third of it would buy nobody), out of the castle gate.
## He keeps a hierarchy among his parties (the user, 2026-12-07): each template stands on a rung
## (FactionDb "level": patrols lowest, a knight's lance highest), and he buys a party of a rung only
## while RUNG_NEEDS parties of the rung below it stand in the field.

const START := 16.0            # 4 until 2026-12-07: the user wants his patrols and guards out from the start
const RUNG_NEEDS := 2          # parties of the rung below that must stand before he buys one of a rung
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


## The rung of his ladder a template stands on: 1 is his patrols.
static func rung_of(template: Dictionary) -> int:
	return int(template.get("level", 1))


## Whether he may buy a party of a template: it is of his lowest rung, or RUNG_NEEDS parties of the
## rung below it stand in the field. rungs: rung -> his parties standing on it.
static func rung_open(template: Dictionary, rungs: Dictionary) -> bool:
	var rung := rung_of(template)
	return rung <= 1 or int(rungs.get(rung - 1, 0)) >= RUNG_NEEDS


## Whether what he has standing is low enough to send a fresh wave.
func wants_more(standing: float) -> bool:
	return standing < most * SEND_BELOW


## The templates of a fresh wave, filling the most from what stands (standing): each one he can still
## afford, no dearer than a third of the most and of a rung open to him (rung_open: the parties of
## the wave itself count as standing for those after them), the dearer the likelier (so the more he
## has lost, the stronger his parties). first: a template to send first if he can afford it and its
## rung is open (a hunting party to take up a lost guard's place), "" for none. parties: the most it holds,
## -1 for as many as fit. rungs: rung -> his parties standing on it now.
func wave(templates: Array, standing: float, dice: Dice, first := "", parties := -1, rungs := {}) -> Array:
	var out := []
	var left := most - standing
	var cap := maxf(dearest(), _cheapest(templates))   # while he may field little, a third of it would buy nobody
	var on := rungs.duplicate()
	if first != "":
		for t: Dictionary in templates:
			if t.id == first and cost_of(t) <= minf(left, cap) and rung_open(t, on):
				out.append(t)
				left -= cost_of(t)
				on[rung_of(t)] = int(on.get(rung_of(t), 0)) + 1
	while parties < 0 or out.size() < parties:
		var fits := templates.filter(func(t: Dictionary) -> bool: return cost_of(t) <= minf(left, cap) and t.id != first and rung_open(t, on))
		if fits.is_empty():
			break
		var t: Dictionary = dice.pick_weighted(fits, fits.map(func(x: Dictionary) -> float: return cost_of(x)))
		out.append(t)
		left -= cost_of(t)
		on[rung_of(t)] = int(on.get(rung_of(t), 0)) + 1
	return out
