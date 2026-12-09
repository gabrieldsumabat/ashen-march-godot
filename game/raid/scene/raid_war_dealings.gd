class_name RaidWarDealings
extends RefCounted
## The holy war as you meet it in a raid (HolyWar, RaidWar): the two men at their bases whom you
## speak to with E, the talk with each (WarTalk) and what comes of it, the Sultan's store tent you
## can set alight, and the word sent to the director while you carry the casket. Only the host's
## raid has it: the quests are the host's.

const SPEAK_AIM := Vector3(0, 1.2, 0)
const STORES_AIM := Vector3(0, 1.0, 0)
const STORES_REACH := 4.5      # how near the store tent you set it alight from
const HEAP := "sack"           # what he lays at your feet when you cannot carry his pay
const BURNT_PIECE := "store_tent_burnt"
const STORES := "sultan_stores"
const FLAME_SIZE := 2.2

var scene: RaidScene
var men := {}                  # side -> WarMan
var talk: WarTalk
var _targets: Array[Dictionary] = []   # what of the war E would act on, as things now stand (_mark_targets)
var _heaps := 0
var _stores_at := Vector3.INF


func _init(raid_scene: RaidScene) -> void:
	scene = raid_scene


func war() -> HolyWar:
	return scene.camp.war


func part() -> RaidWar:
	return scene.director.war if scene.director else null


## The two men at their places, and the store tent as the war left it.
func place() -> void:
	if part() == null or part().war == null:
		return
	for side: String in HolyWar.SIDES:
		if not part().here(side):
			continue
		var at: Vector2 = part().base(side).man_pos
		var man := WarMan.new()
		scene.add_child(man)
		man.build(side)
		man.global_position = scene.ground(at.x, at.y)
		var middle: Vector2 = MapDb.zone_in(scene.raid.map, str(part().base(side).zone)).pos
		man.face(scene.ground(middle.x, middle.y))
		men[side] = man
	var stores: Node3D = scene.world.dress.named.get(STORES) if scene.world and scene.world.dress else null
	if stores:
		_stores_at = stores.global_position
		if STORES in war().fired:
			_char_the_stores(false)
	_mark_targets()


## The screen he speaks through, once the raid's screens are up.
func open_screens(layer: CanvasLayer) -> void:
	talk = WarTalk.new()
	layer.add_child(talk)
	talk.take_asked.connect(_take)
	talk.hand_in_asked.connect(_hand_in)
	talk.gear_asked.connect(_take_gear)
	talk.castle_asked.connect(_agree_to_the_castle)
	talk.buy_asked.connect(_buy)
	talk.sell_asked.connect(_sell)
	talk.closed.connect(_closed)


func talking() -> bool:
	return talk != null and talk.visible


# ------------------------------------------------------------------ what E finds

## What of the war E would act on, each {"kind", "id", "label", "colour", "at"}. Asked every frame:
## the list is made only when the war moves (_mark_targets).
func targets() -> Array[Dictionary]:
	return _targets


## The men who will deal with you and the store tent if a quest wants it burnt, and each man's pip.
func _mark_targets() -> void:
	_targets = []
	if part() == null or part().war == null or (scene.sync and not scene.sync.host):
		return
	for side: String in men:
		var man: WarMan = men[side]
		man.deals(war().deals(side))
		if war().deals(side):
			_targets.append({"kind": "warman", "id": side, "label": "Speak with %s" % HolyWar.MEN[side], "colour": Palette.GOLD, "at": man.global_position + SPEAK_AIM})
	if _may_burn():
		_targets.append({"kind": "burn", "id": STORES, "label": "Set the stores alight", "colour": Palette.EMBER, "at": _stores_at + STORES_AIM, "reach": STORES_REACH})


func act(target: Dictionary) -> void:
	if target.kind == "warman":
		speak(str(target.id))
	elif target.kind == "burn":
		_burn()


# ------------------------------------------------------------------ the talk

