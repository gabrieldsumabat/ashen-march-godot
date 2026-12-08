class_name ManLook
extends RefCounted
## How one fighting man differs from the next: his age, the shape of his face, his skin and eyes,
## how his hair is cut and coloured and what beard he wears. The same man (the same number) looks
## the same every time, on every machine of a party.
##   var own := ManLook.of(raider.speaker)
##   ManLook.shapes(own, true)   # the face shapes to set on his body, hair and beard

## The faces forged onto the body as shapes (forge/body.py FACES). "" is the plain face.
const FACES: Array[String] = ["broad", "gaunt", "hawk", "round", "long", "heavy", "young", "worn", "broken", "sharp"]
## The haircuts (forge/people.py MAN_HAIR), each a piece in assets/people. "" is a bald head.
const CUTS: Array[String] = ["hair_short", "hair_cropped", "hair_curly", "hair_trim", "hair_messy", "hair_parted", "hair_page", "hair_bowl", "hair_long", "hair_shaven"]
const THINNING: Array[String] = ["hair_balding", "hair_shaven", ""]
const BEARDS: Array[String] = ["beard_full", "beard_big", "beard_long", "beard_scruffy", "beard_goatee", "beard_moustache"]
const BROWS: Array[String] = ["brows_plain", "brows_b", "brows_c", "brows_d", "brows_e", "brows_f"]
const BROWS_SHADE := 0.8   # brows are a little darker than the hair of the head
const EYES: Array[String] = ["", "brown", "blue", "green", "ice"]   # "" is the body's own grey
const HAIR := {
	"black": Color(0.14, 0.12, 0.11), "dark": Color(0.3, 0.2, 0.13), "brown": Color(0.46, 0.31, 0.2),
	"auburn": Color(0.56, 0.28, 0.15), "red": Color(0.78, 0.34, 0.16), "sandy": Color(0.76, 0.59, 0.37),
	"blond": Color(0.95, 0.8, 0.5), "grey": Color(0.62, 0.61, 0.6), "white": Color(0.95, 0.95, 0.93),
}
const GREYED: Array[String] = ["grey", "grey", "white"]
const COLOURED: Array[String] = ["black", "dark", "dark", "brown", "brown", "auburn", "red", "sandy", "blond"]
const TONES: Array[Color] = [Color(1.0, 1.0, 1.0), Color(1.0, 0.98, 0.96), Color(1.0, 0.9, 0.86), Color(0.96, 0.9, 0.84)]
## A man's time of life: how many men are of it, the skins it may have ("" is the body's own),
## the faces it never has, and how many of its men are grey, thin on top, and bearded.
const AGES := {
	"young": {"share": 0.4, "skins": ["young", "fair"], "never": ["worn"], "grey": 0.0, "thin": 0.08, "bearded": 0.35},
	"grown": {"share": 0.4, "skins": ["", "fair"], "never": [], "grey": 0.15, "thin": 0.25, "bearded": 0.55},
	"old": {"share": 0.2, "skins": ["old"], "never": ["young"], "grey": 0.85, "thin": 0.5, "bearded": 0.65},
}
const PLAIN_SHARE := 0.08       # of all men keep the plain face
const SECOND_MOST := 0.4        # how much of a second face is mixed into a man's own
## The man before he is anyone: the plain face, short brown hair, no beard.
const PLAIN := {"age": "grown", "face": "", "second": "", "second_share": 0.0, "skin": "", "eyes": "", "tone": Color.WHITE,
	"cut": "hair_short", "beard": "", "brows": "brows_plain", "hair": Color(0.46, 0.31, 0.2)}


## who: a number that is his alone (Raider.speaker). Returns {"age", "face", "second",
## "second_share", "skin", "eyes", "tone": Color, "cut", "beard", "brows", "hair": Color}: face
## and second are FACES names, cut, beard and brows pieces, each "" for none.
static func of(who: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who)
	var age := _age(rng.randf())
	var a: Dictionary = AGES[age]
	var faces: Array[String] = []
	for f in FACES:
		if not (a.never as Array).has(f):
			faces.append(f)
	var face := "" if rng.randf() < PLAIN_SHARE else _pick(faces, rng)
	var second := _pick(faces, rng)
	var second_share := rng.randf() * SECOND_MOST
	if second == face:
		second = ""
		second_share = 0.0
	var skins: Array = a.skins
	var out := {"age": age, "face": face, "second": second, "second_share": second_share,
		"skin": str(skins[rng.randi() % skins.size()]), "eyes": _pick(EYES, rng), "tone": TONES[rng.randi() % TONES.size()]}
	out["cut"] = _pick(THINNING if rng.randf() < float(a.thin) else CUTS, rng)
	out["beard"] = _pick(BEARDS, rng) if rng.randf() < float(a.bearded) else ""
	out["hair"] = HAIR[_pick(GREYED if rng.randf() < float(a.grey) else COLOURED, rng)]
	out["brows"] = _pick(BROWS, rng)
	return out


## A man made to order, for looking at one thing at a time: unnamed parts are PLAIN's.
static func made(parts: Dictionary) -> Dictionary:
	var out := PLAIN.duplicate()
	out.merge(parts, true)
	return out


## The face shapes his look sets, as shape -> share, for his body and whatever grows on it.
## jaw_free: nothing he wears closes round his jaw, so his cheeks and jaw take their shape too;
## under a hood only what its opening shows does.
static func shapes(own: Dictionary, jaw_free: bool) -> Dictionary:
	var out := {}
	for pair: Array in [[own.face, 1.0], [own.second, own.second_share]]:
		if str(pair[0]) == "" or float(pair[1]) <= 0.0:
			continue
		out["face_" + str(pair[0])] = float(pair[1])
		if jaw_free:
			out["jaw_" + str(pair[0])] = float(pair[1])
	return out


static func _age(roll: float) -> String:
	for age: String in AGES:
		roll -= float(AGES[age].share)
		if roll < 0.0:
			return age
	return "grown"


static func _pick(from: Array[String], rng: RandomNumberGenerator) -> String:
	return from[rng.randi() % from.size()]
