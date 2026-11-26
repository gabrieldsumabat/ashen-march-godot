extends "res://scenes/lookdev.gd"
## Combat test: the look-dev world, you in first person, waves of a raider and three thralls.
##   -- --time=dusk|day|night   --bot (fights on its own, for automated runs)   --weapon=sword|axe|spear|greatsword
##   --duel (one raider at a time instead of waves)

const HUD := preload("res://scripts/hud.gd")

var player: Player
var hud: Control
var bot := false
var duel := false
var force_heavy := false   # testing: every enemy attack is a heavy
var passive := false   # bot stands still and only watches (tests enemy reach)
var turtle := false    # bot stands still with its guard always up (tests blocking)
var drill := ""        # "light" or "heavy": no enemies, the bot swings the chain in place (for review)
var start_weapon := "sword"
var drill_only := ""   # review: the drill swings only this cut (--only=diag_l)
var bot_next := 0.0
var bot_guard_until := 0.0
var bot_release := -1.0
var wave := 0
var spawning := false
var fight_at := CLEARING + Vector3(4.5, 0, 1.0)
## Duel tests (checking breath and guards): --bot-style=light|heavy|shove (the bot swings only lights,
## only heavies, or shoves a raised guard before it swings), --load=kg (what you carry: how your shoves
## land), --item=<weapon id> (a real weapon: its weight, guard and cost), --report (each fighter's
## health and breath every two seconds, and how long each kill took), --foe-guards (the foe never
## swings and keeps his guard up whenever he can: how long each guard lasts against each style).
## --style=<gang style> dresses and arms the waves as that bandit gang (GangStyles).
## --wolves: each wave is a pack of three wolves (one with --duel).
## --boss: each wave is a gang boss (hardened, in mail) behind three men holding a line (Formation).
## --shield=<shield id>: you carry that shield; --foe-shield=<shield id>: so does every foe.
var bot_style := "mixed"
var report := false
var foe_guards := false
var style := ""         # --style=<gang style>: the waves are dressed and armed as that bandit gang (GangStyles)
var faction := ""       # --faction=host: the waves are dressed and armed as that faction's men (UnitKits.FACTION_KITS)
var wolves := false     # --wolves: each wave is a pack of three wolves (or one, with --duel)
var boss := false       # --boss: each wave is a gang boss and three men holding a line before him
var foe_shield := ""
var _formation_t := 0.0
var _report_t := 0.0
var _wave_began := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--time="):
			time_of_day = a.substr(7)
		elif a == "--bot":
			bot = true
		elif a == "--passive":
			bot = true
			passive = true
		elif a == "--turtle":
			bot = true
			passive = true
			turtle = true
		elif a == "--heavy":
			force_heavy = true
		elif a.begins_with("--drill="):
			# review mode: no enemies; the bot swings its weapon's whole chain in place
			bot = true
			drill = a.substr(8)
		elif a.begins_with("--only="):
			drill_only = a.substr(7)
		elif a.begins_with("--slow="):
			Engine.time_scale = float(a.substr(7))   # review: slow the whole game down
		elif a == "--duel":
			duel = true
		elif a.begins_with("--weapon="):
			start_weapon = a.substr(9)
		elif a.begins_with("--wave="):
			wave = int(a.substr(7)) - 1
		elif a.begins_with("--bot-style="):
			bot_style = a.substr(12)
		elif a == "--report":
			report = true
		elif a == "--foe-guards":
			foe_guards = true
		elif a.begins_with("--style="):
			style = a.substr(8)
		elif a.begins_with("--faction="):
			faction = a.substr(10)
		elif a == "--wolves":
			wolves = true
		elif a == "--boss":
			boss = true
			style = "deserters" if style == "" else style
		elif a.begins_with("--foe-shield="):
			foe_shield = a.substr(13)
	rng.seed = 7
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	detail.frequency = 0.08
	_environment()
	_terrain()
	_forest()
	_grass()
	_rocks()
	_campfire(CLEARING)

	player = Player.new()
	player.bot = bot
	add_child(player)
	player.global_position = ground(fight_at.x, fight_at.z + 3.0) + Vector3(0, 0.1, 0)
	player.equip(start_weapon)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--load="):
			player.load_kg = float(a.substr(7))
		elif a.begins_with("--item="):
			player.weapon_item = Item.make(a.substr(7))
			player.equip(str(player.weapon_item.def().rig), str(player.weapon_item.def().get("model", "")))
		elif a.begins_with("--shield="):
			player.take_up_shield(Item.make(a.substr(9)))
	if drill_only != "":
		player.wdef = player.wdef.duplicate()
		var key := "heavy" if drill == "heavy" else "light"
		player.wdef[key] = (player.wdef[key] as Array).filter(func(e): return e.cut == drill_only)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HUD.new()
	hud.player = player
	layer.add_child(hud)
	if drill == "":
		_spawn_wave()


