class_name WarWindows
extends RefCounted
## The holy war's windows of stained glass, one for each of its quests (WarQuests "window"), the
## assault, the kit given and the road to the castle, drawn with the story's own glazier
## (StoryPictures.Glazier) and shown when a side's man speaks to you (WarTalk). The Order is in
## ivory with a red cross, the Sultan's men in saffron and gold, you in the Grey Company's grey.

const KINDS: Array[String] = ["war_bread", "war_pickets", "war_standard", "war_fire", "war_captain", "war_casket", "war_gift",
	"war_foragers", "war_keys", "war_book", "war_marshal", "war_assault", "war_kit", "war_castle"]
const GROUND := StoryPictures.GROUND
const WIDE := StoryPictures.WIDE
const IVORY := StoryPictures.IVORY
const RUBY := StoryPictures.RUBY
const GOLD := StoryPictures.GOLD
const AMBER := StoryPictures.AMBER
const GREY := StoryPictures.GREY
const STEEL := StoryPictures.STEEL
const EMERALD := StoryPictures.EMERALD
const SAPPHIRE := StoryPictures.SAPPHIRE
const TIMBER := StoryPictures.TIMBER
const DAY := [Color("8fc0e8"), Color("d8ecf4")]
const DUSK := [Color("e86a3a"), Color("f4b060")]
const NIGHT := [Color("1e2a5a"), Color("3a4a8a")]
const HEATH := [Color("8a7a3a"), Color("b09a4a")]
const GRASS := [Color("3f9a55"), Color("7ab04a")]
const STONE := [Color("7a7468"), Color("5a554c")]


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func draw(q: StoryPictures.Glazier, kind: String) -> void:
	match kind:
		"war_bread":
			_bread(q)
		"war_pickets":
			_pickets(q)
		"war_standard":
			_standard(q)
		"war_fire":
			_fire(q)
		"war_captain":
			_duel(q, AMBER, {"helm": true, "sword_up": true, "arm": "up", "cloak": RUBY, "shield": GOLD, "device": RUBY}, "the Emir's captain", true)
		"war_casket":
			_casket(q)
		"war_gift":
			_gift(q)
		"war_foragers":
			_foragers(q)
		"war_keys":
			_keys(q)
		"war_book":
			_book(q)
		"war_marshal":
			_duel(q, IVORY, {"helm": true, "sword_up": true, "arm": "up", "cloak": IVORY.darkened(0.15), "shield": IVORY, "device": RUBY, "kite": true}, "the Marshal", false)
		"war_assault":
			_assault(q)
		"war_kit":
			_kit(q)
		"war_castle":
			_castle(q)


## What a figure is seen in: his side's usual, with this one's own over it (null takes a thing away).
static func _dress(as_seen: Dictionary, what: Dictionary) -> void:
	as_seen.merge(what, true)
	for k: String in as_seen.keys():
		if as_seen[k] == null:
			as_seen.erase(k)


static func _you(q: StoryPictures.Glazier, p: Vector2, facing: float, what := {}) -> void:
	var as_seen := {"helm": true, "cloak": GREY.darkened(0.3)}
	_dress(as_seen, what)
	q.man(p, 0.31, facing, GREY, as_seen)


static func _brother(q: StoryPictures.Glazier, p: Vector2, facing: float, what := {}) -> void:
	var as_seen := {"helm": true, "shield": IVORY, "device": RUBY, "kite": true}
	_dress(as_seen, what)
	q.man(p, 0.32, facing, IVORY, as_seen)


static func _mamluk(q: StoryPictures.Glazier, p: Vector2, facing: float, what := {}) -> void:
	var as_seen := {"helm": true, "shield": GOLD, "device": RUBY}
	_dress(as_seen, what)
	q.man(p, 0.31, facing, AMBER, as_seen)


## A casket of gilt banded with enamel, its foot at p.
static func _chest(q: StoryPictures.Glazier, p: Vector2, wide: float) -> void:
	var high := wide * 0.6
	q.box(Rect2(p.x - wide / 2.0, p.y - high, wide, high), GOLD, 1.0, 0.5)
	for along: float in [-0.3, 0.3]:
		q.box(Rect2(p.x + along * wide - wide * 0.06, p.y - high, wide * 0.12, high), SAPPHIRE, 0.6)
	q.roundel_pane(Vector2(p.x, p.y - high * 0.5), wide * 0.09, IVORY, 0.6, 0.6)


