class_name ArenaWatch
extends RefCounted
## --watch: you stand by, no blow can touch you, and the number keys bring parties out to fight each
## other (the user, 2026-12-02), each dressed as a raid dresses it (Muster) and fought the raid's way
## (PartyFight: foes afresh twice a second, parts, the line about a knight, a royal mamluk's duel).
##   1  the Order of the White Hart: a knight, two men-at-arms, a halberdier
##   2  the Sultan's men: a royal mamluk and four or five halqa
##   3  a squad of the Duke's Host
##   4-9  a party of each bandit gang: brutes, knifemen, deserters, rabble, crows, fenmen
##   0  clears the field
## Each party that falls, and how long it lasted, is printed (WATCH lines) and shown.

const KEYS := {
	KEY_1: {"label": "Order of the White Hart", "faction": "order", "template": "lance"},
	KEY_2: {"label": "the Sultan's men", "faction": "mamluks"},
	KEY_3: {"label": "the Duke's Host", "faction": "host", "template": "squad"},
	KEY_4: {"label": "brutes", "faction": "bandits", "style": "brutes"},
	KEY_5: {"label": "knifemen", "faction": "bandits", "style": "knifemen"},
	KEY_6: {"label": "deserters", "faction": "bandits", "style": "deserters"},
	KEY_7: {"label": "rabble", "faction": "bandits", "style": "rabble"},
	KEY_8: {"label": "crows", "faction": "bandits", "style": "crows"},
	KEY_9: {"label": "fenmen", "faction": "bandits", "style": "fenmen"},
}
const KEY_LIST := "1 Order   2 Mamluks   3 Host   4 brutes   5 knifemen   6 deserters   7 rabble   8 crows   9 fenmen   0 clear"
const FOES_EVERY := 0.5
const ROLES_EVERY := 1.0
const COMES_FROM := 9.0        # metres from the middle of the field each party comes out
const FILE_SPACING := 1.4
const SIDES := 6               # the places round the field parties come out at, in turn
const LOG_LINES := 6

var arena: Arena
var parties: Array[Dictionary] = []   # {"band": Warband, "men": Array[Raider], "label", "since"}
var log_lines: Array[String] = []
var _next := 0
var _foes_t := 0.0
var _roles_t := 0.0
var _dice := Dice.new(1)


func _init(owner_arena: Arena) -> void:
	arena = owner_arena


## A number key: bring that party out (or clear the field). True if the key was one of ours.
func key(code: int) -> bool:
	if code == KEY_0:
		clear()
		return true
	if not KEYS.has(code):
		return false
	spawn(KEYS[code])
	return true


func spawn(spec: Dictionary) -> void:
	var b := _band(spec)
	if b == null:
		return
	_next += 1
	b.id = _next
	var angle := TAU * float((_next - 1) % SIDES) / SIDES
	var out := Vector3(cos(angle), 0.0, sin(angle))
	var across := Vector3.UP.cross(out)
	var men: Array[Raider] = []
	for i in b.units.size():
		var r := Muster.man(b, i, _dice.fork("man %d %d" % [b.id, i]))
		arena.add_child(r)
		Muster.dress(r, b, i, null)
		var at := arena.fight_at + out * COMES_FROM + across * (i - b.units.size() * 0.5) * FILE_SPACING
		r.global_position = arena.ground(at.x, at.z) + Vector3(0, 0.1, 0)
		r.target = null
		r.engaged = true
		men.append(r)
	var label := "%s (%s)" % [spec.label, ", ".join(b.units.map(func(u: String) -> String: return FactionDb.unit_name(u)))]
	parties.append({"band": b, "men": men, "label": label, "since": Fighter.now()})
	_say("Out come %s" % label)