func enemies() -> Array:
	return get_tree().get_nodes_in_group("fighters").filter(func(f): return f != player and not f.dead)


## Wave make-up, Vermintide style: a horde of levies with marauders mixed in, then elites.
## Testing layout: one enemy per wave, a new type each time.
const WAVES := [
	{"levy": 1},
	{"marauder": 1},
	{"halberdier": 1},
	{"knight": 1},
]


func _spawn_wave() -> void:
	wave += 1
	var kinds: Array = []
	if boss:
		kinds = ["raider", "marauder", "marauder", "thrall"]
	elif wolves:
		kinds = ["wolf"] if duel else ["wolf", "wolf", "wolf"]
	elif duel:
		kinds = ["raider"]
	else:
		var spec: Dictionary = WAVES[(wave - 1) % WAVES.size()]
		var extra := int((wave - 1) / WAVES.size())   # each lap round the list brings one more levy
		for k in spec:
			for n in int(spec[k]):
				kinds.append(k)
	print("WAVE %d: %s" % [wave, ", ".join(kinds)])
	_wave_began = Fighter.now()
	for i in kinds.size():
		var r: Raider = Wolf.new() if FactionDb.is_beast(kinds[i]) else Raider.new()
		r.kind = kinds[i]
		r.target = player
		if style != "":
			var over := GangStyles.kit_for(style, r.kind)
			if boss and i == 0:
				over = over.merged(WarbandBridge.BOSS_KIT, true)
			r.kit = UnitKits.roll(r.kind, Dice.new(i + wave * 10), over)
			r.shirt = GangStyles.colour(style)
		elif faction != "":
			r.kit = UnitKits.roll(r.kind, Dice.new(i + wave * 10), UnitKits.faction_kit(faction, r.kind))
			r.shirt = Color(str(FactionDb.FACTIONS[faction].get("livery", "808080")))
		if foe_shield != "":
			if r.kit.is_empty():
				r.kit = UnitKits.roll(r.kind, Dice.new(i + wave * 10))
			r.kit["shield"] = Item.make(foe_shield)
		r.shield_paint = Color("e4e7ea") if faction == "order" else r.shirt
		r.shield_mark = str(WarbandBridge.SHIELD_MARKS.get(faction, ""))
		add_child(r)
		GangLooks.mark(r, style)
		if faction == "order":
			GangLooks.surcoat(r)
		# they come out of the trees in a loose arc ahead of you
		var a := -PI * 0.5 + randf_range(-1.1, 1.1)
		var d := 3.5 if duel else randf_range(7.0, 10.0)
		# squad roles, as in Ashen March: the first presses you, the next works round your flank,
		# any others hold back and wait for you to be busy
		r.role = "press" if i == 0 else ("flank" if i == 1 else "hold")
		if boss:
			r.role = "captain" if i == 0 else "line"
			if i == 0:
				r.display_name = "Black Tom"
				r.boss_voice = true
				r.max_health *= 1.7
				r.health = r.max_health
				r.harden("boss")
		var at := fight_at + Vector3(cos(a), 0, sin(a)) * d
		r.global_position = ground(at.x, at.z) + Vector3(0, 0.1, 0)
		r.died.connect(_on_enemy_died)
		if force_heavy:
			r.heavy_chance = 1.0
		r.next_attack = Fighter.now() + 1.0 + randf() * 2.0


func _on_enemy_died(w: Fighter) -> void:
	hud.kills += 1
	if report:
		print("KILLED %s in %.1f s" % [(w as Raider).kind if w is Raider else "?", Fighter.now() - _wave_began])
	# morale: when an elite falls, the fodder with him may lose heart and run
	if w is Raider and (w as Raider).T.get("pool", "") == "elite" and w.dead:
		for f in enemies():
			var r := f as Raider
			if r and r.T.get("pool", "") == "fodder" and randf() < 0.5:
				r.flee()
	if enemies().is_empty() and not spawning and not player.dead:
		spawning = true
		await get_tree().create_timer(4.0).timeout
		for f in get_tree().get_nodes_in_group("fighters"):
			if f != player and f.dead:
				f.queue_free()
		spawning = false
		_spawn_wave()


