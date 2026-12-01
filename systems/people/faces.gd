class_name Faces
extends RefCounted
## How each trader looks, in their portrait and held bound in a raid: whose body is theirs
## (forge/people.py makes each trader a person of their own, with a face that moves), their hair
## and beard, and what they wear (forge/wardrobe.py; WornDb).
##
## trader entry:
##   body    their own body (assets/people)        hair, beard   pieces, or "" for none
##   wear    slot -> forged piece
##   idle    the calm move they stand in (MoveBook "ease_" moves)
##   turn    degrees the figure is turned from the camera
##   rest    the mood their face falls back to
##
## A mood is what the face's shapes are held at, 0 to 1 (the shape keys forge/people.py leaves on a
## body); a shape a mood does not name is at rest. The face eases from one mood into the next.

const SHAPES := ["blink_l", "blink_r", "squint", "brow_up_l", "brow_up_r", "brow_down", "brow_inner", "mouth_open", "smile", "frown", "thin"]

const TRADERS := {
	"maud": {"body": "body_maud", "hair": "", "beard": "", "idle": "ease_belt", "turn": 14.0, "rest": "glad",
		"wear": {"head": "wimple", "body": "gown_maud", "legs": "trousers_shoes"}},
	"ysolde": {"body": "body_ysolde", "hair": "", "beard": "", "idle": "ease_show", "turn": 20.0, "rest": "sly",
		"wear": {"head": "headscarf", "body": "gown_ysolde", "legs": "trousers_shoes"}},
	"osric": {"body": "body_osric", "hair": "hair_osric", "beard": "beard_osric", "idle": "ease_fold", "turn": 12.0, "rest": "plain",
		"wear": {"body": "smith_apron", "legs": "trousers_shoes"}},
	"anselm": {"body": "body_anselm", "hair": "hair_anselm", "beard": "", "idle": "ease_belt", "turn": 14.0, "rest": "plain",
		"wear": {"body": "habit", "legs": "trousers_shoes"}},
	"brand": {"body": "body_brand", "hair": "hair_brand", "beard": "beard_brand", "idle": "ease_fold", "turn": 10.0, "rest": "stern",
		"wear": {"body": "gambeson", "legs": "padded_chausses"}},
}

## Someone with no face of their own: the fighting man in plain clothes.
const ANYONE := {"body": "body", "hair": "hair_short", "beard": "", "idle": "ease_stand", "turn": 12.0, "rest": "plain",
	"wear": {"body": "tunic_plain", "legs": "trousers_shoes"}}

const MOODS := {
	"plain": {},
	"glad": {"smile": 0.75, "brow_up_l": 0.3, "brow_up_r": 0.3, "squint": 0.25, "mouth_open": 0.08},
	"stern": {"brow_down": 0.6, "thin": 0.6, "squint": 0.2},
	"sad": {"brow_inner": 0.9, "frown": 0.6},
	"sly": {"brow_up_r": 0.7, "smile": 0.35, "squint": 0.4},
	"angry": {"brow_down": 1.0, "frown": 0.5, "squint": 0.3, "mouth_open": 0.2},
}


## The trader ids that have a face.
static func ids() -> Array[String]:
	var out: Array[String] = []
	for k: String in TRADERS:
		out.append(k)
	return out


## Whether the trader has a face.
static func has(trader_id: String) -> bool:
	return TRADERS.has(trader_id)


## A trader's look entry (see the header); an empty Dictionary for anyone without a face.
static func of(trader_id: String) -> Dictionary:
	var entry: Dictionary = TRADERS.get(trader_id, {})
	return entry


## Someone's look: their own if they are a trader, else anyone's.
static func look_of(who: String) -> Dictionary:
	var entry: Dictionary = TRADERS.get(who, ANYONE)
	return entry


## A mood's shapes; an unknown mood is the plain face.
static func mood(mood_name: String) -> Dictionary:
	var shape: Dictionary = MOODS.get(mood_name, MOODS.plain)
	return shape