## A party as a raid would field it: the side's template, or a gang's men by its style.
func _band(spec: Dictionary) -> Warband:
	var faction := str(spec.faction)
	var b: Warband = null
	if spec.has("style"):
		var style := GangStyles.style(str(spec.style))
		b = Warband.of(faction, GangStyles.roll_units(str(spec.style), _dice))
		b.style = str(spec.style)
		b.morale = float(style.morale)
		b.tactic = StrategyBook.tactic_of(str(style.strategy))
	else:
		var templates: Array = FactionDb.FACTIONS[faction].templates
		var t: Dictionary = templates[0]
		for cand: Dictionary in templates:
			if cand.id == spec.get("template", ""):
				t = cand
		if not spec.has("template"):
			t = _dice.pick(templates)
		b = Warband.of(faction, t.units)
		b.tactic = StrategyBook.LINE if faction != FactionDb.MAMLUKS else StrategyBook.HARRY
	b.band_no = _next + 1   # every party its own: two parties of a gang fall on each other here
	b.aggression = Aggression.SAVAGE
	return b


func clear() -> void:
	for p in parties:
		for r: Raider in p.men:
			if is_instance_valid(r):
				r.queue_free()
	parties.clear()
	for f in arena.get_tree().get_nodes_in_group("fighters"):
		if f != arena.player and f.dead:
			f.queue_free()
	_say("The field is cleared")


func tick(dt: float) -> void:
	_foes_t += dt
	_roles_t += dt
	if _foes_t >= FOES_EVERY:
		_foes_t = 0.0
		for p in parties:
			PartyFight.choose_foes(_standing(p), _foes_of(p), (p.band as Warband).tactic, INF)   # on the field, every party seeks out the rest
		_count_the_fallen()
	if _roles_t >= ROLES_EVERY:
		_roles_t = 0.0
		for p in parties:
			_deal(p)


## The parts are dealt down a party's standing men, nearest their foe first, as in a raid.
func _deal(p: Dictionary) -> void:
	var b: Warband = p.band
	var men: Array = p.men
	var order := []
	for i in men.size():
		var r: Raider = men[i]
		if is_instance_valid(r) and not r.dead and r.target and is_instance_valid(r.target):
			order.append(i)
	if order.is_empty():
		return
	order.sort_custom(func(x: int, y: int) -> bool: return _off(men[x]) < _off(men[y]))
	var roles := StrategyBook.roles_in_order(b.tactic, b.units, order, b.captain())
	for i in order:
		(men[i] as Raider).role = roles[i]
	var dealt: Array[Raider] = []
	for i in order:
		dealt.append(men[i])
	PartyFight.shape(dealt)
	var spacing := GangStyles.spacing(b.style, Raider.LINE_SPACING) if b.style != "" else FactionDb.line_spacing(b.faction, Raider.LINE_SPACING)
	Formation.deal(dealt, spacing)


func _off(r: Raider) -> float:
	return r.global_position.distance_to(r.target.global_position)


func _standing(p: Dictionary) -> Array[Raider]:
	var out: Array[Raider] = []
	for r: Raider in p.men:
		if is_instance_valid(r) and not r.dead and r.state != RaiderState.FLEE:
			out.append(r)
	return out


## The standing men of every other party hostile to this one.
func _foes_of(p: Dictionary) -> Array[Raider]:
	var b: Warband = p.band
	var out: Array[Raider] = []
	for o in parties:
		var ob: Warband = o.band
		if o != p and FactionDb.are_hostile(b.faction, ob.faction, b.band_no, ob.band_no):
			out.append_array(_standing(o))
	return out


## A party with none left standing is gone from the field: said, with how long it lasted.
func _count_the_fallen() -> void:
	for p in parties.duplicate():
		if not _standing(p).is_empty():
			continue
		parties.erase(p)
		var line := "%s fell after %.0f s" % [p.label, Fighter.now() - float(p.since)]
		print("WATCH ", line)
		_say(line)


func _say(line: String) -> void:
	log_lines.append(line)
	while log_lines.size() > LOG_LINES:
		log_lines.pop_front()


## What the HUD shows: the keys, the parties on the field and how many of each stand, and what befell.
func lines() -> Array[String]:
	var out: Array[String] = [KEY_LIST]
	for p in parties:
		out.append("%s: %d of %d standing" % [p.label, _standing(p).size(), (p.men as Array).size()])
	out.append("")
	out.append_array(log_lines)
	return out