static func _bread(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, DAY[0], DAY[1])
	q.land(GROUND, GRASS[0], GRASS[1])
	q.church(Vector2(0.34, GROUND), 0.58)
	q.masonry(Rect2(0.62, GROUND - 0.2, 0.46, 0.2), STONE[0], STONE[1])
	q.scroll("St Osyth's", Vector2(1.38, 0.28), 0.05)
	_brother(q, Vector2(1.2, GROUND), 1.0, {"arm": "give", "shield": null})
	_you(q, Vector2(1.42, GROUND), -1.0, {"arm": "give"})
	q.barrel(Vector2(1.56, GROUND), 0.13)
	q.roundel(Vector2(1.31, GROUND - 0.2), 0.035, Color("c9a044"))
	for i in 3:
		_brother(q, Vector2(0.72 + i * 0.12, GROUND), 1.0, {"spear": 1.5})


static func _pickets(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, DUSK[0], DUSK[1])
	q.land(GROUND, HEATH[0], HEATH[1])
	q.tent(Vector2(0.24, GROUND), 0.2, AMBER, RUBY)
	q.banner(Vector2(0.46, GROUND), 0.5, AMBER, RUBY, "pale")
	for i in 3:
		_mamluk(q, Vector2(0.66 + i * 0.13, GROUND), 1.0, {"spear": 1.45})
	_mamluk(q, Vector2(1.12, GROUND + 0.04), 1.0, {"fallen": true})
	_you(q, Vector2(1.36, GROUND), -1.0, {"sword_up": true, "arm": "up"})
	q.scroll("the heath", Vector2(1.44, 0.3), 0.05)


static func _standard(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, NIGHT[0], NIGHT[1])
	for star: Array in [[0.2, 0.2], [0.5, 0.3], [1.3, 0.18], [1.6, 0.3], [0.9, 0.14]]:
		q.star(Vector2(star[0], star[1]), 0.012)
	q.land(GROUND, HEATH[0].darkened(0.3), HEATH[1].darkened(0.3))
	q.tent(Vector2(0.5, GROUND), 0.46, AMBER, RUBY)
	q.banner(Vector2(0.92, GROUND), 0.62, AMBER, Color("2a2420"), "pale")
	q.fire(Vector2(1.16, GROUND - 0.02), 0.12)
	_mamluk(q, Vector2(0.2, GROUND), 1.0, {"spear": 1.4})
	_you(q, Vector2(1.04, GROUND), -1.0, {"hood": GREY.darkened(0.4), "helm": false, "arm": "up"})
	q.scroll("the Emir's standard", Vector2(1.4, 0.3), 0.05)


static func _fire(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, NIGHT[0], NIGHT[1])
	q.land(GROUND, HEATH[0].darkened(0.3), HEATH[1].darkened(0.3))
	q.tent(Vector2(0.3, GROUND), 0.22, AMBER, RUBY)
	q.tent(Vector2(0.86, GROUND), 0.34, Color("c8b890"), AMBER)
	q.fire(Vector2(0.8, GROUND - 0.3), 0.3)
	q.fire(Vector2(0.98, GROUND - 0.24), 0.2)
	q.barrel(Vector2(1.1, GROUND), 0.12)
	_you(q, Vector2(1.26, GROUND), -1.0, {"torch": true, "arm": "up", "helm": false, "hood": GREY.darkened(0.4)})
	_mamluk(q, Vector2(1.56, GROUND), -1.0, {"running": true, "arm": "give", "shield": null})
	q.scroll("the stores", Vector2(1.42, 0.26), 0.05)


