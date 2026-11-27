class_name Wolf
extends Raider
## A wolf of a pack, or the Duke's war hound: a beast built of blocks, as the browser version drew
## its beasts (a body, a head with a jaw and ears, a tail, four legs), with a gait that rocks from
## the fore feet to the hind. It keeps the Raider's senses, orders, pathing and momentum, and
## fights its own way:
##   - quick (a lightly laden man can get away; a laden one cannot), and it cannot guard
##   - one holds your eye in front ("press") while the others work round to your back
##   - a wolf you face circles instead of biting, unless you are busy swinging or reeling
##   - it crouches, lunges and bites at the legs, then backs off
##   - it smells a bleeding man from further than it can see him

const BEAST := {
	"wolf": {"name": "Wolf", "hp": 32.0, "pace": 1.45, "bite": 13.0, "colour": "5d5a54", "belly": "8a857a", "scale": 1.0},
	"hound": {"name": "War Hound", "hp": 38.0, "pace": 1.5, "bite": 15.0, "colour": "3a3028", "belly": "5a4a3a", "scale": 1.08},
}
const CIRCLE_AT := 3.2          # metres a wolf you face keeps off, circling
const BEHIND := 2.2             # metres behind you a flanking wolf makes for
const LUNGE_FROM := 2.8         # it lunges from this near
const BITE_REACH := 1.2         # and bites when this near during the lunge
const WINDUP := 0.38            # the crouch before the lunge: your tell
const LUNGE_TIME := 0.32
const LUNGE_SPEED := 8.0
const RECOVER := 0.55
const HURT_TIME := 0.35
const WATCH_COS := 0.55         # how squarely you must face a wolf for it to hold off
const SCENT_RANGE := 30.0       # a bleeding man is smelt from this far
const SCENT_GAIN := 0.5         # awareness a second, smelling blood

var beast: Dictionary = {}
var body_node: Node3D
var head_node: Node3D
var jaw: Node3D
var tail: Node3D
var ears: Array[Node3D] = []
var legs: Array[Node3D] = []    # fore left, fore right, hind left, hind right
var _gait := 0.0
var _bitten := false
var _lunge_dir := Vector3.ZERO


func _ready() -> void:
	beast = BEAST.get(kind, BEAST.wolf)
	T = {"name": beast.name, "hp": beast.hp, "pace": beast.pace, "armor": "none", "helmed": false, "poise": 0.0,
		"light": [], "heavy": [], "dmg": [beast.bite, 0.0], "reach": BITE_REACH, "pool": "fodder", "shoves": false, "feint": 0.0}
	display_name = beast.name
	max_health = beast.hp
	max_stamina = 30.0
	armor = "none"
	helmed = false
	poise = 0.0
	parry_skill = 0.0
	dmg_light = beast.bite
	heavy_chance = 0.0
	var unit: Dictionary = FactionDb.UNITS.get(kind, {})
	view = float(unit.get("view", view))
	skill = float(unit.get("skill", skill))
	load_kg = 0.0
	pace = randf_range(0.92, 1.08) * float(beast.pace)
	fighter_ready()
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 0.9
	col.shape = cap
	col.position.y = 0.45
	add_child(col)
	_build()
	state = "idle"


# ------------------------------------------------------------------ the body

