class_name ArenaVersus
extends RefCounted
## --versus=<faction> with --faction=<faction>: a party of each fights the other while you stand
## off; each round prints who won (VERSUS lines), then the next, --rounds=N of them, then a summary.

const SIDE_X := 7.0            # metres each side stands from the fire
const FILE_SPACING := 1.6
const MAX_TIER := 1
const CHECK_EVERY := 0.5
const ROUND_LIMIT := 120.0     # seconds before a round is called for nobody
const PLAYER_STANDS_OFF := 16.0

var arena: Arena
var round_no := 0
var _round_t := 0.0
var _check_t := 0.0
var _wins := {}
var _sides := {}   # faction -> {"men", "units", "template"}


func _init(owner_arena: Arena) -> void:
	arena = owner_arena


func spawn() -> void:
	var faction: String = arena.opts.faction
	var versus: String = arena.opts.versus
	round_no += 1
	_round_t = 0.0
	_sides = {}
	var side_x := {faction: -SIDE_X, versus: SIDE_X}
	for f: String in [faction, versus]:
		var templates: Array = FactionDb.FACTIONS[f].templates.filter(func(t: Dictionary) -> bool: return int(t.tiers[0]) <= MAX_TIER)
		var t: Dictionary = templates[randi() % templates.size()]
		_sides[f] = {"men": _muster(f, t, float(side_x[f])), "units": t.units, "template": t.id}
	for f: String in _sides:
		var foes: Array = _sides[versus if f == faction else faction].men
		for r: Raider in _sides[f].men:
			r.target = foes[0]
			r.engage()
	print("VERSUS round %d: %s %s against %s %s" % [round_no, faction, _sides[faction].template, versus, _sides[versus].template])


## A party dressed as a raid dresses its parties (Muster), standing in a file on its side.
func _muster(faction: String, template: Dictionary, x: float) -> Array:
	var b := Warband.of(faction, template.units)
	var count := (template.units as Array).size()
	var men: Array = []
	for i in count:
		var r := Muster.man(b, i, Dice.new(randi()))
		arena.add_child(r)
		Muster.dress(r, b, i, null)
		r.display_name = "%s %s" % [faction, r.kind]
		var at := arena.fight_at + Vector3(x, 0, (i - count * 0.5) * FILE_SPACING)
		r.global_position = arena.ground(at.x, at.z) + Vector3(0, 0.1, 0)
		men.append(r)
	return men


func tick(dt: float) -> void:
	_round_t += dt
	_check_t += dt
	if _check_t < CHECK_EVERY or _sides.is_empty():
		return
	_check_t = 0.0
	var standing := {}
	for f: String in _sides:
		standing[f] = (_sides[f].men as Array).filter(func(r: Variant) -> bool: return is_instance_valid(r) and not (r as Raider).dead and (r as Raider).state != "flee")
	for f: String in _sides:
		_command(f, standing)
	for f: String in _sides:
		if _decided(f, standing):
			return


func _other(f: String) -> String:
	return arena.opts.versus if f == arena.opts.faction else arena.opts.faction


## Each man without a living target takes the nearest foe; then the side is dealt its roles and line.
func _command(f: String, standing: Dictionary) -> void:
	var foes: Array = standing[_other(f)]
	var mine: Array = standing[f]
	for r: Raider in mine:
		if foes.is_empty():
			break
		if r.target == null or not is_instance_valid(r.target) or r.target.dead or r.target == arena.player:
			foes.sort_custom(func(a: Raider, b: Raider) -> bool: return a.global_position.distance_to(r.global_position) < b.global_position.distance_to(r.global_position))
			r.retarget(foes[0])
			r.engage()
	var units: Array = _sides[f].units
	var men: Array = _sides[f].men
	var order := []
	for i in men.size():
		if mine.has(men[i]):
			order.append(i)
	var tactic := "line" if f == "order" else ("harry" if f == "mamluks" else "press")
	var captain := 0 if f == "order" and order.has(0) and units.size() > 1 else -1
	var roles := StrategyBook.roles_in_order(tactic, units, order, captain)
	for i in order:
		(men[i] as Raider).role = roles[i]
	Formation.deal(order.map(func(i: int) -> Raider: return men[i]), FactionDb.line_spacing(f, Raider.LINE_SPACING))


## When one side has none standing (or time is up) the round ends; true when this call ended it.
func _decided(f: String, standing: Dictionary) -> bool:
	if not ((standing[_other(f)] as Array).is_empty() or _round_t > ROUND_LIMIT):
		return false
	var winner := f if (standing[_other(f)] as Array).is_empty() else "nobody"
	_wins[winner] = int(_wins.get(winner, 0)) + 1
	print("VERSUS round %d: %s won in %.0f s, %d of %d standing" % [round_no, winner, _round_t, (standing[f] as Array).size(), (_sides[f].men as Array).size()])
	for g: String in _sides:
		for r: Variant in _sides[g].men:
			if is_instance_valid(r):
				(r as Node).queue_free()
	_sides = {}
	if round_no >= arena.opts.rounds:
		print("VERSUS SUMMARY %s" % str(_wins))
		arena.get_tree().quit()
	else:
		spawn()
	return true
