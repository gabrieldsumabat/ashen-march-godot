class_name StripObjective
extends Objective
## A fight its party won is over: the dead of both sides are stripped where they fell, slowly, the
## best first (weapons and armour before pockets), a piece from each man every PIECE_TIME, until the
## party carries all it can (CARRY_KG and CARRY_PIECES a man) or the bodies are bare. Then it
## leaves by the nearest way out, or goes back to the post it holds (after). What it cannot carry
## stays on the bodies, and you can snatch a piece while they work.

const KIND := "strip"
const PIECE_TIME := 2.5        # seconds a man takes to get a piece off a body
const CARRY_KG := 12.0         # what one man carries away
const CARRY_PIECES := 4
const FIELD := 20.0            # bodies this near the fight are stripped
const TELL_RANGE := 40.0

var at: Vector2                # where the fight it won was
var since: float               # when that fight began: bodies since then are its dead
var reach: float               # bodies this near `at` are stripped
var after: String              # the errand it goes back to after (a guard, a gate, an assault), or "" to leave
var work := 0.0                # pieces under way: one is off a body at each whole


func _init(fought_at: Vector2, began: float, field_reach: float, then: String) -> void:
	kind = KIND
	at = fought_at
	since = began
	reach = field_reach
	after = then


func step(band: Warband, dir: RaidDirector) -> void:
	var bodies := field(band, dir)
	if bodies.is_empty() or full(band):
		_done(band)
		return
	if not band.has_dest and band.pos.distance_to(at) > Warband.ARRIVE:
		band.send(at, Warband.WALK)
	if band.has_dest and not band.arrived():
		return
	if work == 0.0 and dir.near_player(band.pos, TELL_RANGE):
		dir.say("%s are stripping the dead." % band.called(), "info", band.faction)
	work += RaidDirector.STEP * band.alive_count() / PIECE_TIME
	while work >= 1.0:
		work -= 1.0
		if not take_best(bodies, band):
			_done(band)
			return
	work = maxf(work, 0.001)   # under way: the next step does not tell it again


## The fresh bodies of the fight a stripping party won that still hold something it can take.
static func field(band: Warband, dir: RaidDirector) -> Array[RaidContainer]:
	var strip := band.objective as StripObjective
	var out: Array[RaidContainer] = []
	for c: RaidContainer in dir.raid.containers.values():
		if c.kind == "body" and c.born >= strip.since and c.pos.distance_to(strip.at) <= strip.reach and LootObjective.its_to_take(c, band) and _best_on(c, band) != null:
			out.append(c)
	return out


## Whether it can carry no more.
static func full(band: Warband) -> bool:
	return band.loot.size() >= CARRY_PIECES * maxi(1, band.alive_count()) or _carried_kg(band) >= CARRY_KG * maxi(1, band.alive_count())


## Takes the most valuable piece it can still carry off any of these bodies. False if none.
static func take_best(bodies: Array[RaidContainer], band: Warband) -> bool:
	var best: Item = null
	var from: RaidContainer = null
	for c in bodies:
		var it := _best_on(c, band)
		if it and (best == null or it.value() > best.value()):
			best = it
			from = c
	if best == null:
		return false
	var slot := ""
	for s in from.gear:
		if from.gear[s] == best:
			slot = s
	if slot != "":
		from.take_gear(slot)
	else:
		from.grid.remove(best)
	from.rifled = true
	from.changes += 1
	band.loot.append(best)
	band.haul = maxi(band.haul, 1)
	return true


## The most valuable piece on a body that the party can still carry; quest pieces are left.
static func _best_on(c: RaidContainer, band: Warband) -> Item:
	var room := CARRY_KG * maxi(1, band.alive_count()) - _carried_kg(band)
	var best: Item = null
	var pieces: Array = c.gear.values() + c.grid.items()
	for it: Item in pieces:
		if it.def().get("quest", false) or it.weight() > room:
			continue
		if best == null or it.value() > best.value():
			best = it
	return best


static func _carried_kg(band: Warband) -> float:
	var kg := 0.0
	for it in band.loot:
		kg += it.weight()
	return kg


func _done(band: Warband) -> void:
	band.set_objective(after if after != "" else LeaveObjective.KIND)