## Blocks under a model node (which the Raider's momentum leans): a body that the gait rocks, a
## head with a jaw and ears, a tail, four legs hung from their hips.
func _build() -> void:
	var sc: float = beast.scale
	var fur := Mats.flat(Color(str(beast.colour)))
	var belly := Mats.flat(Color(str(beast.belly)))
	var dark := Mats.flat(Color(0.05, 0.05, 0.05))
	model = Node3D.new()
	model.scale = Vector3.ONE * sc
	add_child(model)
	body_node = Node3D.new()
	body_node.position = Vector3(0, 0.55, 0)
	model.add_child(body_node)
	_box(body_node, Vector3(0.32, 0.32, 0.86), Vector3.ZERO, fur)
	_box(body_node, Vector3(0.26, 0.08, 0.6), Vector3(0, -0.17, 0.02), belly)
	_box(body_node, Vector3(0.36, 0.36, 0.3), Vector3(0, 0.03, -0.3), fur)   # the ruff at the shoulders
	head_node = Node3D.new()
	head_node.position = Vector3(0, 0.14, -0.5)
	body_node.add_child(head_node)
	_box(head_node, Vector3(0.26, 0.24, 0.26), Vector3(0, 0.04, -0.08), fur)
	_box(head_node, Vector3(0.15, 0.12, 0.2), Vector3(0, -0.01, -0.29), fur)   # snout
	_box(head_node, Vector3(0.07, 0.05, 0.04), Vector3(0, 0.03, -0.4), dark)   # nose
	for x in [-0.07, 0.07]:
		_box(head_node, Vector3(0.04, 0.03, 0.02), Vector3(x, 0.09, -0.21), dark)   # eyes
		var ear := Node3D.new()
		ear.position = Vector3(x * 1.2, 0.16, -0.02)
		head_node.add_child(ear)
		_box(ear, Vector3(0.06, 0.12, 0.05), Vector3(0, 0.06, 0), fur)
		ears.append(ear)
	jaw = Node3D.new()
	jaw.position = Vector3(0, -0.07, -0.2)
	head_node.add_child(jaw)
	_box(jaw, Vector3(0.12, 0.05, 0.18), Vector3(0, -0.02, -0.08), belly)
	tail = Node3D.new()
	tail.position = Vector3(0, 0.1, 0.43)
	body_node.add_child(tail)
	_box(tail, Vector3(0.08, 0.08, 0.36), Vector3(0, 0, 0.17), fur)
	for at in [Vector3(-0.11, -0.12, -0.3), Vector3(0.11, -0.12, -0.3), Vector3(-0.11, -0.12, 0.32), Vector3(0.11, -0.12, 0.32)]:
		var hip := Node3D.new()
		hip.position = at
		body_node.add_child(hip)
		_box(hip, Vector3(0.09, 0.44, 0.1), Vector3(0, -0.2, 0), fur)
		legs.append(hip)
		make_hitbox(hip, "leg", _capsule(0.06, 0.44), Transform3D(Basis(), Vector3(0, -0.2, 0)))
	make_hitbox(head_node, "head", _sphere(0.17), Transform3D(Basis(), Vector3(0, 0.03, -0.12)))
	make_hitbox(body_node, "chest", _capsule(0.18, 0.86), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	parent.add_child(m)


## A war hound's collar, in its side's colour.
func collar(colour: Color) -> void:
	_box(body_node, Vector3(0.3, 0.07, 0.08), Vector3(0, 0.08, -0.42), Mats.flat(colour))


## A beast runs by its own pace, not a man's (Burden.top_speed is for men).
func top_speed() -> float:
	return SPEED * TOP_PACE * pace * Burden.pace(load_kg)


## The gait, the crouch, the leap, the jaw and the ears, from how it moves and what it is doing.
func _animate(dt: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var amp := clampf(spd / 5.0, 0.0, 1.0)
	_gait += dt * (2.0 + spd * 2.2)
	var swing := sin(_gait) * 0.75 * amp
	var crouch := 0.0
	var stretch := 0.0
	match state:
		"windup":
			crouch = minf(1.0, state_t / WINDUP)
		"lunge":
			stretch = 1.0
	for i in legs.size():
		var diagonal := 1.0 if i in [0, 3] else -1.0
		var reach := (-0.9 if i < 2 else 0.9) * stretch
		legs[i].rotation.x = swing * diagonal + reach + (0.5 if i >= 2 else -0.3) * crouch
	body_node.position.y = 0.55 - 0.12 * crouch + absf(sin(_gait)) * 0.035 * amp
	body_node.rotation.x = sin(_gait) * 0.08 * amp - 0.12 * crouch + 0.1 * stretch
	head_node.rotation.x = -0.25 * crouch + 0.15 * stretch + sin(_gait * 2.0) * 0.04 * amp
	jaw.rotation.x = 0.55 if state == "lunge" and not _bitten else lerpf(jaw.rotation.x, 0.0, minf(1.0, dt * 12.0))
	var flat := -0.7 if engaged else 0.0
	for e in ears:
		e.rotation.x = lerpf(e.rotation.x, flat, minf(1.0, dt * 6.0))
	tail.rotation.x = -0.35 + (0.45 if engaged else 0.0)
	tail.rotation.y = sin(_gait * (0.5 if spd < 0.5 else 1.0)) * (0.25 if spd < 0.5 else 0.1)


# ------------------------------------------------------------------ the brain

func _physics_process(dt: float) -> void:
	if dead:
		return
	tick_fighter(dt)
	state_t += dt
	_animate(dt)
	if now() < hitstop_until:
		return
	if state == "flee":
		_run_off(dt)
		return
	if state == "hurt":
		_idle_move(Vector3.ZERO, dt)
		if state_t >= HURT_TIME:
			_set_state("idle")
		return
	if not engaged:
		_follow_order(dt)
		return
	if target == null or not is_instance_valid(target) or target.dead:
		disengage()
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	if standoff > 0:
		_guard_kill(dist, dir, dt)
		return
	match state:
		"windup":
			_face(dir, dt, 12.0)
			_idle_move(Vector3.ZERO, dt)
			if state_t >= WINDUP:
				_set_state("lunge")
				_lunge_dir = dir
				_bitten = false
				voice("effort")
		"lunge":
			velocity.x = _lunge_dir.x * LUNGE_SPEED
			velocity.z = _lunge_dir.z * LUNGE_SPEED
			velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * dt
			move_and_slide()
			if not _bitten and dist <= BITE_REACH:
				_bite()
			if state_t >= LUNGE_TIME or _bitten:
				_set_state("recover")
		"recover":
			_idle_move(-dir * SPEED * 0.8, dt)
			if state_t >= RECOVER:
				_set_state("idle")
				release_token(self)
				next_attack = now() + randf_range(1.0, 2.2)
		_:
			_close_in(dir, dist, dt)


## Feeding, it guards the kill: it stands over it growling, and comes for you if you come close.
func _guard_kill(dist: float, dir: Vector3, dt: float) -> void:
	_face(dir, dt, 6.0)
	_idle_move(Vector3.ZERO, dt)
	warn_t -= dt
	if warn_t <= 0.0:
		warn_t = randf_range(2.0, 3.5)
		voice("alert")
	if dist < crowd:
		standoff = 0
		provoked.emit(self)


## Where it stands while it waits its chance: the one in front circles at a distance, the others
## make for your back; it lunges when you are not looking at it, or are busy.
func _close_in(dir: Vector3, dist: float, dt: float) -> void:
	var watched := target.facing().dot(-dir) > WATCH_COS and not _busy(target)
	var goal: Vector3
	if role == "press":
		var side := Vector3(-dir.z, 0, dir.x) * circle_dir
		goal = target.global_position - dir * CIRCLE_AT + side * 1.5
	else:
		var back := -target.facing()
		back.y = 0.0
		goal = target.global_position + back.normalized() * BEHIND + Vector3(-back.z, 0, back.x) * circle_dir * 0.8
	if randf() < dt * 0.4:
		circle_dir = -circle_dir
	var aim := _way_to(goal) if layout else goal
	var to_goal := aim - global_position
	to_goal.y = 0.0
	_face(dir, dt, 8.0)
	_idle_move(to_goal.normalized() * SPEED * TOP_PACE * pace if to_goal.length() > 0.4 else Vector3.ZERO, dt)
	if dist <= LUNGE_FROM and not watched and now() >= next_attack and Raider.take_token(self):
		_set_state("windup")
		voice("taunt")


## Swinging, winding up, reeling: too busy to watch a wolf.
static func _busy(t: Fighter) -> bool:
	if t.stagger_t > 0.0 or t.stumble_t > 0.0:
		return true
	return t is Player and (t as Player).phase != Player.Phase.READY


func _bite() -> void:
	_bitten = true
	var blow := Blow.new(self, dmg_light, "leg")
	blow.stagger_power = 0.35
	var r := target.receive_blow(blow)
	if r == "hit" or r == "guardbreak":
		Fx.blood(get_parent(), target.global_position + Vector3.UP * 0.5, _lunge_dir * 0.5 + Vector3.UP * 0.2, 10)
	elif r == "block" or r == "parry":
		Fx.sound(self, "thud", global_position + Vector3.UP * 0.6, -4.0)


func _face(dir: Vector3, dt: float, rate: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * dt))


func _run_off(dt: float) -> void:
	var away := global_position - (target.global_position if target and is_instance_valid(target) else global_position + facing())
	away.y = 0.0
	_face(away.normalized(), dt, 6.0)
	_idle_move(away.normalized() * SPEED * TOP_PACE * pace, dt)


## Its nose: a man bleeding is smelt from further than he can be seen.
func _sense(dt: float) -> void:
	super._sense(dt)
	if engaged or target == null or not is_instance_valid(target) or not (target is Player):
		return
	var body := (target as Player).body
	if body == null or (body.light.is_empty() and body.heavy.is_empty()):
		return
	if global_position.distance_to(target.global_position) <= SCENT_RANGE:
		awareness += SCENT_GAIN * dt
		if awareness >= Senses.SURE:
			engage()
		elif not looking and awareness > Senses.SUSPECT:
			come_to_look(target.global_position, awareness)


# ------------------------------------------------------------------ what happens to it

func _play(_anim: String, _blend := 0.15, _speed := 1.0) -> void:
	pass


func _locomotion() -> void:
	pass


func hitstop(t: float) -> void:
	hitstop_until = now() + t


func _abort_attack() -> void:
	release_token(self)
	if state in ["windup", "lunge", "recover"]:
		_set_state("idle")
	next_attack = now() + randf_range(0.8, 1.6)


func resists_stagger(_power: float) -> bool:
	return false


func on_hurt(_heavy: bool, zone: String) -> void:
	engage()
	voice("pain")
	if zone == "leg":
		leg_hurt_t = 5.0
	if health < max_health * 0.25 and randf() < 0.35:
		flee()
		return
	_abort_attack()
	_set_state("hurt")
	velocity += -facing() * 2.5


func on_staggered(_t: float) -> void:
	_abort_attack()
	_set_state("hurt")


func on_stumble(t: float, push: Vector3) -> void:
	velocity += push
	_abort_attack()
	_set_state("hurt")
	state_t = HURT_TIME - t


func shoved(result: String, dir: Vector3) -> void:
	if result == "unmoved":
		return
	velocity += dir * GuardRules.SHOVE_SPEED.get(result, 2.0)
	_abort_attack()
	_set_state("hurt")


func flee() -> void:
	if dead or state == "flee":
		return
	release_token(self)
	voice("fear")
	_set_state("flee")
	team = "fled"
	remove_from_group("fighters")


func on_death(_killer: Fighter) -> void:
	release_token(self)
	_set_state("dead")
	collision_layer = 0
	collision_mask = LAYER_WORLD
	voice("death")
	var tw := create_tween()
	tw.tween_property(model, "rotation:z", PI * 0.5, 0.35).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(model, "position:y", -0.25, 0.35)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sounds.bodyfall(get_parent(), global_position))


## A beast's cries where a man would shout, grunt or whimper (as the browser version had it).
const CRIES := {"alert": "growl", "roar": "growl", "huh": "whuff", "hmph": "whuff", "effort": "snarl", "taunt": "snarl",
	"pain": "yelp", "oof": "yelp", "fear": "whine", "call": "howl", "death": "wolf_death", "mutter": "whuff", "cough": "whuff",
	"sniff": "whuff", "whistle": "whine"}


func voice(kind: String, volume_db := 0.0) -> void:
	var cry := str(CRIES.get(kind, ""))
	if cry != "":
		Sounds.at(get_parent(), cry, global_position + Vector3.UP * 0.6, volume_db - 2.0, 45.0)
