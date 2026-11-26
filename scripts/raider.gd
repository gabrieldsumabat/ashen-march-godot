class_name Raider
extends Fighter
## A melee enemy: keeps to the edge of reach, circles, picks a moment, reads your wind-ups to
## guard or parry, kicks you if you hide behind your guard. Moves and reacts with Mixamo clips
## baked onto the Quaternius skeleton; attacks are played with a slowed, readable wind-up.

const SPEED := 3.0
## The roster. Roles follow Vermintide's: fodder that swarms and dies to anything, tougher
## fodder, an armoured elite, a heavily armoured elite. Names and looks are Ashen March's own.
##   light/heavy: attack clips; pace: playback speed of attacks; reach: centre-to-centre metres;
##   arc: cos of the half-angle the blow covers (sweeps go wide); pool: whose turn to swing.
const TYPES := {
	"levy": {"name": "Levy", "weight": 0.9, "hp": 35.0, "outfit": "Male_Peasant", "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.0, "pace": 1.15, "light": ["au/thrall_swipe"], "heavy": [], "atk_pace": 1.35, "dmg": [9.0, 0.0],
		"reach": 1.65, "arc": 0.5, "block": 0.0, "parry": 0.0, "pool": "fodder", "idle": "mx/axe_idle", "guard": "mx/axe_block_idle", "kicks": false},
	"marauder": {"name": "Marauder", "weight": 1.0, "hp": 75.0, "outfit": "Male_Peasant", "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.5, "pace": 1.08, "light": ["au/raider_cut"], "heavy": ["au/thrall_chop"], "atk_pace": 1.1, "dmg": [16.0, 30.0],
		"reach": 1.75, "arc": 0.45, "block": 0.2, "parry": 0.05, "pool": "fodder", "idle": "mx/idle", "guard": "mx/block_idle", "kicks": true},
	"halberdier": {"name": "Halberdier", "weight": 1.4, "hp": 150.0, "outfit": "Male_Ranger", "weapon": "halberd", "armor": "armored", "helmed": true,
		"poise": 1.0, "pace": 0.95, "light": ["au/halberd_sweep"], "heavy": ["au/halberd_overhead"], "atk_pace": 1.0, "dmg": [24.0, 45.0],
		"reach": 2.5, "arc": 0.3, "block": 0.35, "parry": 0.15, "pool": "elite", "idle": "mx/idle", "guard": "mx/block_idle", "kicks": false,
		"gear": "halberdier"},
	"knight": {"name": "Knight", "weight": 1.7, "hp": 380.0, "outfit": "Male_Ranger", "weapon": "greatsword", "armor": "super", "helmed": true,
		"poise": 1.6, "pace": 0.82, "light": ["au/knight_sweep"], "heavy": ["au/knight_overhead"], "atk_pace": 0.9, "dmg": [32.0, 62.0],
		"reach": 2.5, "arc": 0.3, "block": 0.1, "parry": 0.0, "pool": "elite", "idle": "mx/idle", "guard": "mx/block_idle", "kicks": false,
		"gear": "knight", "scale": 1.12},
	# the original duellists, kept for --duel
	"raider": {"name": "Raider", "weight": 1.0, "hp": 160.0, "outfit": "Male_Ranger", "weapon": "sword", "armor": "none", "helmed": false,
		"poise": 0.8, "pace": 1.0, "light": ["au/raider_cut"], "heavy": ["au/raider_overhead"], "atk_pace": 1.0, "dmg": [30.0, 48.0],
		"reach": 1.75, "arc": 0.45, "block": 0.5, "parry": 0.3, "pool": "elite", "idle": "mx/idle", "guard": "mx/block_idle", "kicks": true},
	"thrall": {"name": "Thrall", "weight": 1.1, "hp": 55.0, "outfit": "Male_Peasant", "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.3, "pace": 1.12, "light": ["au/thrall_swipe"], "heavy": ["au/thrall_chop"], "atk_pace": 1.0, "dmg": [18.0, 30.0],
		"reach": 1.75, "arc": 0.45, "block": 0.0, "parry": 0.0, "pool": "fodder", "idle": "mx/axe_idle", "guard": "mx/axe_block_idle", "kicks": true},
}
# sweeps cover a wide arc; everything else uses the type's arc
const WIDE_MOVES := {"au/halberd_sweep": -0.2, "au/knight_sweep": -0.4}
# blows no guard can stop: get out of the way (they get a red glint and a roar as the tell)
const UNBLOCKABLE := {"au/knight_overhead": true}
var T: Dictionary = {}
var idle_anim := "mx/idle"
var loco_anim := ""

@export var block_skill := 0.5
@export var parry_skill := 0.3

var target: Fighter
var model: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var sword: Sword
var sweep: BladeSweep

