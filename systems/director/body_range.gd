class_name BodyRange
extends RefCounted
## Which parties stand in the world as men and which the director walks alone (Warband.bodily): a
## party has bodies while a player is near it, or while a party it could fight is near it, so a fight
## anywhere on the map is fought in 3D (the user, 2026-12-05: never on paper). Out of everyone's
## reach and nobody's way it is a dot the director moves, and costs next to nothing.
## Each pair of ranges is wider to keep bodies than to get them, so a party on the edge does not
## come and go.

const GAIN := 100.0        # metres from a player within which a party gets its bodies (130 until 2026-12-07: on the wider map that was half of everyone, and past 100 m of dusk nobody is seen)
const KEEP_MORE := 20.0    # metres further out it keeps them than it gets them
const FOE_GAIN := 30.0     # a party it could fight this near gets bodies before they meet (BanditNerve.NOTICE; Brawls.START_RANGE, twice over in a feud)
const FOE_KEEP := 40.0

const FIGHTING := "fighting"
const PLAYER := "player"
const FOE := "foe"


## Whether a party should stand in the world as men. has_bodies: it has them now; gain: the reach in
## metres from a player (a test run may ask for a shorter one, --body-range); could_fight: (Warband,
## Warband) -> bool, whether two parties could fall on each other at all (by default whether they
## are hostile; the raid adds the hall and the church, as Brawls does).
static func wants_bodies(b: Warband, has_bodies: bool, players: Array[Vector2], bands: Array[Warband], gain := GAIN, could_fight := Callable()) -> bool:
	return why(b, has_bodies, players, bands, gain, could_fight) != ""


## Why a party should stand in the world as men: FIGHTING, PLAYER (one is near), FOE (a party it
## could fight is near), or "" (it should not).
static func why(b: Warband, has_bodies: bool, players: Array[Vector2], bands: Array[Warband], gain := GAIN, could_fight := Callable()) -> String:
	if b.is_gone():
		return ""
	if b.engaged:
		return FIGHTING
	var reach := gain + KEEP_MORE if has_bodies else gain
	for p in players:
		if p.distance_to(b.pos) <= reach:
			return PLAYER
	if b.breaking:
		return ""
	var foe_reach := FOE_KEEP if has_bodies else FOE_GAIN
	for other in bands:
		if other == b or other.is_gone() or other.breaking or other.pos.distance_to(b.pos) > foe_reach:
			continue
		if could_fight.call(b, other) if could_fight.is_valid() else FactionDb.are_hostile(b.faction, other.faction, b.band_no, other.band_no):
			return FOE
	return ""