## You and a named man of the other side, blades up, on the heath (the Emir's captain) or among
## the fields (the Marshal).
static func _duel(q: StoryPictures.Glazier, tunic: Color, his: Dictionary, named: String, heath: bool) -> void:
	q.quarries(0.0, GROUND, DAY[0], DAY[1])
	if heath:
		q.land(GROUND, HEATH[0], HEATH[1])
		q.house(Vector2(0.2, GROUND), 0.26, true)
		q.house(Vector2(0.42, GROUND), 0.22, false)
	else:
		q.fields(GROUND)
		q.cart(Vector2(0.3, GROUND - 0.06), 0.3)
	q.man(Vector2(0.8, GROUND), 0.36, 1.0, tunic, his)
	_you(q, Vector2(1.1, GROUND), -1.0, {"sword_up": true, "arm": "up", "shield": STEEL, "device": GREY.darkened(0.4)})
	for i in 2:
		q.man(Vector2(1.42 + i * 0.12, GROUND + 0.04), 0.3, 1.0, tunic.darkened(0.1), {"fallen": true, "helm": true})
	q.scroll(named, Vector2(1.36, 0.28), 0.05)


static func _casket(q: StoryPictures.Glazier) -> void:
	q.masonry(Rect2(0.0, 0.0, WIDE, 1.0), Color("4a4038"), Color("362e28"))
	var room := Rect2(0.34, 0.16, 1.1, 0.68)
	q.vault(room, Vector2(room.position.x + room.size.x * 0.5, room.position.y + 0.3), Color("f4d070"), Color("c8862a"))
	_chest(q, Vector2(room.position.x + room.size.x * 0.5, room.end.y - 0.05), 0.3)
	q.candle(Vector2(room.position.x + 0.3, room.end.y))
	q.candle(Vector2(room.end.x - 0.3, room.end.y))
	_you(q, Vector2(room.position.x + 0.16, room.end.y), 1.0, {"arm": "give"})
	q.scroll("the casket", Vector2(room.position.x + room.size.x * 0.5, room.position.y + 0.12), 0.05)


static func _gift(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, DAY[0], DAY[1])
	q.land(GROUND, HEATH[0], HEATH[1])
	q.tent(Vector2(0.36, GROUND), 0.44, AMBER, RUBY)
	q.banner(Vector2(0.74, GROUND), 0.56, AMBER, Color("2a2420"), "pale")
	q.tent(Vector2(1.56, GROUND), 0.2, Color("c8b890"), AMBER)
	q.man(Vector2(0.98, GROUND), 0.32, 1.0, AMBER, {"gown": true, "hood": GOLD, "arm": "give"})
	_you(q, Vector2(1.2, GROUND), -1.0, {"arm": "give"})
	q.roundel(Vector2(1.09, GROUND - 0.2), 0.035, Color("e8b030"))
	q.scroll("the Sultan's camp", Vector2(1.34, 0.28), 0.05)


static func _foragers(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, DAY[0], DAY[1])
	q.fields(GROUND)
	q.house(Vector2(0.2, GROUND), 0.3, false)
	q.cart(Vector2(0.62, GROUND - 0.06), 0.3)
	for i in 3:
		_brother(q, Vector2(0.86 + i * 0.13, GROUND), 1.0, {"spear": 1.5})
	_you(q, Vector2(1.46, GROUND), -1.0, {"sword_up": true, "arm": "up"})
	q.scroll("the foragers", Vector2(1.36, 0.28), 0.05)


static func _keys(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, NIGHT[0], NIGHT[1])
	q.land(GROUND, GRASS[0].darkened(0.4), GRASS[1].darkened(0.4))
	q.masonry(Rect2(0.3, GROUND - 0.46, 0.7, 0.46), STONE[0], STONE[1])
	q.box(Rect2(0.56, GROUND - 0.3, 0.16, 0.3), Color("2a2018"))
	q.box(Rect2(0.82, GROUND - 0.34, 0.1, 0.14), Color("f4d070"), 1.0, 0.7)
	_brother(q, Vector2(1.5, GROUND), -1.0, {"spear": 1.5})
	_you(q, Vector2(1.14, GROUND), -1.0, {"helm": false, "hood": GREY.darkened(0.4), "arm": "give"})
	q.roundel(Vector2(1.03, GROUND - 0.2), 0.04, Color("8a8478"))
	for k in 3:
		q.came([Vector2(1.03 + (k - 1) * 0.022, GROUND - 0.16), Vector2(1.03 + (k - 1) * 0.034, GROUND - 0.08)], 0.9)
	q.scroll("the keys of St Osyth", Vector2(1.36, 0.26), 0.05)


