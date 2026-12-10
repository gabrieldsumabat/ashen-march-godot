class_name GangGround
extends DirectorAide
## Where a gang's party may go in a raid (the user, 2026-12-03 and 2026-12-04): no party but the
## lord's own goes into his hall, and none into the castle, the church the Order and the Sultan
## fight over, or another band's hold (may_go); and those who keep to ground of their own (the
## lord's men in his hall, a band at home in its hold) fall only on a party that comes onto it.

const LORD_CLEAR := 45.0           # metres the Host keeps from the bandit lord in his hall: out of each other's sight
const HALL_ZONE := "reeve_hall"
const HALL_KEEP_OFF := 4.0         # metres past the lord's hall another gang's party keeps


## Whether a place is out of sight of the bandit lord in his hall (or there is no lord there).
func clear_of_lord(at: Vector2) -> bool:
	for b in d.bands:
		if b.in_hall and not b.is_gone() and b.post.distance_to(at) < LORD_CLEAR:
			return false
	return true


## The hall the bandit lord holds (the zone "reeve_hall"), or null if the map has none.
func hall_ground() -> Ground:
	return Ground.of_zone(MapDb.zone_in(d.raid.map, HALL_ZONE))


## Whether a place is inside the lord's hall: his men set on nobody outside it (the user, 2026-12-03).
func in_the_hall(at: Vector2) -> bool:
	var hall := hall_ground()
	return hall != null and hall.holds(at)


## Whether a party may go to a place: a gang's party that is not the lord's own keeps out of his hall,
## and HALL_KEEP_OFF past it (the user, 2026-12-03); every gang's keeps out of the church, which
## the Order and the Sultan's men fight over and the gangs leave to them (the user, 2026-12-04); and
## out of the Duke's castle and every hold but its own.
func may_go(b: Warband, at: Vector2) -> bool:
	if b.faction != FactionDb.BANDITS:
		return true
	for ground in _kept_off(b):
		if ground.holds(at, HALL_KEEP_OFF):
			return false
	return true


## A gang's party sent somewhere in the lord's hall or the church (after you, after a rival, to a
## noise) stops at its edge instead (may_go).
func keep_out_of_the_hall(b: Warband) -> void:
	if not b.has_dest or may_go(b, b.dest):
		return
	for ground in _kept_off(b):
		if ground.holds(b.dest, HALL_KEEP_OFF):
			b.dest = d.clamp_to_map(ground.clear_of(b.dest, b.pos, HALL_KEEP_OFF))


## The places a gang's party keeps out of (may_go): the church, the lord's hall unless it is his, the
## castle, and every hold but its own.
func _kept_off(b: Warband) -> Array[Ground]:
	var out: Array[Ground] = []
	var church := Ground.of_zone(MapDb.church_zone_in(d.raid.map))
	if church:
		out.append(church)
	for side: String in FactionDb.CHURCH_SIDES:   # and the base of each side of the holy war that is still in it
		if d.war.here(side):
			out.append(d.war.ground(side))
	var hall := hall_ground()
	if hall and not b.in_hall:
		out.append(hall)
	var castle := d.host.castle_ground()
	if castle:
		out.append(castle)
	var own := str(d.bandits.hold_of(d.bandits.gang_of(b)).get("id", ""))
	for hold: Dictionary in d.raid.map.get("holds", []):
		if str(hold.id) != own:
			out.append(Ground.of_hold(d.raid.map, hold))
	return out


## Whether two parties may come to blows as far as the ground each keeps goes (Warband.ground): the
## lord's men in his hall, a band at home in its hold and the castle's garrison fall only on a party
## that has come onto their ground; nobody outside draws them out.
func hall_allows(a: Warband, b: Warband) -> bool:
	return on_its_ground(a, b.pos) and on_its_ground(b, a.pos)


## Whether a place is on the ground a party keeps to, or the party keeps to none.
static func on_its_ground(b: Warband, at: Vector2) -> bool:
	return not b.keeps_ground() or b.ground.holds(at)
