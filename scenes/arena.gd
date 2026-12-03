class_name Arena
extends "res://scenes/lookdev.gd"
## Combat test: the look-dev world, you in first person, waves of a raider and three thralls.
## The flags are read by ArenaOptions; the parts are ArenaFoes (the waves), ArenaBot (a crude
## fighter standing in for you) and ArenaVersus (two parties against each other).
##   -- --time=dusk|day|night   --bot (fights on its own, for automated runs)   --weapon=sword|axe|spear|greatsword
##   --duel (one raider at a time instead of waves)   --passive (the bot stands and watches)
##   --watch (no blow touches you; the number keys bring parties out to fight each other: ArenaWatch)
##   --retreat (the bot backs away from whoever comes near: do their blows fall short?)
## Every blow an enemy swings prints how far it reached and whether it came to its man (BLOW), and
## every five seconds the count of them (TALLY).

const HUD := preload("res://scenes/arena_hud.gd")
const TALLY_EVERY := 5.0
const FORMATION_EVERY := 1.0
const REPORT_EVERY := 2.0
const START_HEIGHT := 0.1

var opts: ArenaOptions
var player: Player
var hud: Control
var foes: ArenaFoes
var bot: ArenaBot
var versus: ArenaVersus
var watch: ArenaWatch
var fight_at := CLEARING + Vector3(4.5, 0, 1.0)
var _tally_t := 0.0
var _formation_t := 0.0
var _report_t := 0.0


func _ready() -> void:
	FightTrace.on = true
	opts = ArenaOptions.read()
	time_of_day = opts.time
	if opts.slow != 1.0:
		Engine.time_scale = opts.slow   # review: slow the whole game down
	rng.seed = 7
	_environment()
	_world()
	foes = ArenaFoes.new(self)
	bot = ArenaBot.new(self)
	versus = ArenaVersus.new(self)
	watch = ArenaWatch.new(self) if opts.watch else null
	_stand_player()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HUD.new()
	hud.player = player
	hud.watch = watch
	layer.add_child(hud)
	if watch:
		player.invincible = true
		player.global_position = ground(fight_at.x, fight_at.z + ArenaVersus.PLAYER_STANDS_OFF) + Vector3(0, START_HEIGHT, 0)
		for k in opts.spawn:
			watch.key(KEY_0 + int(k))
	elif opts.versus != "":
		player.global_position = ground(fight_at.x, fight_at.z + ArenaVersus.PLAYER_STANDS_OFF) + Vector3(0, START_HEIGHT, 0)
		versus.spawn()
	elif opts.drill == "":
		foes.spawn_wave()


func _stand_player() -> void:
	player = Player.new()
	player.bot = opts.bot
	add_child(player)
	player.torch_out = opts.torch
	player.global_position = ground(fight_at.x, fight_at.z + 3.0) + Vector3(0, START_HEIGHT, 0)
	player.equip(opts.weapon)
	if is_finite(opts.load_kg):
		player.load_kg = opts.load_kg
	if opts.item != "":
		player.weapon_item = Item.make(opts.item)
		player.equip(str(player.weapon_item.def().rig), str(player.weapon_item.def().get("model", "")))
	if opts.shield != "":
		player.take_up_shield(Item.make(opts.shield))
	if opts.only != "":
		player.wdef = player.wdef.duplicate()
		var key := "heavy" if opts.drill == "heavy" else "light"
		player.wdef[key] = (player.wdef[key] as Array).filter(func(e): return e.cut == opts.only)


## --watch: the number keys bring parties out (ArenaWatch.key).
func _unhandled_input(e: InputEvent) -> void:
	if watch and e is InputEventKey and e.pressed and not e.echo and watch.key((e as InputEventKey).keycode):
		get_viewport().set_input_as_handled()


func enemies() -> Array:
	return get_tree().get_nodes_in_group("fighters").filter(func(f): return f != player and not f.dead)


func _physics_process(dt: float) -> void:
	if watch:
		watch.tick(dt)
		return
	if opts.versus != "":
		versus.tick(dt)
		return
	if opts.bot:
		bot.tick()
	_tally_t += dt
	if _tally_t >= TALLY_EVERY:
		_tally_t = 0.0
		FightTrace.tally(Fighter.now())
	if opts.boss:
		_formation_t += dt
		if _formation_t >= FORMATION_EVERY:
			_formation_t = 0.0
			Formation.deal(enemies())
	if opts.foe_guards:
		foes.hold_guards()
	if opts.report:
		_report_t += dt
		if _report_t >= REPORT_EVERY:
			_report_t = 0.0
			_print_duel()


func _print_duel() -> void:
	for f in enemies():
		var r := f as Raider
		print("DUEL t=%.0f %s hp %.0f/%.0f breath %.0f/%.0f %s | you hp %.0f breath %.0f" % [Fighter.now() - foes.wave_began, r.kind, r.health, r.max_health, r.stamina, r.max_stamina, r.state, player.health, player.stamina])