var state := "idle"
var state_t := 0.0
var anim_len := 1.0
var next_attack := 1.5
var circle_dir := 1.0
var circle_flip := 0.0
var step_intent := "drift"
var step_pace := 1.0
var pace := 1.0                 # this fighter's own speed (nobody moves exactly alike)
var read_swing := -1.0
var block_at := -1.0
var block_until := 0.0
var kicked_guard := false
var fled_emitted := false
var atk_heavy := false
var atk_landed := false
var atk_swooshed := false
const REACH := 1.75      # from his centre to yours when the blow lands
const ARC_COS := 0.45    # about 63 degrees either side of where he faces


func _resolve_blow(_dist: float, _fwd: Vector3) -> void:
	for f in get_tree().get_nodes_in_group("fighters"):
		var t := f as Fighter
		if t == self or t.dead or t.team == team:
			continue
		var to := t.global_position - global_position
		to.y = 0.0
		var arc: float = WIDE_MOVES.get(String(ap.current_animation), float(T.get("arc", ARC_COS)))
		if to.length() > float(T.get("reach", REACH)) or facing().dot(to.normalized()) < arc:
			continue
		# overheads find the head and shoulders, level cuts the body
		var zone: String
		var roll := randf()
		if atk_heavy:
			zone = "head" if roll < 0.35 else ("chest" if roll < 0.8 else "arm")
		else:
			zone = "chest" if roll < 0.45 else ("stomach" if roll < 0.75 else ("arm" if roll < 0.9 else "leg"))
		var elite: bool = T.get("pool", "") == "elite"
		var unblockable: bool = UNBLOCKABLE.has(String(ap.current_animation))
		var r := t.receive_blow(self, dmg_heavy if atk_heavy else dmg_light, zone, atk_heavy or elite, false, atk_heavy, false, -1.0, unblockable)
		if r == "block" or r == "parry":
			Fx.sound(self, "clang", sword.tip_point(), 0.0)
		elif r == "hit" or r == "guardbreak":
			Fx.blood(get_parent(), t.global_position + Vector3.UP * 1.3, -to.normalized() * -1.0 + Vector3.UP * 0.2, 14)
var closest_tip := 99.0
var closest_info := ""
var last_tip := Vector3.ZERO
var speed_log: PackedStringArray = []
var glint: OmniLight3D

# Attack timing as fractions of the clip: a long tell, then a fast blow.
const WINDUP_END := 0.3
const STRIKE_END := 0.72
const WINDUP_SPEED := 0.32   # the wind-up plays at a third of its speed
const STRIKE_SPEED := 1.5
# Measured per clip (blade speed over the clip): [wind-up ends, strike ends]. Sword_Regular_B is
# left out: its blade is already at full speed in the first frames, so it cannot be read.
const STRIKE_WINDOWS := {
	"Sword_Regular_A": [0.2, 0.7], "Sword_Regular_C": [0.3, 0.72],
	# Mixamo clips, from the hand-speed peaks measured when they were first imported
	"mx/slash": [0.3, 0.45], "mx/attack": [0.33, 0.56], "mx/axe_down": [0.22, 0.42],
	"mx/axe_horiz": [0.25, 0.44], "mx/axe_backhand": [0.24, 0.36], "mx/axe_360": [0.2, 0.41],
}
const AUTHORED_PACE := 1.0    # authored attacks carry their own wind-up (about 0.6 s light, 0.85 s heavy)
const ATK_DMG := 30.0
const ATK_HEAVY_DMG := 48.0

# Only a few attackers swing at once; the rest circle and wait their turn (horde etiquette).
# Fodder and elites take turns separately, so a horde can press you while an elite picks his moment.
static var tokens: Array = []
const MAX_TOKENS := 2
const POOL_SIZE := {"fodder": 1, "elite": 1}
## One blade at a time: fights are a back-and-forth, not a mob. A rushing party (the director's
## "rush" tactic) raises it to two.
static var max_attackers := 1


## Tokens are counted per target, so two factions fighting each other near you don't take turns
## with the blades aimed at you. (In the arena everyone's target is you, as before.)
static func take_token(r: Raider) -> bool:
	tokens = tokens.filter(func(x): return is_instance_valid(x) and not x.dead)
	if r in tokens:
		return true
	if _holders(r.target) >= max_attackers:
		return false
	tokens.append(r)
	return true


static func release_token(r: Raider) -> void:
	tokens.erase(r)


static func _holders(t: Fighter) -> int:
	return tokens.filter(func(x): return is_instance_valid(x) and not x.dead and x.target == t).size()


func is_waiting() -> bool:
	if self in Raider.tokens:
		return false
	return _holders(target) >= max_attackers


## Turn on someone else (the director's bridge uses this when factions clash near you).
func retarget(t: Fighter) -> void:
	if t == target:
		return
	release_token(self)
	target = t


# ------------------------------------------------------------------ director control
# In a raid the director moves a party until one of them notices you (engaged = false). In the
# arena everyone starts engaged.
signal noticed(who: Raider)
var engaged := true
var order_pos := Vector3.ZERO
var has_order := false
var order_speed := 1.4
var notice_range := 14.0