func speak(side: String, said := "") -> void:
	var player := scene.player
	player.frozen = true
	player.raise_guard(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	talk.open(side, war(), scene.camp.loadout, said)


func _closed() -> void:
	scene.player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _take(side: String) -> void:
	if not war().take(side):
		return
	part().quest_taken(side)
	_things_changed()
	speak(side)


func _hand_in(side: String) -> void:
	var got := WarDealing.hand_in(war(), side, scene.camp.loadout)
	if not got.done:
		return
	var said := "He takes it." + _told_of(got)
	if got.casket:
		part().casket_handed(side)
		said = "The casket is out of your hands."
	_things_changed()
	speak(side, said)


func _take_gear(side: String) -> void:
	var got := WarDealing.take_gear(war(), scene.camp.loadout)
	_things_changed()
	speak(side, "It is yours." + _told_of(got))


func _agree_to_the_castle(side: String) -> void:
	if war().agree_to_castle():
		part().march_now(side)
	talk.close()


func _buy(side: String, offer: Dictionary) -> void:
	var got := WarDealing.buy(offer, scene.camp.loadout)
	if got.done:
		_things_changed()
		speak(side, "Done." + _told_of(got))


func _sell(side: String) -> void:
	var silver := WarDealing.sell_valuables(scene.camp.loadout)
	_things_changed()
	speak(side, "He counts %d silver into your hand." % silver)


## What he gave, and where it went if you could not carry it. Lays the heap.
func _told_of(got: Dictionary) -> String:
	var names: Array[String] = []
	for pair: Array in got.get("given", []):
		names.append(("%d × " % int(pair[1]) if int(pair[1]) > 1 else "") + ItemDb.display_name(str(pair[0])))
	var out := "" if names.is_empty() else " He gives you: %s." % ", ".join(names)
	var heap: Array[Item] = []
	heap.assign(got.get("heap", []))
	if not heap.is_empty():
		_lay_heap(heap)
		out += " What you could not carry lies at your feet."
	return out


## What will not fit on you, in a sack on the ground beside you.
func _lay_heap(items: Array[Item]) -> void:
	_heaps += 1
	var c := RaidContainer.make("war_heap_%d" % _heaps, HEAP, scene.player.map_pos() + Vector2(0.6, 0.4))
	c.label = "What he gave you"
	c.hold(items)
	scene.raid.containers[c.id] = c
	scene.searching.add_prop(c)


## The war has moved in your hands: who will deal with you, what your quests want marked, what
## lies where, and your kit as you now wear it. (How each side's men look on you is the director's
## to tell them: RaidWar.stances_changed.)
func _things_changed() -> void:
	_mark_targets()
	WarPlaces.lay(scene.raid, war(), scene.camp.owned)
	scene.wanted = wanted(scene.camp)
	scene.searching.refresh_props()
	scene.kit.refresh_gear()


## What the camp's quests want marked, and the war's: the things its quests in hand send you for.
static func wanted(camp: Campaign) -> Dictionary:
	var out: Dictionary = camp.quests.wanted(camp)
	for asked: Array in camp.war.in_hand("hand"):
		out[str(asked[1].item)] = true
	return out


# ------------------------------------------------------------------ the store tent

func _may_burn() -> bool:
	if _stores_at == Vector3.INF or STORES in war().fired:
		return false
	return war().in_hand("burn").any(func(asked: Array) -> bool: return str(asked[1].place) == STORES)


func _burn() -> void:
	war().burned(STORES)
	_char_the_stores(true)
	_mark_targets()
	scene.director.say("The Sultan's stores are burning. Every man in the camp will know whose hand it was.", "threat", FactionDb.MAMLUKS)
	scene.director.hear(Vector2(_stores_at.x, _stores_at.z), "fight")


## The store tent as the fire leaves it; alight: it is burning now.
func _char_the_stores(alight: bool) -> void:
	var dress := scene.world.dress
	var old: Node3D = dress.named.get(STORES)
	if old == null:
		return
	var burnt := ForgedPiece.make(BURNT_PIECE, true)
	burnt.transform = old.transform
	old.get_parent().add_child(burnt)
	old.queue_free()
	dress.named[STORES] = burnt
	if alight:
		var fire := Flame.new()
		scene.add_child(fire)
		fire.setup(_stores_at + Vector3(0, 0.3, 0), FLAME_SIZE)


# ------------------------------------------------------------------ each second

## While you carry the casket the director is told where (RaidWar.casket_carried).
func each_second() -> void:
	if part() == null or part().war == null or (scene.sync and not scene.sync.host):
		return
	if WarDealing.carries(scene.camp.loadout, WarQuests.CASKET) > 0:
		part().casket_carried(scene.player.map_pos())