static func _book(q: StoryPictures.Glazier) -> void:
	q.masonry(Rect2(0.0, 0.0, WIDE, 1.0), Color("4a4038"), Color("362e28"))
	var room := Rect2(0.3, 0.18, 1.18, 0.66)
	q.vault(room, Vector2(room.position.x + 0.82, room.position.y + 0.3), Color("f4d070"), Color("c8862a"))
	var desk := Vector2(room.position.x + 0.82, room.end.y)
	q.box(Rect2(desk.x - 0.14, desk.y - 0.2, 0.28, 0.2), TIMBER)
	q.box(Rect2(desk.x - 0.1, desk.y - 0.27, 0.2, 0.07), RUBY.darkened(0.2), 0.8)
	q.box(Rect2(desk.x - 0.085, desk.y - 0.265, 0.17, 0.05), IVORY, 0.5, 0.6)
	q.candle(Vector2(desk.x + 0.26, room.end.y))
	_you(q, Vector2(room.position.x + 0.4, room.end.y), 1.0, {"helm": false, "hood": GREY.darkened(0.4), "arm": "give"})
	q.scroll("the sacristan's book", Vector2(room.position.x + room.size.x * 0.5, room.position.y + 0.1), 0.05)


static func _assault(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, DUSK[0], DUSK[1])
	q.land(GROUND, HEATH[0], HEATH[1])
	q.banner(Vector2(0.2, GROUND), 0.62, IVORY, RUBY, "pale")
	q.banner(Vector2(1.58, GROUND), 0.62, AMBER, Color("2a2420"), "pale")
	for i in 4:
		_brother(q, Vector2(0.34 + i * 0.11, GROUND), 1.0, {"spear": 1.5 + 0.06 * (i % 2)})
	for i in 4:
		_mamluk(q, Vector2(1.44 - i * 0.11, GROUND), -1.0, {"spear": 1.45 + 0.06 * (i % 2)})
	_chest(q, Vector2(0.89, GROUND - 0.3), 0.16)
	q.fire(Vector2(0.89, GROUND - 0.02), 0.14)
	q.scroll("they come for it", Vector2(0.89, 0.2), 0.05)


static func _kit(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, DAY[0], DAY[1])
	q.sun(Vector2(0.52, 0.3), 0.07, 14, GOLD, Color("f8e08a"))
	q.land(GROUND, GRASS[0], GRASS[1])
	q.banner(Vector2(0.3, GROUND), 0.6, IVORY, RUBY, "pale")
	q.banner(Vector2(1.48, GROUND), 0.6, AMBER, Color("2a2420"), "pale")
	q.man(Vector2(0.7, GROUND), 0.36, 1.0, IVORY, {"helm": true, "arm": "give", "cloak": IVORY.darkened(0.15)})
	_you(q, Vector2(1.08, GROUND), -1.0, {"arm": "give"})
	q.helm_only(Vector2(0.89, GROUND - 0.22), 0.34)
	q.scroll("what was owed", Vector2(0.89, 0.2), 0.05)


static func _castle(q: StoryPictures.Glazier) -> void:
	q.quarries(0.0, GROUND, DUSK[0], DUSK[1])
	q.land(GROUND, GRASS[0].darkened(0.2), GRASS[1].darkened(0.2))
	q.masonry(Rect2(1.0, GROUND - 0.4, 0.56, 0.4), STONE[0], STONE[1])
	q.masonry(Rect2(1.0, GROUND - 0.52, 0.14, 0.12), STONE[0].lightened(0.1), STONE[1])
	q.masonry(Rect2(1.42, GROUND - 0.52, 0.14, 0.12), STONE[0].lightened(0.1), STONE[1])
	q.box(Rect2(1.22, GROUND - 0.2, 0.12, 0.2), Color("2a2018"))
	q.banner(Vector2(1.07, GROUND - 0.52), 0.14, RUBY, GOLD, "crown")
	for i in 4:
		_brother(q, Vector2(0.2 + i * 0.11, GROUND), 1.0, {"spear": 1.5})
	_you(q, Vector2(0.72, GROUND), 1.0, {"sword_up": true, "arm": "up"})
	q.scroll("the Duke's castle", Vector2(0.5, 0.24), 0.05)