func engage() -> void:
	if engaged or dead:
		return
	engaged = true
	next_attack = now() + randf_range(0.8, 1.6)
	noticed.emit(self)


func disengage() -> void:
	if dead or not engaged:
		return
	engaged = false
	release_token(self)


## Walk toward the director's order and watch for the target: in front of him and within
## notice_range, or anywhere close, and he commits.
func _follow_order(dt: float) -> void:
	var v := Vector3.ZERO
	if has_order:
		var to := order_pos - global_position
		to.y = 0.0
		if to.length() > 0.6:
			v = to.normalized() * order_speed
			rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-5.0 * dt))
	_idle_move(v, dt)
	if target == null or target.dead or notice_range <= 0.0:
		return
	var to_t := target.global_position - global_position
	var d := to_t.length()
	var ahead := (-global_transform.basis.z).dot(to_t / maxf(d, 0.01))
	if d < notice_range and (ahead > -0.2 or d < notice_range * 0.35):
		engage()


var kind := "raider"
var role := "press"            # squad role: "press" (front), "flank" (works round), "hold" (waits for an opening)
var atk_feint := false
var no_block_until := 0.0      # after being baited by a feint
var leg_hurt_t := 0.0          # limping
var arm_hurt_t := 0.0          # slower swings
const RECOVER_TIME := 0.75     # open after every swing
const RAISE_PACE := 0.95       # a heavy's wind-up plays slow, settling into the top...
const LIGHT_RAISE_PACE := 1.15 # ...a light's is brisk but plain to see
const HEAVY_SPEEDUP := 1.25    # gold and red heavies: the wind-up only
const SWING_PACE := 1.8        # ...and the blow itself fast
var hold_left := 0.0
var lean := Vector2.ZERO        # body lean from movement (pitch, roll)
var trace_tick := -1
var hitstop_until := 0.0
# guard stamina per kind (their guard breaks when it runs out), and how often they feint
const GUARD_STAM := {"levy": 25.0, "marauder": 50.0, "halberdier": 75.0, "knight": 120.0, "raider": 75.0, "thrall": 40.0}
const FEINT := {"marauder": 0.15, "halberdier": 0.15, "raider": 0.15}
var dmg_light := ATK_DMG
var dmg_heavy := ATK_HEAVY_DMG
var heavy_chance := 0.3


func _ready() -> void:
	T = (TYPES.get(kind, TYPES.raider) as Dictionary).duplicate()
	T["feint"] = FEINT.get(kind, 0.0)
	display_name = T.name
	max_health = T.hp
	max_stamina = GUARD_STAM.get(kind, 75.0)
	armor = T.armor
	helmed = T.helmed
	poise = T.poise
	block_skill = T.block
	parry_skill = T.parry
	dmg_light = T.dmg[0]
	dmg_heavy = T.dmg[1]
	heavy_chance = 0.3 if (T.heavy as Array).size() > 0 else 0.0
	var outfit: String = T.outfit
	var weapon: String = T.weapon
	pace = randf_range(0.9, 1.1) * float(T.pace)
	fighter_ready()
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	var sc: float = T.get("scale", 1.0)
	cap.radius = 0.34 * sc
	cap.height = 1.8 * sc
	col.shape = cap
	col.position.y = 0.9 * sc
	add_child(col)
	var built := CharacterModel.build(outfit)
	model = built[0]
	skel = built[1]
	ap = built[2]
	model.rotation.y = PI  # the models face +Z, we face -Z
	model.scale = Vector3.ONE * sc
	add_child(model)
	# the block art style: a block body on the skeleton, coloured for the type
	Blocky.hide_skins(model)
	var look: Dictionary = (Blocky.LOOKS.get(kind, Blocky.LOOKS.levy) as Dictionary).duplicate()
	look["helmet"] = T.has("gear")
	Blocky.body(skel, look)
	if T.has("gear"):
		Armour.dress(skel, T.gear)
	# sword in the right hand
	var grip := BoneAttachment3D.new()
	grip.bone_name = "hand_r"
	skel.add_child(grip)
	sword = Sword.new(weapon)
	sword.position = Vector3(0.0, 0.08, 0.02)
	sword.rotation_degrees = Vector3(90, 0, 0)   # blade up from the fist, for the Mixamo hand angle
	grip.add_child(sword)
	# hands: fingers closed round the grip; the off hand on the shaft of a two-handed weapon
	var rig := GripRig.new()
	rig.weapon = sword
	rig.off_hand_at = {"halberd": 0.55, "greatsword": -0.14}.get(weapon, 0.0)
	skel.add_child(rig)
	_orient_weapon()
	sweep = BladeSweep.new(self, sword, 0.1)
	# hit zones on the bones
	_zone("Head", "head", _sphere(0.14))
	_zone("spine_03", "chest", _capsule(0.2, 0.5))
	_zone("spine_01", "stomach", _capsule(0.19, 0.4))
	for s in ["l", "r"]:
		_zone("upperarm_" + s, "arm", _capsule(0.07, 0.34), Vector3(0, 0.14, 0))
		_zone("lowerarm_" + s, "arm", _capsule(0.06, 0.3), Vector3(0, 0.13, 0))
		_zone("thigh_" + s, "leg", _capsule(0.1, 0.46), Vector3(0, 0.2, 0))
		_zone("calf_" + s, "leg", _capsule(0.08, 0.44), Vector3(0, 0.2, 0))
	idle_anim = T.idle
	_play(idle_anim, 0.0)
	loco_anim = idle_anim