func _physics_process(dt: float) -> void:
	if bot:
		_bot()
	if boss:
		_formation_t += dt
		if _formation_t >= 1.0:
			_formation_t = 0.0
			Formation.deal(enemies())
	if foe_guards:
		for f in enemies():
			_hold_guard(f as Raider)
	if report:
		_report_t += dt
		if _report_t >= 2.0:
			_report_t = 0.0
			for f in enemies():
				var r := f as Raider
				print("DUEL t=%.0f %s hp %.0f/%.0f breath %.0f/%.0f %s | you hp %.0f breath %.0f" % [Fighter.now() - _wave_began, r.kind, r.health, r.max_health, r.stamina, r.max_stamina, r.state, player.health, player.stamina])


## --foe-guards: he never swings, and raises his guard whenever he is free to and no blow of yours is
## coming (raised into a blow it would be a parry); once it is up it stays.
func _hold_guard(r: Raider) -> void:
	r.next_attack = Fighter.now() + 1.0
	r.block_until = Fighter.now() + 1.0
	var coming := player.phase in [Player.Phase.WINDUP, Player.Phase.CHARGE, Player.Phase.STRIKE, Player.Phase.PUSH]
	if not r.guard_up and r.state == "idle" and not coming:
		r.block_at = Fighter.now()


func _bot() -> void:
	## A crude fighter standing in for you, so fights can run and be logged unattended.
	if drill != "":
		_drill()
		return
	var foes := enemies()
	if player.dead or foes.is_empty():
		player.bot_move = Vector2.ZERO
		return
	foes.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	var foe: Raider = foes[0]
	player.bot_look_at = foe.global_position + Vector3(0, 1.3, 0)
	player.bot_has_look = true
	var d := player.global_position.distance_to(foe.global_position)
	if passive:
		player.bot_move = Vector2.ZERO
		player.raise_guard(turtle and player.phase == Player.Phase.READY and player.stagger_t <= 0.0)
		return
	player.bot_move = Vector2(0, -1) if d > 1.8 else (Vector2(0, 0.6) if d < 1.2 else Vector2(randf_range(-0.3, 0.3), 0))
	var t := Fighter.now()
	# watch for any wind-up and guard (or dodge a glinting heavy)
	for f in foes:
		var r := f as Raider
		if r.state == "attack" and r.ap.current_animation_position / maxf(r.ap.current_animation_length, 0.01) > 0.2 and t > bot_guard_until:
			if r.atk_heavy:
				if not r.has_meta("bot_dodged"):
					r.set_meta("bot_dodged", true)
					player.dodge(player.transform.basis.x * (1.0 if randf() < 0.5 else -1.0))
			else:
				bot_guard_until = t + 0.5
		elif r.state != "attack" and r.has_meta("bot_dodged"):
			r.remove_meta("bot_dodged")
	player.raise_guard(t < bot_guard_until and player.phase == Player.Phase.READY)
	if bot_release > 0.0 and t > bot_release:
		bot_release = -1.0
		player.release_attack()
	if bot_style == "shove" and foe.guard_up and d < 2.0 and player.phase == Player.Phase.READY and player.stamina > Player.PUSH_BREATH:
		player.push()
		return
	if t > bot_next and t > bot_guard_until and d < 2.0:
		player.press_attack()
		var heavy := bot_style == "heavy" or (bot_style == "mixed" and randf() < 0.2)
		bot_release = t + (0.6 if heavy else 0.05)
		bot_next = t + (randf_range(0.25, 0.4) if randf() < 0.6 else randf_range(0.8, 1.4))

func _drill() -> void:
	## Swing the weapon's chain in place on a steady beat, so each attack can be captured cleanly:
	## lights chain one into the next; heavies are held to full charge.
	player.bot_move = Vector2.ZERO
	# look level, straight ahead, so the weapon sits where a player sees it
	player.bot_look_at = player.global_position + Vector3(0, 1.6, -6.0)
	player.bot_has_look = true
	var t := Fighter.now()
	if bot_release > 0.0 and t > bot_release:
		bot_release = -1.0
		player.release_attack()
	var ready := player.phase == Player.Phase.READY or player.phase == Player.Phase.RECOVER
	if ready and bot_release < 0.0 and t > bot_next:
		player.press_attack()
		# the clock is real time, so a slowed game (--slow) holds and spaces its swings for longer
		var slow := maxf(Engine.time_scale, 0.01)
		bot_release = t + (0.75 if drill == "heavy" else 0.05) / slow
		bot_next = t + 0.35 / slow