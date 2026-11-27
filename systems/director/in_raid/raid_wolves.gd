class_name RaidWolves
extends RaidPart
## The wolves in a raid: packs start at the map's dens; a prowling pack that smells a fresh body goes
## to feed on it (FeedObjective); two of a pack dead, or the old wolf who leads it, and the rest run.
## A "wolves" day brings two more packs.

const PACK_BREAKS := 2             # wolves dead before the rest of the pack runs
const SMELL := 80.0                # metres a pack smells a fresh body from
const FRESH := 150.0               # seconds a body stays fresh to a wolf

var eaten := {}                    # bodies the wolves have fed on (FeedObjective)
var _feeding_told := {}


func setup() -> void:
	if d.raid.event != "wolves":
		return
	for i in 2:
		var pack := d.make_band("beasts")
		if pack:
			pack.pos = den()
			d.add(pack)


## Prowling packs that smell a fresh body go to feed on it.
func after_moves() -> void:
	for b in d.bands:
		if b.is_gone() or b.faction != "beasts" or b.engaged or b.breaking or b.objective_kind() != "prowl":
			continue
		var body := _fresh_body(b.pos)
		if body == null:
			continue
		b.feeding = body.id
		b.hunt_point = body.pos
		b.aggression = 1
		b.set_objective("feed")
		if d.near_player(body.pos, 60.0) and not _feeding_told.has(b.id):
			_feeding_told[b.id] = true
			d.say("%s have found the dead, and are feeding." % b.called(), "info", b.faction)


## Two of the pack dead, or the old wolf who led it: the rest run. True if this death broke it.
func pack_breaks(b: Warband, index: int) -> bool:
	if b.faction != "beasts" or not (b.units.size() - b.alive_count() >= PACK_BREAKS or (index == 0 and b.title != "")):
		return false
	b.breaking = true
	b.engaged = false
	d.say("%s break off and slink away into the trees." % b.called(), "good", b.faction)
	return true


## Where a pack starts: one of the map's dens in the woods, or anywhere if it has none.
func den() -> Vector2:
	var dens: Array = d.raid.map.get("dens", [])
	if dens.is_empty():
		return d.clamp_to_map(d.dice.pick(d.patrol_points()))
	return d.clamp_to_map(d.dice.pick(dens).pos + Vector2(d.dice.range_f(-3, 3), d.dice.range_f(-3, 3)))


## The nearest body that fell lately and the wolves have not had, within SMELL (never a wolf's).
func _fresh_body(at: Vector2) -> RaidContainer:
	var best: RaidContainer = null
	for c: RaidContainer in d.raid.containers.values():
		if c.kind != "body" or eaten.has(c.id) or d.raid.elapsed - c.born > FRESH or c.label.begins_with(FactionDb.unit_name("wolf")):
			continue
		if c.pos.distance_to(at) <= SMELL and (best == null or c.pos.distance_to(at) < best.pos.distance_to(at)):
			best = c
	return best