func _orient_weapon() -> void:
	## The weapon sits at one fixed angle in the hand, the angle that faces its edge forward in
	## this stance (worked out by tools/author_anims.gd); the wrist in each attack does the rest.
	var spins: Dictionary = GripRig.spins()
	var sp: float = spins.get(idle_anim, 0.0)
	sword.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, sp)

func _zone(bone: String, zone: String, shape: Shape3D, offset := Vector3.ZERO) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	make_hitbox(att, zone, shape, Transform3D(Basis(), offset))


func _sphere(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s


func _capsule(r: float, h: float) -> CapsuleShape3D:
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = max(h, r * 2.0 + 0.01)
	return c


func _play(anim: String, blend := 0.15, speed := 1.0) -> void:
	if not ap.has_animation(anim):
		return
	ap.play(anim, blend, speed)
	anim_len = ap.get_animation(anim).length / max(speed, 0.01)


func _set_state(s: String) -> void:
	state = s
	state_t = 0.0


# ------------------------------------------------------------------ reactions

func hitstop(t: float) -> void:
	## freeze for a beat when a blade bites, then carry on
	hitstop_until = now() + t
	ap.speed_scale = 0.0
	get_tree().create_timer(t).timeout.connect(func(): if is_instance_valid(ap) and state != "attack": ap.speed_scale = 1.0)


func _abort_attack() -> void:
	sweep.end()
	ap.speed_scale = 1.0
	if glint:
		glint.queue_free()
		glint = null
	Raider.release_token(self)
	next_attack = now() + randf_range(0.8, 1.6)


## Committed to a big hit: a gold heavy shrugs off anything lighter than a heavy blow; a red
## (unblockable) one cannot be stopped at all.
func resists_stagger(power: float) -> bool:
	if state != "attack" or not atk_heavy:
		return false
	if UNBLOCKABLE.has(String(ap.current_animation)):
		return true
	return power < 1.0


func on_hurt(heavy: bool, zone: String) -> void:
	engage()
	if resists_stagger(last_hit_power):
		# he takes the wound but the blow keeps coming
		Fx.sound(self, "grunt", global_position + Vector3.UP * 1.6, -6.0, 0.8)
		if zone == "leg":
			leg_hurt_t = 5.0
		elif zone == "arm":
			arm_hurt_t = 5.0
		say("Unflinching")
		return
	Fx.sound(self, "grunt", global_position + Vector3.UP * 1.6, -2.0, randf_range(0.85, 1.1))
	# wounds that change the fight (Ashen March): a cut leg limps, a cut arm swings slower
	if zone == "leg":
		leg_hurt_t = 5.0
		say("Limping")
	elif zone == "arm":
		arm_hurt_t = 5.0
	# morale: badly hurt fodder may break and run
	if T.get("pool", "") == "fodder" and health < max_health * 0.2 and randf() < 0.2:
		flee()
		return
	# poise: the blow staggers (and interrupts) only if it is strong enough for this enemy.
	# Fodder (poise 0) is knocked out of any swing; elites shrug off light blows and keep coming.
	if last_hit_power >= poise and (heavy or poise <= 0.0):
		heavy = true
	elif poise > 0.0 and last_hit_power < poise:
		heavy = false
	if heavy:
		_abort_attack()
		_set_state("hurt")
		_play("mx/hit_gut", 0.08, 1.3)
		next_attack = now() + randf_range(0.6, 1.2)
		return
	# a light blow: flinch without losing the thread (an attack in progress keeps going)
	var lean := (0.22 if zone in ["head", "chest"] else 0.12) / (1.0 + poise)
	var tw := create_tween()
	tw.tween_property(model, "rotation:x", -lean, 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	velocity += -facing() * 1.2
	if state != "attack":
		next_attack = maxf(next_attack, now() + 0.4)


func _peak_frac(mv: Dictionary) -> float:
	## where the wind-up tops out, as a fraction of the move: the last key before the blow begins
	var peak := 0.0
	for k in mv.keys:
		if float(k.t) <= float(mv.strike[0]) - 0.05:
			peak = maxf(peak, float(k.t))
	return peak / float(mv.length)


func flee() -> void:
	if dead or state == "flee":
		return
	_abort_attack()
	say("Breaks and runs")
	_set_state("flee")
	team = "fled"          # out of the fight: no longer counted, no longer struck at
	remove_from_group("fighters")
	loco_anim = ""


func on_staggered(_t: float) -> void:
	_abort_attack()
	_set_state("hurt")
	_play("mx/hit_gut", 0.08, 1.2)


func on_blocked(_heavy: bool) -> void:
	pass


func weapon_weight() -> float:
	return float(T.get("weight", 1.0))


func on_stumble(t: float, push: Vector3) -> void:
	# rocked back on the guard: shoved, leaning back, and no swing until the feet are under him
	velocity += push
	next_attack = maxf(next_attack, now() + t + 0.15)
	if model and state != "hurt":
		var tw := create_tween()
		tw.tween_property(model, "rotation:x", 0.16 * minf(t / 0.3, 1.5), 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_property(model, "rotation:x", 0.0, t + 0.1).set_ease(Tween.EASE_IN_OUT)


const RAG := [
	# bone, child used for length, radius
	["pelvis", "spine_01", 0.15], ["spine_01", "spine_03", 0.16], ["spine_03", "neck_01", 0.17],
	["Head", "", 0.12],
	["upperarm_l", "lowerarm_l", 0.06], ["lowerarm_l", "hand_l", 0.05],
	["upperarm_r", "lowerarm_r", 0.06], ["lowerarm_r", "hand_r", 0.05],
	["thigh_l", "calf_l", 0.08], ["calf_l", "foot_l", 0.065],
	["thigh_r", "calf_r", 0.08], ["calf_r", "foot_r", 0.065],
]


func on_death(killer: Fighter) -> void:
	_abort_attack()
	_set_state("dead")
	collision_layer = 0
	collision_mask = LAYER_WORLD
	Fx.sound(self, "grunt", global_position + Vector3.UP * 1.6, 2.0, 0.7)
	# stagger a beat on the killing blow, then the body goes slack
	_play("mx/hit_gut", 0.06, 1.0)
	await get_tree().create_timer(0.22).timeout
	if is_instance_valid(self):
		_ragdoll((global_position - killer.global_position).normalized() if killer else -facing())


func _ragdoll(push: Vector3) -> void:
	ap.speed_scale = 0.0
	var sim := PhysicalBoneSimulator3D.new()
	skel.add_child(sim)
	for r in RAG:
		var bi := skel.find_bone(r[0])
		if bi < 0:
			continue
		var length := 0.22
		if r[1] != "":
			var ci := skel.find_bone(r[1])
			if ci >= 0:
				length = skel.get_bone_global_rest(ci).origin.distance_to(skel.get_bone_global_rest(bi).origin)
		var pb := PhysicalBone3D.new()
		pb.name = "PB_" + r[0]
		pb.bone_name = r[0]
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		pb.mass = 4.0 if r[0].begins_with("spine") or r[0] == "pelvis" else 1.5
		pb.collision_layer = 0
		pb.collision_mask = LAYER_WORLD
		pb.linear_damp = 0.4
		pb.angular_damp = 2.0
		# the body sits halfway along the bone; the joint stays at the bone's root
		pb.body_offset = Transform3D(Basis(), Vector3(0, -length * 0.5, 0))
		pb.joint_offset = Transform3D(Basis(), Vector3(0, length * 0.5, 0))
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = r[2]
		cap.height = max(length, r[2] * 2.0 + 0.02)
		cs.shape = cap
		pb.add_child(cs)
		sim.add_child(pb)
	sim.physical_bones_start_simulation()
	await get_tree().physics_frame
	for c in sim.get_children():
		if c is PhysicalBone3D and (c.bone_name == "spine_03" or c.bone_name == "Head"):
			(c as PhysicalBone3D).apply_central_impulse(push * 9.0 + Vector3.UP * 2.0)


# ------------------------------------------------------------------ brain

func _physics_process(dt: float) -> void:
	tick_fighter(dt)
	leg_hurt_t = maxf(0.0, leg_hurt_t - dt)
	arm_hurt_t = maxf(0.0, arm_hurt_t - dt)
	state_t += dt
	if dead:
		velocity = Vector3.ZERO
		move_and_slide()
		return
	if not engaged and state != "flee":
		_follow_order(dt)
		return
	if target == null or target.dead:
		_idle_move(Vector3.ZERO, dt)
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var fwd := to.normalized()
	var right := Vector3.UP.cross(fwd)
	# face the target; slowly during a wind-up, not at all once the blow is falling, so a
	# sideways dodge takes you out of its arc (as in Vermintide)
	var turn := 9.0
	if state == "attack":
		var cur_anim := String(ap.current_animation)
		var su := ap.current_animation_position / maxf(ap.current_animation_length, 0.01)
		var falling := false
		if cur_anim.begins_with("au/") and AuthoredMoves.MOVES.has(cur_anim.substr(3)):
			var mv: Dictionary = AuthoredMoves.MOVES[cur_anim.substr(3)]
			falling = su >= _peak_frac(mv)
		turn = 0.0 if falling else 2.5
	var want := atan2(-fwd.x, -fwd.z)
	rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-turn * dt))

	match state:
		"attack":
			# slow, readable wind-up; then the blow comes fast and hard
			var u := ap.current_animation_position / maxf(ap.current_animation_length, 0.01)
			var cur := String(ap.current_animation)
			var authored := cur.begins_with("au/")
			var win: Array = STRIKE_WINDOWS.get(cur, [WINDUP_END, STRIKE_END])
			if authored:
				# hand-authored moves carry their own timing: exact strike, no time-warping
				var mv: Dictionary = AuthoredMoves.MOVES[cur.substr(3)]
				win = [float(mv.strike[0]) / float(mv.length), float(mv.strike[1]) / float(mv.length)]
			var w_end: float = win[0]
			var s_end: float = win[1]
			var striking := u >= w_end and u < s_end
			if authored:
				# Stormvermin rhythm: a slow raise, a held beat at the top, then the blow comes fast
				var mv2: Dictionary = AuthoredMoves.MOVES[cur.substr(3)]
				# the top of the wind-up: the last key before the blow starts (the fully drawn-back pose)
				var raise_end := _peak_frac(mv2)
				var sp := 1.0
				if u < raise_end:
					# a light blow raises briskly (short, but plain to see); a heavy one slowly.
					# Either way the raise slows as it reaches the top, the way a body gathers itself.
					var base := (RAISE_PACE if atk_heavy else LIGHT_RAISE_PACE) * float(T.atk_pace) * (0.8 if arm_hurt_t > 0.0 else 1.0)
					var r := clampf(u / maxf(raise_end, 0.001), 0.0, 1.0)
					sp = base * lerpf(1.0, 0.4 if atk_heavy else 0.6, smoothstep(0.65, 1.0, r))
				elif hold_left > 0.0:
					sp = 0.15              # a breath at the top, still moving: never a dead stop
					hold_left -= dt
				elif u < s_end:
					# then it comes down hard: fast from the first instant, faster into the impact
					var p := clampf((u - raise_end) / maxf(s_end - raise_end, 0.001), 0.0, 1.0)
					sp = lerpf(SWING_PACE, SWING_PACE * 1.5, p)
				else:
					# follow-through: the weight carries on and bleeds off
					var q := clampf((u - s_end) / 0.15, 0.0, 1.0)
					sp = lerpf(1.6, 0.9, q)
				if atk_heavy and u < raise_end:
					sp *= HEAVY_SPEEDUP   # only the wind-up is quicker; the fall of the blade stays readable
				if now() < hitstop_until:
					sp = 0.0
				ap.speed_scale = sp
				if striking and glint:
					glint.queue_free()
					glint = null
			elif u < w_end:
				ap.speed_scale = WINDUP_SPEED if ap.speed_scale > 0.0 else 0.0
			elif u < s_end:
				ap.speed_scale = STRIKE_SPEED if ap.speed_scale > 0.0 else 0.0
				if glint:
					glint.queue_free()
					glint = null
			else:
				ap.speed_scale = 1.0 if ap.speed_scale > 0.0 else 0.0
			# a feint: the wind-up breaks off to bait a parry, and he comes again a moment later
			if atk_feint and u > w_end * 0.6:
				say("Feint")
				_abort_attack()
				next_attack = now() + randf_range(0.35, 0.6)
				_set_state("idle")
				_play(idle_anim, 0.15)
				loco_anim = idle_anim
				return
			if striking and not atk_swooshed:
				atk_swooshed = true
				Fx.sound(self, "swoosh", sword.tip_point(), 2.0, 0.75 if atk_heavy else 0.9)
			# The blow lands at the middle of the strike: whoever is in reach and in front takes it.
			# (The clip is for reading the attack; the hit is decided here, as in Vermintide.)
			if striking and not atk_landed and u >= (w_end + s_end) * 0.5:
				atk_landed = true
				_resolve_blow(dist, fwd)
			if u >= 0.9 or state_t > 4.0:
				ap.speed_scale = 1.0
				# after a swing he is open for a moment: no guard, slow on his feet (your turn)
				_set_state("recover")
				_play(idle_anim, 0.25)
				loco_anim = idle_anim
				next_attack = now() + randf_range(2.0, 3.2)
				Raider.release_token(self)
			# creep in during the wind-up, step through as the blow falls
			# (the clips swing in place and fall short otherwise)
			var lunge := Vector3.ZERO
			if u < w_end and dist > 1.6:
				lunge = fwd * 1.6
			elif striking and u < (w_end + s_end) * 0.5 and dist > 1.35:
				lunge = fwd * 5.0
			_idle_move(lunge, dt)
			return
		"hurt":
			if state_t >= min(anim_len, 0.7) and stagger_t <= 0.0:
				_set_state("idle")
				_play(idle_anim, 0.2)
			_idle_move(Vector3.ZERO, dt)
			return
		"recover":
			if state_t >= RECOVER_TIME:
				_set_state("idle")
			_idle_move(-fwd * 0.25, dt)
			return
		"flee":
			# broken: run for the trees, out of the fight
			raise_guard(false)
			_idle_move(-fwd * SPEED * 1.2, dt)
			_locomotion()
			if state_t > 6.0:
				died.emit(self)
				queue_free()
			return
		"guard":
			# baited: a feint drew the guard up for nothing; it drops and stays down a moment
			if target is Player and (target as Player).feint_at > guard_since:
				say("Baited")
				raise_guard(false)
				no_block_until = now() + 1.0
				_set_state("idle")
				_play(idle_anim, 0.15)
				return
			if now() >= block_until:
				raise_guard(false)
				_set_state("idle")
				_play(idle_anim, 0.2)
			_idle_move(-fwd * 0.3, dt)
			return

	# ---- reading the opponent
	if target is Player:
		var p := target as Player
		if p.phase == Player.Phase.WINDUP and p.phase_t < 0.05 and dist < 3.0 and read_swing != p.swing.hash():
			read_swing = p.swing.hash()
			if randf() < block_skill and now() >= no_block_until:
				var lead: float = p.swing.windup - p.phase_t
				block_at = now() + (max(0.0, lead - randf_range(0.03, 0.15)) if randf() < parry_skill else 0.05)
		if T.get("kicks", false) and p.guard_up and now() - p.guard_since > 0.9 and dist < 1.8 and not kicked_guard:
			kicked_guard = true
			if randf() < 0.6:
				say("Kick")
				p.receive_blow(self, 5.0, "chest", false, true)
				return
		if not p.guard_up:
			kicked_guard = false
	if block_at > 0.0 and now() >= block_at:
		block_at = -1.0
		raise_guard(true)
		block_until = now() + randf_range(0.6, 1.0)
		_set_state("guard")
		_play(T.guard, 0.1, 1.0)
		return

	# ---- footwork: people don't orbit at a constant speed. They pick a short intention (hold,
	# drift, step in, give ground), commit to it for a beat, then pick again.
	if now() > circle_flip:
		# each intention has its own speed: a slow stalk, a drift, a quick dart, a sudden rush
		var roll := randf()
		if roll < 0.2:
			step_intent = "hold"
			circle_flip = now() + randf_range(0.3, 0.9)
		elif roll < 0.45:
			step_intent = "drift"           # slow stalking sideways
			circle_dir = -circle_dir if randf() < 0.45 else circle_dir
			step_pace = randf_range(0.25, 0.5)
			circle_flip = now() + randf_range(0.8, 1.6)
		elif roll < 0.6:
			step_intent = "drift"           # a quick shuffle round
			circle_dir = -circle_dir if randf() < 0.5 else circle_dir
			step_pace = randf_range(0.9, 1.3)
			circle_flip = now() + randf_range(0.25, 0.5)
		elif roll < 0.78:
			step_intent = "in"              # a dart in
			step_pace = randf_range(1.0, 1.5)
			circle_flip = now() + randf_range(0.2, 0.45)
		elif roll < 0.9:
			step_intent = "out"             # give ground
			step_pace = randf_range(0.5, 1.1)
			circle_flip = now() + randf_range(0.25, 0.6)
		else:
			step_intent = "rush"            # a sudden burst to close
			step_pace = randf_range(1.5, 1.9)
			circle_flip = now() + randf_range(0.3, 0.5)
	var move := Vector3.ZERO
	# those waiting their turn hang back a little and look for a way round
	var waiting := is_waiting()
	var near := 3.0 if waiting else 1.9
	var far := 3.8 if waiting else 2.6
	if role == "hold" and waiting:
		near = 3.6
		far = 4.4
	var flanking := role == "flank" and waiting and dist < 6.0
	if flanking:
		# work round to the target's side or back, where his guard costs him twice
		var behind: Vector3 = target.global_position - target.facing() * 2.2 + Vector3.UP.cross(target.facing()) * circle_dir * 1.2
		var to_spot := behind - global_position
		to_spot.y = 0.0
		move = to_spot.normalized() * clampf(to_spot.length(), 0.0, 1.0)
	elif dist > far + 2.5:
		move = fwd * 1.6                      # run in from range
	elif dist > far:
		move = fwd
	elif dist < near - 0.6:
		move = -fwd * 0.8
	else:
		match step_intent:
			"hold":
				move = Vector3.ZERO
			"drift":
				move = (right * circle_dir + fwd * (0.25 if dist > near else 0.0)) * step_pace
			"in":
				move = fwd * 0.8 * step_pace if dist > near - 0.2 else right * circle_dir * 0.4
			"out":
				move = -fwd * 0.6 * step_pace
			"rush":
				move = fwd * step_pace if dist > near - 0.3 else Vector3.ZERO
	move *= pace * (0.55 if leg_hurt_t > 0.0 else 1.0)   # a cut leg makes him limp
	# keep apart from the others
	for f in get_tree().get_nodes_in_group("fighters"):
		if f != self and f != target and not f.dead:
			var away: Vector3 = global_position - f.global_position
			away.y = 0.0
			if away.length() < 1.3:
				move += away.normalized() * (1.3 - away.length()) * 1.5
	_idle_move(move * SPEED, dt)

	# ---- pick a moment; punish a staggered or recovering opponent
	var opening := target.stagger_t > 0.0
	# the one holding back strikes only when you are busy with someone else
	var busy := target is Player and (target as Player).phase != Player.Phase.READY
	var allowed := role != "hold" or busy or get_tree().get_nodes_in_group("fighters").filter(func(f): return f != self and f.team == team and not f.dead).is_empty()
	if allowed and dist < 2.3 and (now() >= next_attack or opening) and Raider.take_token(self):
		atk_heavy = randf() < heavy_chance and not (T.heavy as Array).is_empty()   # a levy has no heavy
		atk_feint = randf() < float(T.get("feint", 0.0))
		# the held beat at the top: a little longer for heavies, never quite the same twice
		# heavies hold at the top for a long beat; lights barely pause
		hold_left = randf_range(0.04, 0.09) if atk_heavy else 0.0
		atk_landed = false
		atk_swooshed = false

		_set_state("attack")
		var pool: Array = T.heavy if atk_heavy else T.light
		var anim: String = pool[randi() % pool.size()]
		_play(anim, 0.25, 1.0)
		# the tell: a shout, and for a heavy a glint along the blade
		var no_block := UNBLOCKABLE.has(anim)
		Fx.sound(self, "grunt", global_position + Vector3.UP * 1.6, 8.0 if no_block else (4.0 if atk_heavy else 0.0), 0.55 if no_block else (0.7 if atk_heavy else 0.95))
		if atk_heavy:
			# the heavy's tell: the weapon flares (gold: block or parry it; red: unblockable, dodge)
			glint = OmniLight3D.new()
			glint.light_color = Color(1.0, 0.12, 0.06) if no_block else Color(1.0, 0.72, 0.3)
			glint.light_energy = 7.0 if no_block else 5.0
			glint.omni_range = 2.5
			glint.light_volumetric_fog_energy = 3.0
			sword.add_child(glint)
			glint.position = (sword.get_node("Tip") as Node3D).position * 0.92   # at the weapon's head
			var flare := MeshInstance3D.new()
			var fm := SphereMesh.new()
			fm.radius = 0.09
			fm.height = 0.18
			flare.mesh = fm
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = glint.light_color
			mat.emission_enabled = true
			mat.emission = glint.light_color
			mat.emission_energy_multiplier = 8.0
			flare.material_override = mat
			glint.add_child(flare)
			var tw := create_tween().set_loops(4)
			tw.tween_property(flare, "scale", Vector3.ONE * 1.8, 0.12)
			tw.tween_property(flare, "scale", Vector3.ONE * 0.8, 0.12)
		next_attack = now() + 99.0


func _idle_move(v: Vector3, dt: float) -> void:
	var before := Vector3(velocity.x, 0, velocity.z)
	var flat := before.move_toward(v, 14.0 * dt)   # a little weight on starts and stops
	velocity.x = flat.x
	velocity.z = flat.z
	# lean into the movement: forward when setting off or rushing, back when braking, into the side-step
	if dt > 0.0 and not dead:
		var acc := global_transform.basis.inverse() * ((flat - before) / dt)
		var vel_local := global_transform.basis.inverse() * flat
		var want_pitch := clampf(acc.z * 0.02 + vel_local.z * 0.025, -0.14, 0.14)
		var want_roll := clampf(-acc.x * 0.015 - vel_local.x * 0.02, -0.1, 0.1)
		lean = lean.lerp(Vector2(want_pitch, want_roll), 1.0 - pow(0.004, dt))
		if model and state != "hurt":
			model.rotation.x = lean.x
			model.rotation.z = lean.y
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * dt
	move_and_slide()
	if state == "idle" and not dead:
		_locomotion()


func _locomotion() -> void:
	## pick the walk, back-step or strafe clip from how we are actually moving, and match its pace
	var local := global_transform.basis.inverse() * Vector3(velocity.x, 0, velocity.z)
	var spd := local.length()
	var want := idle_anim
	var clip_speed := 1.0
	if spd > 0.35:
		var fwd := -local.z
		var side := local.x
		if absf(fwd) >= absf(side):
			if fwd > 0.0:
				want = "mx/run_f" if spd > 3.2 else "mx/walk_f"
				clip_speed = 3.6 if spd > 3.2 else 1.4
			else:
				want = "mx/walk_b"
				clip_speed = 1.2
		else:
			want = "mx/strafe_r" if side > 0.0 else "mx/strafe_l"
			clip_speed = 1.3
	if want != loco_anim:
		loco_anim = want
		_play(want, 0.22)
	if ap.speed_scale > 0.0:
		ap.speed_scale = clampf(spd / clip_speed, 0.6, 1.6) if want != idle_anim else 1.0
