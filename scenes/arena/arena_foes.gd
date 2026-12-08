class_name ArenaFoes
extends RefCounted
## The arena's waves: who comes out of the trees, how they are dressed and armed by the flags, the
## morale of the fodder when an elite falls, and the next wave once the last man is down.

## Wave make-up, Vermintide style: a horde of levies with marauders mixed in, then elites.
## Testing layout: one enemy per wave, a new type each time.
const WAVES := [
	{"levy": 1},
	{"marauder": 1},
	{"halberdier": 1},
	{"knight": 1},
]
const BOSS_KINDS := ["raider", "marauder", "marauder", "thrall"]
const BOSS_NAME := "Black Tom"
const DICE_PER_WAVE := 10
const ARC_SPREAD := 1.1       # radians either side of straight ahead
const DUEL_DISTANCE := 3.5
const COME_FROM := Vector2(7.0, 10.0)   # metres out from the fire
const FIRST_SWING_AFTER := 1.0
const FIRST_SWING_SPREAD := 2.0
const NEXT_WAVE_AFTER := 4.0
const FODDER_FLEES := 0.5
const LIGHTEN_GANG_COLOUR := 0.08
const MUSTER_AHEAD := 2.3    # metres from you to the row
const MUSTER_APART := 0.7

var arena: Arena
var wave := 0
var wave_began := 0.0
var _spawning := false


func _init(owner_arena: Arena) -> void:
	arena = owner_arena
	wave = arena.opts.wave_before_first


func spawn_wave() -> void:
	wave += 1
	var kinds := _kinds()
	print("WAVE %d: %s" % [wave, ", ".join(kinds)])
	wave_began = Fighter.now()
	for i in kinds.size():
		_spawn_man(str(kinds[i]), i)


## So many men of the flags' gang or faction, each kind in turn, in a row facing you with no one
## to fight: what a party of them looks like, man by man. With --boss the first is the gang's boss.
func muster(count: int) -> void:
	var o := arena.opts
	var kinds: Array = GangStyles.style(o.style).get("kits", {}).keys() if o.style != "" else UnitKits.FACTION_KITS.get(o.faction, {}).keys()
	if kinds.is_empty():
		kinds = ["levy"]
	wave = 1
	var you := arena.player.global_position
	var ahead := Vector3(-sin(arena.player.yaw), 0, -cos(arena.player.yaw))
	for i in count:
		var leads := o.boss and i == 0 and o.style != ""
		var r := _armed(str(kinds[i % kinds.size()]), i)
		if leads:   # the gang's own boss, armed and dressed as Muster does it
			r.kit = UnitKits.roll(r.kind, Dice.new(i), GangStyles.kit_for(o.style, r.kind).merged(GangLeaders.way_of(o.style, LeaderRank.BOSS).get("kit", {}), true))
			r.display_name = GangLeaders.called(o.style)
		r.target = null
		arena.add_child(r)
		if o.style != "":
			Muster.look(r, FactionDb.BANDITS, o.style, leads)
		var at := you + ahead * MUSTER_AHEAD + ahead.cross(Vector3.UP) * (i - (count - 1) * 0.5) * MUSTER_APART
		r.global_position = arena.ground(at.x, at.z) + Vector3(0, 0.1, 0)
		r.look_at(Vector3(you.x, r.global_position.y, you.z))
		if o.backs:
			r.rotate_y(PI)


func _kinds() -> Array:
	if arena.opts.boss:
		return BOSS_KINDS.duplicate()
	if arena.opts.duel:
		return ["raider"]
	var kinds: Array = []
	var spec: Dictionary = WAVES[(wave - 1) % WAVES.size()]
	for k in spec:
		for n in int(spec[k]):
			kinds.append(k)
	return kinds


func _spawn_man(kind: String, i: int) -> void:
	var r := _armed(kind, i)
	arena.add_child(r)
	if arena.opts.torches and r.free_hand():
		r.carry_torch()
	if arena.opts.style != "":
		r.dress_as(str(GangStyles.style(arena.opts.style).get("mark", "")), GangStyles.colour(arena.opts.style).lightened(LIGHTEN_GANG_COLOUR), false)
	var at := _arc_point()
	_give_role(r, i)
	if arena.opts.rank > 0:
		r.set_rank(arena.opts.rank)
	r.global_position = arena.ground(at.x, at.z) + Vector3(0, 0.1, 0)
	r.died.connect(_on_enemy_died)
	if arena.opts.heavy:
		r.heavy_chance = 1.0
	r.next_attack = Fighter.now() + FIRST_SWING_AFTER + randf() * FIRST_SWING_SPREAD


