class_name Ground
extends RefCounted
## A round piece of the map that a party keeps to, or keeps out of: its middle and how far it
## reaches. A party or a man that keeps to none has null.

const ZONE_REACH := 8.0      # metres a zone reaches that does not say (a church)
const AT_THE_MIDDLE := 0.1   # metres: nearer the middle than this, a place lies no way out from it
const CLEAR := 1.0           # metres beyond the edge that a place moved off it is put

var pos: Vector2
var radius: float


func _init(middle: Vector2, reach: float) -> void:
	pos = middle
	radius = reach


## A zone of the map (MapDb.zone_in) and `past` metres beyond it, or null for no zone.
static func of_zone(zone: Dictionary, past := 0.0) -> Ground:
	return null if zone.is_empty() else Ground.new(zone.pos, float(zone.get("radius", ZONE_REACH)) + past)


## A bandits' hold (MapDb.hold_in): round its zone where the map draws one, else round the hold itself.
static func of_hold(map: Dictionary, hold: Dictionary) -> Ground:
	return Ground.new(MapDb.zone_in(map, str(hold.id)).get("pos", hold.pos), float(hold.radius))


## Whether a place is on it, or within `past` metres of its edge.
func holds(at: Vector2, past := 0.0) -> bool:
	return at.distance_to(pos) <= radius + past


## A place moved off it, to just clear of `past` metres beyond its edge: out the way the place lies
## from the middle, or for a place at the very middle, the way `from` lies.
func clear_of(at: Vector2, from: Vector2, past: float) -> Vector2:
	var off := at - pos
	if off.length() < AT_THE_MIDDLE:
		off = from - pos
	return pos + off.normalized() * (radius + past + CLEAR)
