class_name FormationSlots
extends RefCounted
## Where the men of a party stand: on the march, each in his place about the leader (PARTY), and in
## a fight, a line shoulder to shoulder across the way to the foe, each man's slot counted from the
## line's middle. The scene fills the slots (Formation, WarbandBridge); this only works them out.

const PARTY := [Vector2(0, 0), Vector2(-1.6, 1.8), Vector2(1.6, 1.8), Vector2(0, 3.4), Vector2(-1.8, 4.2), Vector2(1.8, 4.2), Vector2(0, 5.4),
	Vector2(-3.4, 3.0), Vector2(3.4, 3.0), Vector2(-1.8, 6.4), Vector2(1.8, 6.4), Vector2(0, 7.4)]   # room for a co-op party's (PartyScale.MOST_MEN)
const NO_DIRECTION := 0.01    # a line standing this near its foe has no way to face


## Where the i-th man of a party stands from its middle, metres (x across, y behind the leader).
static func party_offset(i: int) -> Vector2:
	return PARTY[i % PARTY.size()]


## The middle of a line of men.
static func middle(positions: Array[Vector3]) -> Vector3:
	var sum := Vector3.ZERO
	for p in positions:
		sum += p
	return sum / positions.size()


## The way a line faces: flat and unit, from its middle toward its foe; ZERO if it stands on him.
static func facing(middle_at: Vector3, foe_at: Vector3) -> Vector3:
	var dir := foe_at - middle_at
	dir.y = 0.0
	if dir.length() < NO_DIRECTION:
		return Vector3.ZERO
	return dir.normalized()

## The order men stand in across a line facing `dir`, from one flank to the other, so that each keeps
## the side he is already on and nobody walks through another: their indexes in `positions`.
## is already on and nobody walks through another: their indexes in `positions`.
static func across_the_line(positions: Array[Vector3], middle_at: Vector3, dir: Vector3) -> Array[int]:
	var flank := Vector3.UP.cross(dir)
	var order: Array[int] = []
	for i in positions.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return (positions[a] - middle_at).dot(flank) < (positions[b] - middle_at).dot(flank))
	return order


## A man's slot in a line of this many, from the middle: 0 in the middle of an odd line, half a
## step either side of it in an even one, negative to the left.
static func line_slot(place: int, count: int) -> float:
	return place - (count - 1) * 0.5


## The order across a line with one man (his index in `positions`) moved into its middle place, the
## others keeping their order either side of him.
static func into_the_middle(order: Array[int], who: int) -> Array[int]:
	var out: Array[int] = order.duplicate()
	out.erase(who)
	out.insert(int(order.size() / 2.0), who)
	return out