## A raider dressed and armed as the flags say, before he is in the scene.
func _armed(kind: String, i: int) -> Raider:
	var o := arena.opts
	var r: Raider = Raider.new()
	r.kind = kind
	r.target = arena.player
	r.speaker = hash([o.style, o.faction, wave, i])   # his own voice and looks, the same every run
	if o.style != "":
		var over := GangStyles.kit_for(o.style, r.kind)
		if o.boss and i == 0:
			over = over.merged(UnitKits.BOSS_KIT, true)
		r.kit = UnitKits.roll(r.kind, Dice.new(i + wave * DICE_PER_WAVE), over)
		r.shirt = GangStyles.colour(o.style)
	elif o.faction != "":
		r.kit = UnitKits.roll(r.kind, Dice.new(i + wave * DICE_PER_WAVE), UnitKits.faction_kit(o.faction, r.kind))
		r.shirt = Color(str(FactionDb.FACTIONS[o.faction].get("livery", "808080")))
	if o.foe_shield != "":
		_roll_kit_if_bare(r, i)
		r.kit["shield"] = Item.make(o.foe_shield)
	r.side = o.faction
	for item_id in o.wear:   # dress every foe in these items, whatever his kit rolled
		_roll_kit_if_bare(r, i)
		r.kit[ItemDb.category(item_id)] = Item.make(item_id)
	r.shield_paint = FactionDb.shield_paint(o.faction, r.shirt)
	r.shield_mark = FactionDb.shield_mark(o.faction)
	return r


func _roll_kit_if_bare(r: Raider, i: int) -> void:
	if r.kit.is_empty():
		r.kit = UnitKits.roll(r.kind, Dice.new(i + wave * DICE_PER_WAVE))


## They come out of the trees in a loose arc ahead of you.
func _arc_point() -> Vector3:
	var a := -PI * 0.5 + randf_range(-ARC_SPREAD, ARC_SPREAD)
	var d := DUEL_DISTANCE if arena.opts.duel else randf_range(COME_FROM.x, COME_FROM.y)
	return arena.fight_at + Vector3(cos(a), 0, sin(a)) * d


## Squad roles, as in Ashen March: the first presses you, the next works round your flank, any
## others hold back and wait for you to be busy.
func _give_role(r: Raider, i: int) -> void:
	r.role = "press" if i == 0 else ("flank" if i == 1 else "hold")
	if not arena.opts.boss:
		return
	r.role = "captain" if i == 0 else "line"
	if i == 0:
		r.display_name = BOSS_NAME
		r.boss_voice = true
		r.grow_body("boss")
		r.set_rank(CombatRank.MOST)
		r.harden("boss")


func _on_enemy_died(w: Fighter) -> void:
	arena.hud.kills += 1
	if arena.opts.report:
		print("KILLED %s in %.1f s" % [(w as Raider).kind if w is Raider else "?", Fighter.now() - wave_began])
	# morale: when an elite falls, the fodder with him may lose heart and run
	if w is Raider and (w as Raider).T.get("pool", "") == "elite" and w.dead:
		for f in arena.enemies():
			var r := f as Raider
			if r and r.T.get("pool", "") == "fodder" and randf() < FODDER_FLEES:
				r.flee()
	if arena.enemies().is_empty() and not _spawning and not arena.player.dead:
		_spawning = true
		await arena.get_tree().create_timer(NEXT_WAVE_AFTER).timeout
		for f in arena.get_tree().get_nodes_in_group("fighters"):
			if f != arena.player and f.dead:
				f.queue_free()
		_spawning = false
		spawn_wave()


## --foe-guards: he never swings, and raises his guard whenever he is free to and no blow of yours
## is coming (raised into a blow it would be a parry); once it is up it stays.
func hold_guards() -> void:
	for f in arena.enemies():
		var r := f as Raider
		r.next_attack = Fighter.now() + 1.0
		r.block_until = Fighter.now() + 1.0
		var p := arena.player
		var coming := p.phase in [Player.Phase.WINDUP, Player.Phase.CHARGE, Player.Phase.STRIKE, Player.Phase.PUSH]
		if not r.guard_up and r.state == "idle" and not coming:
			r.block_at = Fighter.now()
