class_name Raider
extends Fighter
## A melee enemy: keeps to the edge of reach, circles, picks a moment, reads your wind-ups to
## guard or parry, shoves you if you hide behind your guard. Moves and reacts with Mixamo clips
## baked onto the Quaternius skeleton; attacks are played with a slowed, readable wind-up.

const SPEED := 3.0
## The roster. Roles follow Vermintide's: fodder that swarms and dies to anything, tougher
## fodder, an armoured elite, a heavily armoured elite. Names and looks are Ashen March's own.
##   light/heavy: attack clips; pace: playback speed of attacks; reach: centre-to-centre metres;
##   arc: cos of the half-angle the blow covers (sweeps go wide); pool: whose turn to swing.
const TYPES := {
	"levy": {"name": "Levy", "weight": 0.9, "hp": 35.0, "outfit": "Male_Peasant", "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.0, "pace": 1.15, "light": ["au/thrall_swipe"], "heavy": [], "atk_pace": 1.35, "dmg": [9.0, 0.0],
		"reach": 1.65, "arc": 0.5, "parry": 0.0, "pool": "fodder", "idle": "mx/axe_idle", "guard": "mx/axe_block_idle", "shoves": false},
	"marauder": {"name": "Marauder", "weight": 1.0, "hp": 75.0, "outfit": "Male_Peasant", "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.5, "pace": 1.08, "light": ["au/raider_cut"], "heavy": ["au/thrall_chop"], "atk_pace": 1.1, "dmg": [16.0, 30.0],
		"reach": 1.75, "arc": 0.45, "parry": 0.05, "pool": "fodder", "idle": "mx/idle", "guard": "mx/block_idle", "shoves": true},
	"halberdier": {"name": "Halberdier", "weight": 1.4, "hp": 150.0, "outfit": "Male_Ranger", "weapon": "halberd", "armor": "armored", "helmed": true,
		"poise": 1.0, "pace": 0.95, "light": ["au/halberd_sweep"], "heavy": ["au/halberd_overhead"], "atk_pace": 1.0, "dmg": [24.0, 45.0],
		"reach": 2.5, "arc": 0.3, "parry": 0.15, "pool": "elite", "idle": "mx/idle", "guard": "mx/block_idle", "shoves": false,
		"gear": "halberdier"},
	"knight": {"name": "Knight", "weight": 1.7, "hp": 380.0, "outfit": "Male_Ranger", "weapon": "greatsword", "armor": "super", "helmed": true,
		"poise": 1.6, "pace": 0.82, "light": ["au/knight_sweep"], "heavy": ["au/knight_overhead"], "atk_pace": 0.9, "dmg": [32.0, 62.0],
		"reach": 2.5, "arc": 0.3, "parry": 0.0, "pool": "elite", "idle": "mx/idle", "guard": "mx/block_idle", "shoves": false,
		"gear": "knight", "scale": 1.12},
	# the original duellists, kept for --duel
	"raider": {"name": "Raider", "weight": 1.0, "hp": 160.0, "outfit": "Male_Ranger", "weapon": "sword", "armor": "none", "helmed": false,
		"poise": 0.8, "pace": 1.0, "light": ["au/raider_cut"], "heavy": ["au/raider_overhead"], "atk_pace": 1.0, "dmg": [30.0, 48.0],
		"reach": 1.75, "arc": 0.45, "parry": 0.3, "pool": "elite", "idle": "mx/idle", "guard": "mx/block_idle", "shoves": true},
	"thrall": {"name": "Thrall", "weight": 1.1, "hp": 55.0, "outfit": "Male_Peasant", "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.3, "pace": 1.12, "light": ["au/thrall_swipe"], "heavy": ["au/thrall_chop"], "atk_pace": 1.0, "dmg": [18.0, 30.0],
		"reach": 1.75, "arc": 0.45, "parry": 0.0, "pool": "fodder", "idle": "mx/axe_idle", "guard": "mx/axe_block_idle", "shoves": true},
}
# sweeps cover a wide arc; everything else uses the type's arc
const WIDE_MOVES := {"au/halberd_sweep": -0.2, "au/knight_sweep": -0.4}
# blows no guard can stop: get out of the way (they get a red glint and a roar as the tell)
const UNBLOCKABLE := {"au/knight_overhead": true}
var T: Dictionary = {}
var idle_anim := "mx/idle"
var loco_anim := ""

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
var shoved_guard := false
var fled_emitted := false
var atk_heavy := false
var atk_landed := false
var atk_swooshed := false
const REACH := 1.75      # from his centre to yours when the blow lands
const ARC_COS := 0.45    # about 63 degrees either side of where he faces


func _resolve_blow(_dist: float, _fwd: Vector3) -> void:
	for f in get_tree().get_nodes_in_group("fighters"):
		var t := f as Fighter
		if t.dead or spares(t):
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
		var unblockable: bool = atk_unblockable
		var r := t.receive_blow(self, dmg_heavy if atk_heavy else dmg_light, zone, atk_heavy or elite, atk_heavy, BlowRules.kind_of(weapon_def), -1.0, unblockable, float(weapon_def.get("pen", 0.0)))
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
	if _holders(r.target) >= r.attacker_limit():
		return false
	tokens.append(r)
	return true


## How many may swing at his target at once: his party's tactic says (attackers), else the arena's.
func attacker_limit() -> int:
	return attackers if attackers > 0 else max_attackers


static func release_token(r: Raider) -> void:
	tokens.erase(r)


static func _holders(t: Fighter) -> int:
	return tokens.filter(func(x): return is_instance_valid(x) and not x.dead and x.target == t).size()


func is_waiting() -> bool:
	if self in Raider.tokens:
		return false
	return _holders(target) >= attacker_limit()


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
## A man of a wary or timid party who has been crowded, outstayed or struck: his party sets on you.
signal provoked(who: Raider)

var friendly := false   # his side lets you be (Standing): he watches you but does not set on you unless struck
var engaged := true
var order_pos := Vector3.ZERO
var has_order := false
var order_speed := 1.4
var notice_range := 14.0       # the arena's: no walls there, he notices at once within this
var attackers := 0             # how many of his party may swing at once (0: the arena's max_attackers)


func engage() -> void:
	if engaged or dead:
		return
	engaged = true
	looking = false
	lost_t = 0.0
	next_attack = now() + randf_range(0.3, 0.8)
	noticed.emit(self)


func disengage() -> void:
	if dead or not engaged:
		return
	engaged = false
	standoff = 0
	release_token(self)


## Walk toward the director's order. In a raid he watches as he goes (Senses): what he half sees
## or hears he goes to look at, and once he is sure of you he commits. In the arena he notices
## anyone in front of him and within notice_range, or anywhere close.
func _follow_order(dt: float) -> void:
	if layout:
		_sense(dt)
		if engaged:
			return
		if looking:
			_look_about(dt)
			return
	var v := Vector3.ZERO
	if has_order:
		var to := order_pos - global_position
		to.y = 0.0
		if to.length() > 0.6:
			v = to.normalized() * order_speed
			rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-5.0 * dt))
	_idle_move(v, dt)
	if layout:
		_glance(dt, v == Vector3.ZERO)
	if layout or target == null or target.dead or notice_range <= 0.0:
		return
	var to_t := target.global_position - global_position
	var d := to_t.length()
	var ahead := (-global_transform.basis.z).dot(to_t / maxf(d, 0.01))
	if d < notice_range and (ahead > -0.2 or d < notice_range * 0.35):
		engage()


# ------------------------------------------------------------------ what he notices (in a raid)
# As the browser version had it: he sees you only where he is looking and no wall stands between,
# grows sure of you over a moment (Senses), comes to look at what he half saw or heard, and when
# he loses you in a fight he goes to where you were and searches the corners round about.

## Set by a raid: the tile map (walls he cannot see through or walk through), the light, the clock.
static var layout: TileLayout = null
static var dusk := 0.0
static var raid_time := 999.0
const SENSE_EVERY := 0.12
const LOOK_PACE := 0.55        # of his running pace, going to look
const LOOK_GIVE_UP := 12.0     # seconds walking to a place before he gives it up
const SEARCH_ROUND := 12.0     # metres round where he lost you that he searches
const LOSE_AFTER := 16.0       # seconds chasing where you were before he stops and searches
const NOISE_REACH := 30.0      # a fight is heard this far off
const SEARCH_CORNERS := 4      # corners he searches when he loses you (one more if he is skilled)
var view := 30.0               # metres he sees a standing man by day (FactionDb.UNITS)
var skill := 0.5
var load_kg := 0.0             # what he wears and carries (UnitKits.expected_load): it slows him (Burden)
var weapon_def: Dictionary = {}  # the weapon his kind carries (UnitKits.main_weapon): its weight and guard, its cost to swing
var kit: Dictionary = {}       # slot -> Item: what he was dressed in (UnitKits.roll); his load, weapon
                               # and armour come from it, and his body drops it
var shirt := Color(0, 0, 0, 0) # his gang's cloth (GangStyles), or none
var shield_paint := Color(0, 0, 0, 0)   # his shield's face: his gang's or his side's colour (WarbandBridge)
var shield_mark := ""                   # and its device (ShieldModel)
var shield_model: ShieldModel
const TOP_PACE := 1.7          # a beast's fastest, in SPEED (a man's is Burden.top_speed)
var awareness := 0.0
var sees_target := false
var last_seen := Vector3.ZERO
var lost_t := 0.0
var looking := false
var poi := Vector3.ZERO
var look_t := 0.0
var look_wait := 0.0
var search_left := 0
var _sense_t := 0.0
var _glance_t := randf_range(Senses.GLANCE_EVERY.x, Senses.GLANCE_EVERY.y)
var _glance_left := 0.0
var _glance_from := 0.0
var _glance_to := 0.0
const GLANCE_BACK := 0.8       # seconds turning back after a glance
var _path: Array[Vector2] = []
var _path_goal := Vector2.INF
var _path_t := 0.0


func _sense(dt: float) -> void:
	_sense_t -= dt
	if _sense_t > 0.0:
		return
	_sense_t = SENSE_EVERY
	var band := _view_band(target)
	sees_target = band != "none"
	if sees_target:
		last_seen = target.global_position
		lost_t = 0.0
		if engaged:
			return
		var crouched := _crouched(target)
		var sight_m := Senses.sight(view, dusk, crouched, false, raid_time) * target.seen_mult()
		awareness += Senses.gain(global_position.distance_to(target.global_position), sight_m, crouched, band == "edge") * SENSE_EVERY
		if awareness >= Senses.SURE and friendly and target is Player:
			awareness = Senses.SURE - 0.05   # he knows you, and lets you be
		elif awareness >= Senses.SURE:
			engage()
		elif awareness > Senses.SUSPECT and not looking:
			come_to_look(target.global_position, awareness)
	elif not engaged:
		awareness = maxf(0.0, awareness - Senses.FADE * SENSE_EVERY)


func _can_see(t: Fighter) -> bool:
	return _view_band(t) != "none"


## Where he has you in his sight (Senses.view_band): "full", "edge" or "none" (too far, behind
## him, still at the edge of his eye, or a wall between).
func _view_band(t: Fighter) -> String:
	if t == null or not is_instance_valid(t) or t.dead:
		return "none"
	var to := t.global_position - global_position
	var flat := Vector2(to.x, to.z)
	var crouched := _crouched(t)
	if flat.length() > Senses.sight(view, dusk, crouched, engaged, raid_time) * t.seen_mult():
		return "none"
	var face := facing()
	var where := "fighting" if engaged else ("looking" if looking else "idle")
	var moving := Vector2(t.velocity.x, t.velocity.z).length() > Senses.MOVING
	var band := Senses.view_band(where, Vector2(face.x, face.z), flat, crouched, moving)
	if band == "none" or not sees_point(t.global_position):
		return "none"
	return band


## Whether nothing stands between him and a place (the tile map's walls).
func sees_point(p: Vector3) -> bool:
	return layout == null or layout.sees(Vector2(global_position.x, global_position.z), Vector2(p.x, p.z))


static func _crouched(t: Fighter) -> bool:
	return t is Player and (t as Player).crouching


## Standing at his ease he looks about now and then (Senses.GLANCE_*): round over his shoulder for a
## moment, then back the way he was facing. Walking, he looks where he goes.
func _glance(dt: float, standing: bool) -> void:
	if not standing:
		_glance_left = 0.0
		return
	if _glance_left > 0.0:
		_glance_left -= dt
		var aim := _glance_to if _glance_left > GLANCE_BACK else _glance_from
		rotation.y = lerp_angle(rotation.y, aim, 1.0 - exp(-7.0 * dt))
		return
	_glance_t -= dt
	if _glance_t <= 0.0:
		_glance_t = randf_range(Senses.GLANCE_EVERY.x, Senses.GLANCE_EVERY.y)
		turn_toward_angle(rotation.y + randf_range(-Senses.GLANCE_TURN, Senses.GLANCE_TURN))


## He turns his head that way at once (a sound, a glance), and back again after.
func turn_toward(at: Vector3) -> void:
	var to := at - global_position
	if engaged or looking or Vector2(to.x, to.z).length() < 0.3:
		return
	turn_toward_angle(atan2(-to.x, -to.z))


func turn_toward_angle(yaw: float) -> void:
	if _glance_left <= 0.0:
		_glance_from = rotation.y
	_glance_to = yaw
	_glance_left = Senses.GLANCE_FOR + GLANCE_BACK

## Something half seen or heard: he goes to look. search: how many corners round about he tries
## once there, if it was you he lost.
func come_to_look(at: Vector3, aware := 0.35, cry := "huh", search := 0) -> void:
	if engaged or dead or state == "flee":
		return
	awareness = maxf(awareness, aware)
	if not looking and cry != "" and randf() < 0.7:
		voice(cry, -4.0)
	looking = true
	poi = at
	look_t = 0.0
	look_wait = randf_range(2.5, 4.0)
	search_left = maxi(search_left, search)


func _look_about(dt: float) -> void:
	look_t += dt
	var to := poi - global_position
	to.y = 0.0
	if to.length() > 1.2 and look_t < LOOK_GIVE_UP:
		var way := _way_to(poi)
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-6.0 * dt))
		_idle_move(way * SPEED * LOOK_PACE, dt)
		return
	_idle_move(Vector3.ZERO, dt)
	rotation.y += 1.3 * dt          # turning about, looking
	look_wait -= dt
	if look_wait > 0.0:
		return
	if search_left > 0:
		search_left -= 1
		awareness = maxf(awareness, 0.5)
		poi = _spot_near(last_seen, SEARCH_ROUND)
		look_t = 0.0
		look_wait = randf_range(1.5, 3.0)
		return
	looking = false
	if randf() < 0.6:
		voice("hmph", -4.0)


## A place he could stand, somewhere round a point.
func _spot_near(at: Vector3, radius: float) -> Vector3:
	for i in 8:
		var p := Vector2(at.x, at.z) + Vector2(randf_range(-radius, radius), randf_range(-radius, radius))
		if layout.walkable_at(p):
			return Vector3(p.x, at.y, p.y)
	return at


## Fighting, he has lost sight of you: to where he saw you last, at a run, and if you are not
## there he gives up the fight and searches round about. Returns true while he is about it.
func _hunt_lost(dt: float) -> bool:
	lost_t += dt
	var to := last_seen - global_position
	to.y = 0.0
	if to.length() > 1.5 and lost_t < LOSE_AFTER:
		var way := _way_to(last_seen)
		_idle_move(way * SPEED * 1.2, dt)
		return true
	disengage()
	come_to_look(_spot_near(last_seen, 3.0), 0.6, "call", SEARCH_CORNERS + (1 if skill > 0.5 else 0))
	return true


## A footfall heard (Senses.step_heard: how far it carries): men in reach who are not fighting grow
## warier with each, half as far through a wall, and past Senses.SUSPECT turn and come to look.
## Hearing alone never makes a man sure of you.
static func hear_step(tree: SceneTree, at: Vector3, reach: float) -> void:
	if layout == null or tree == null or reach <= 0.0:
		return
	var here := Vector2(at.x, at.z)
	for f in tree.get_nodes_in_group("fighters"):
		var r := f as Raider
		if r == null or r.engaged or r.dead or r.state == "flee":
			continue
		var d := r.global_position.distance_to(at)
		if d >= reach:
			continue
		var heard_reach := reach * (Senses.THROUGH_WALL if layout.hushed(Vector2(r.global_position.x, r.global_position.z), here) else 1.0)
		var gain := Senses.hearing_gain(d, heard_reach)
		if gain <= 0.0:
			continue
		r.awareness = minf(Senses.HEARING_TOPS, r.awareness + gain)
		if r.awareness > Senses.SUSPECT:
			r.come_to_look(at, r.awareness)
		else:
			r.turn_toward(at)   # what was that? his head comes round, and his eyes do the rest


## A fight is heard: men within reach of it who are not fighting come to look.
static func hear(tree: SceneTree, at: Vector3, reach := NOISE_REACH) -> void:
	if layout == null or tree == null:
		return
	for f in tree.get_nodes_in_group("fighters"):
		var r := f as Raider
		if r and not r.engaged and not r.dead and r.global_position.distance_to(at) < reach:
			r.come_to_look(at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.35)


## Which way to go to reach a place: straight if nothing is in the way, else round by the tile
## map's paths (replanned now and then, and when the place moves).
func _way_to(goal: Vector3) -> Vector3:
	var here := Vector2(global_position.x, global_position.z)
	var to := Vector2(goal.x, goal.z)
	var step := to
	if layout and not layout.clear_walk(here, to):
		_path_t -= get_physics_process_delta_time()
		if _path.is_empty() or _path_t <= 0.0 or _path_goal.distance_to(to) > 2.5:
			_path = layout.path(here, to)
			_path_t = randf_range(0.8, 1.1)
			_path_goal = to
		while _path.size() > 1 and here.distance_to(_path[0]) < 0.7:
			_path.pop_front()
		if _path.size() > 1 and layout.clear_walk(here, _path[1]):
			_path.pop_front()
		if not _path.is_empty():
			step = _path[0]
	else:
		_path.clear()
	var d := Vector3(step.x - here.x, 0.0, step.y - here.y)
	return d.normalized() if d.length() > 0.01 else Vector3.ZERO


var kind := "raider"
var role := "press"            # squad role: "press" (front), "flank" (works round), "hold" (waits for an opening)
## A party not set on blood (wary or timid: the bridge says) does not rush you once it has seen
## you: it faces you and keeps its distance. 1 wary: holds its ground and warns you off, and sets
## on you if you crowd it (crowd, metres) or will not go away. 2 timid: gives ground, and runs if
## you press it. Strike any one of them and the matter is settled for all.
var standoff := 0
var crowd := 6.0
var warn_t := 0.0
const WARY_KEEP := 7.8
const TIMID_KEEP := 11.5
const TIMID_RUN := 4.7         # press a timid man this close and he runs for it
const OUTSTAYED := 9.0         # seconds a wary man stands you within WARN_NEAR before he has had enough
const WARN_NEAR := 14.0
var backoff_t := 0.0           # giving ground: after a swing, from a raised guard, short of breath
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
const GUARD_STAM := {"levy": 12.5, "marauder": 25.0, "halberdier": 37.5, "knight": 60.0, "raider": 37.5, "thrall": 20.0}
const FEINT := {"marauder": 0.15, "halberdier": 0.15, "raider": 0.15}
var dmg_light := ATK_DMG
var dmg_heavy := ATK_HEAVY_DMG
var heavy_chance := 0.3
var unblockable_chance := 0.0   # a boss: the share of his heavies no guard can stop (a red glint)
var atk_unblockable := false


func _ready() -> void:
	T = (TYPES.get(kind, TYPES.raider) as Dictionary).duplicate()
	T["feint"] = FEINT.get(kind, 0.0)
	display_name = T.name
	max_health = T.hp
	max_stamina = GUARD_STAM.get(kind, 75.0)
	armor = T.armor
	helmed = T.helmed
	poise = T.poise
	parry_skill = T.parry
	dmg_light = T.dmg[0]
	dmg_heavy = T.dmg[1]
	heavy_chance = 0.3 if (T.heavy as Array).size() > 0 else 0.0
	var unit: Dictionary = FactionDb.UNITS.get(kind, {})
	view = float(unit.get("view", view))
	skill = float(unit.get("skill", skill))
	load_kg = UnitKits.expected_load(kind)
	weapon_def = ItemDb.def(UnitKits.main_weapon(kind)) if UnitKits.main_weapon(kind) != "" else {}
	if not kit.is_empty():
		load_kg = UnitKits.weight_of(kit)
		if kit.has("weapon"):
			weapon_def = (kit.weapon as Item).def()
			_take_up(weapon_def)
		if kit.has("body"):
			armor = str((kit.body as Item).def().get("armor", armor))
		helmed = kit.has("head") and int((kit.head as Item).def().get("cls", 0)) >= 2
	stamina_regen_mult = Burden.recovery(load_kg)   # a heavy man gets his breath back slowly
	var outfit: String = T.outfit
	var weapon: String = str(weapon_def.get("model", Weapons.ALL.get(str(weapon_def.get("rig", "")), {}).get("model", T.weapon))) if kit.has("weapon") else str(T.weapon)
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
	if shirt.a > 0.0:
		look["shirt"] = shirt
		if kind != "thrall":
			look["sleeve"] = shirt.darkened(0.12)
	look["helmet"] = T.has("gear") or Armour.covers_head(kit)
	Blocky.body(skel, look)
	if T.has("gear"):
		Armour.dress(skel, T.gear)
	elif not kit.is_empty():
		Armour.from_kit(skel, kit)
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
	rig.off_hand_at = float(OFF_HAND.get(weapon, 0.0))
	skel.add_child(rig)
	_orient_weapon()
	sweep = BladeSweep.new(self, sword, 0.1)
	var sh := shield_item()
	if sh:
		shield_model = ShieldModel.for_item(sh, shield_paint, shield_mark)
		ShieldModel.strap(skel, shield_model)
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


## The weapon he really carries (his kit) against his kind's usual one: it lengthens or shortens his
## reach and makes his blows harder or lighter (UnitKits.fit).
func _take_up(w: Dictionary) -> void:
	var usual := UnitKits.main_weapon(kind)
	if usual == "" or w.is_empty():
		return
	var fit := UnitKits.fit(ItemDb.def(usual), w)
	T["reach"] = float(T.reach) * fit.reach
	dmg_light *= fit.harm
	dmg_heavy *= fit.harm

## A gang's boss or a lieutenant (WarbandBridge): harder to stop, to wear down and to get past.
## A boss shrugs off light blows, has twice the breath, guards and parries far better, swings
## more heavies and harder, and some of his heavies no guard can stop.
func harden(rank: String) -> void:
	match rank:
		"boss", "captain":
			poise = maxf(poise, 1.5)
			max_stamina *= 2.0
			skill = minf(0.95, skill + 0.25)
			parry_skill = maxf(parry_skill, 0.5)
			heavy_chance = maxf(heavy_chance, 0.45)
			dmg_light *= 1.2
			dmg_heavy *= 1.25
			unblockable_chance = 0.3
		"lieutenant":
			poise = maxf(poise, 1.0)
			max_stamina *= 1.4
			skill = minf(0.9, skill + 0.12)
			parry_skill = maxf(parry_skill, 0.35)
			heavy_chance = maxf(heavy_chance, 0.35)
	stamina = max_stamina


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
	if atk_unblockable:
		return true
	return power < 1.0


func on_hurt(heavy: bool, zone: String) -> void:
	if friendly and last_attacker is Player:
		friendly = false   # struck: whatever his side thinks of you, he does not let that be
	engage()
	if standoff > 0:
		provoked.emit(self)
	if state == "down":
		voice("pain" if heavy else "oof")   # struck where he lies: he stays down
		return
	if resists_stagger(last_hit_power):
		# he takes the wound but the blow keeps coming
		voice("oof")
		if zone == "leg":
			leg_hurt_t = 5.0
		elif zone == "arm":
			arm_hurt_t = 5.0
		say("Unflinching")
		return
	voice("pain" if heavy else "oof")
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
	if state == "down":
		return
	_abort_attack()
	_set_state("hurt")
	_play("mx/hit_gut", 0.08, 1.2)


func on_blocked(_heavy: bool) -> void:
	pass


func weapon_weight() -> float:
	return float(T.get("weight", 1.0))


func weapon_kg() -> float:
	return float(weapon_def.get("weight", super()))


func carried_kg() -> float:
	return load_kg


# ------------------------------------------------------------------ knocked down
# Shoved by a much heavier man he goes down (Hit_Knockback lays him on his back), lies a moment,
# then gets up (LayToIdle). Down, he can neither swing nor guard: it is your moment.
const FALL_TIME := 0.83
const LIE_TIME := 0.6
const RISE_PACE := 1.3
const RISE_TIME := 1.53 / RISE_PACE
var _rising := false


func shoved(result: String, dir: Vector3) -> void:
	if result == "down":
		_knock_down(dir)
		return
	super(result, dir)


func _knock_down(dir: Vector3) -> void:
	_abort_attack()
	raise_guard(false)
	block_at = -1.0
	say("Knocked down")
	voice("oof")
	_set_state("down")
	_rising = false
	stagger_t = FALL_TIME + LIE_TIME + RISE_TIME
	velocity += dir * float(GuardRules.SHOVE_SPEED.down)
	_play("Hit_Knockback", 0.06, 1.0)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(self) and not dead:
			Sounds.bodyfall(get_parent(), global_position, Sounds.kit_of(armor)))


## Down: falling, lying, then getting up; back on his feet he is himself again.
func _lie(dt: float) -> void:
	_idle_move(Vector3.ZERO, dt)
	if ap.current_animation == "Hit_Knockback" and state_t >= FALL_TIME - 0.05:
		ap.speed_scale = 0.0   # flat on his back
	if not _rising and state_t >= FALL_TIME + LIE_TIME:
		_rising = true
		_play("LayToIdle", 0.15, 1.0)
		ap.speed_scale = RISE_PACE
	if state_t >= FALL_TIME + LIE_TIME + RISE_TIME:
		ap.speed_scale = 1.0
		_set_state("idle")
		_play(idle_anim, 0.2)
		loco_anim = idle_anim
		next_attack = maxf(next_attack, now() + 0.4)


func guard_factor() -> float:
	return GuardRules.guard_of(float(weapon_def.get("guard", 1.0)), shield_def())


func shield_item() -> Item:
	if T.get("weapon", "") in TWO_HANDED:
		return null
	return Loadout.shield_with(kit.get("shield"), kit.get("weapon"))


## A man whose side lets you be: his blows pass through you, as yours through him.
func spares(other: Fighter) -> bool:
	return super(other) or (friendly and other is Player)


func on_shield_split() -> void:
	kit.erase("shield")
	if shield_model:
		shield_model.queue_free()
		shield_model = null
	say("Shield splits")


## The sword-and-shield guard with a shield on his arm, his own kind's without.
func _guard_anim() -> String:
	return SHIELD_GUARD if shield_model else str(T.guard)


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
	voice("death")
	# stagger a beat on the killing blow, then the body goes slack
	_play("mx/hit_gut", 0.06, 1.0)
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sounds.bodyfall(get_parent(), global_position, Sounds.kit_of(armor)))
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
	backoff_t = maxf(0.0, backoff_t - dt)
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
	if layout and state != "flee":
		_sense(dt)
		if not sees_target and state != "attack" and state != "hurt" and state != "down" and _hunt_lost(dt):
			_locomotion()
			return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var fwd := to.normalized()
	var right := Vector3.UP.cross(fwd)
	# face the target; slowly during a wind-up, not at all once the blow is falling, so a
	# sideways dodge takes you out of its arc (as in Vermintide)
	var turn := 9.0
	if state == "down":
		turn = 0.0   # lying where he fell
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
		"down":
			_lie(dt)
			return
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
				# then he looks for the next moment, the quicker the better he is; now and then he
				# gives ground first (the browser version's cadence)
				next_attack = now() + randf_range(0.5, 1.3) / (0.6 + skill) * GuardRules.patience(_hurt())
				if randf() < GuardRules.give_ground_chance(_hurt()):
					backoff_t = randf_range(0.4, 0.9)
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
			# another blow coming while his guard is up: he keeps it up if he can
			if target is Player:
				var q := target as Player
				if q.phase == Player.Phase.WINDUP and read_swing != q.swing.hash():
					read_swing = q.swing.hash()
					if randf() < GuardRules.block_chance(skill, _hurt(), shield_model != null):
						block_until = maxf(block_until, now() + float(q.swing.windup) + 0.35)
			if now() >= block_until:
				raise_guard(false)
				_set_state("idle")
				_play(idle_anim, 0.2)
			_idle_move(-fwd * 0.3, dt)
			return

	if standoff > 0 and target is Player:
		_stand_off(dist, fwd, right, dt)
		return

	# ---- reading the opponent
	if target is Player:
		var p := target as Player
		# he sees your blow coming: his guard comes up by his skill, harder the more he is hurt (he
		# is fighting for his life), or he steps back out of reach (GuardRules)
		# any wind-up he still has time to answer, from as far as your weapon reaches (a spear's thrust is
		# quick and comes in chains: it often starts while he is still busy with his own swing)
		var left: float = float(p.swing.get("windup", 0.0)) - p.phase_t
		if p.phase == Player.Phase.WINDUP and left > REACT and dist < float(p.wdef.get("view_reach", 2.2)) + 1.0 and read_swing != p.swing.hash():
			read_swing = p.swing.hash()
			if now() >= no_block_until and randf() < GuardRules.block_chance(skill, _hurt(), shield_model != null):
				var lead: float = p.swing.windup - p.phase_t
				block_at = now() + (max(0.0, lead - randf_range(0.03, 0.15)) if randf() < GuardRules.parry_odds(parry_skill, shield_def()) else 0.05)
			elif randf() < GuardRules.step_back_chance(skill, _hurt()):
				_step_back(fwd)
		if T.get("shoves", false) and p.guard_up and now() - p.guard_since > 0.9 and dist < 1.8 and not shoved_guard:
			shoved_guard = true
			if randf() < 0.6:
				say("Shove")
				velocity += fwd * 1.5
				Fx.sound(self, "thud", global_position + fwd + Vector3.UP, -2.0)
				p.take_shove(self, fwd)
				return
		if not p.guard_up:
			shoved_guard = false
	if block_at > 0.0 and now() >= block_at:
		block_at = -1.0
		raise_guard(true)
		block_until = now() + randf_range(0.6, 1.0)
		_set_state("guard")
		_play(_guard_anim(), 0.1, 1.0)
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
	var reach := float(T.reach)
	if role != _role_was:
		_role_was = role
		push = clampf(dist, reach + 0.3, HOLD_FROM)
	var flanked := _on_flank()
	if role == "flank" and not flanked and dist < FLANK_FROM:
		move = _round_the_flank()
	elif role == "hold" and dist > reach + 0.4:
		push = maxf(reach + 0.3, push - HOLD_CLOSE * dt)
		move = _keep_at(push, dist, fwd, right)
	elif role == "wait":
		move = _keep_at(WAIT_AT, dist, fwd, right)
	elif role == "line":
		move = _hold_line(fwd).limit_length(LINE_PACE)   # a steady walk in, never a run
		if shield_model and state == "idle":
			raise_guard(dist > reach + 0.5)   # behind the shield until he is in reach
	elif role == "harry":
		move = _harry(dist, fwd, right)
	elif role == "break":
		move = _press(dist, fwd, right) * BREAK_PACE
	elif role == "captain" and line_guards > 0 and dist > reach + 0.6:
		move = _behind_the_line(fwd)
	else:
		move = _press(dist, fwd, right)
		if role == "captain":
			move = move.limit_length(1.0)   # a captain comes on at a walk, never a run
	# a bandit will not trade blows with a man who is ready for him: faced by a raised guard he
	# gives ground and waits for a better moment; and anyone short of breath gives ground
	if team.begins_with("bandits") and not boss_voice and target.guard_up and dist < float(T.reach) + 1.9 and backoff_t <= 0.0 and randf() < dt * 1.4:
		backoff_t = randf_range(0.5, 1.1)
	var winded := stamina < max_stamina * 0.22
	if (backoff_t > 0.0 or winded) and dist < reach + 2.5:
		move = -fwd * 0.7
		if layout and not layout.walkable_at(Vector2(global_position.x - fwd.x * 1.2, global_position.z - fwd.z * 1.2)):
			move = right * circle_dir * 0.6   # a wall at his back: round the side instead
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
	# each part strikes when it is his to: the one in front whenever he can; a flanker from your side
	# or back; a holder once he has closed to reach; a waiting man not at all. Any of them when you
	# are busy with someone else, or he is the last of them.
	var busy := target is Player and (target as Player).phase != Player.Phase.READY
	var alone := get_tree().get_nodes_in_group("fighters").filter(func(f): return f != self and f.team == team and not f.dead).is_empty()
	var allowed := true
	match role:
		"wait":
			allowed = alone
		"hold", "line":
			allowed = dist <= reach + 0.5 or busy or alone
		"captain":
			allowed = dist <= reach + 0.5 or line_guards == 0 or alone
		"flank":
			allowed = flanked or busy or alone
		"harry":
			allowed = now() >= harry_until
	var giving_ground := (backoff_t > 0.0 or winded) and not opening
	if allowed and not giving_ground and dist < 2.3 and (now() >= next_attack or opening) and Raider.take_token(self):
		atk_heavy = randf() < heavy_chance + float(ROLE_HEAVY.get(role, 0.0)) and not (T.heavy as Array).is_empty()   # a levy has no heavy
		if role == "harry":
			harry_until = now() + randf_range(HARRY_OFF_FOR.x, HARRY_OFF_FOR.y)   # one blow, then out and round
			circle_dir = -circle_dir
		spend(GuardRules.swing_cost(float(weapon_def.get("stam", Player.UNARMED_STAM)), atk_heavy))   # his swing costs him breath too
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
		var no_block := UNBLOCKABLE.has(anim) or (atk_heavy and randf() < unblockable_chance)
		atk_unblockable = no_block
		voice("call" if no_block else ("taunt" if atk_heavy else "effort"), 4.0 if no_block else 0.0)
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


# ------------------------------------------------------------------ his part in the fight
# As the browser version's squads (raid-ai.js, squad): the parts are dealt out each second (the
# bridge), and each part is its own way of fighting, not only a way of waiting a turn.
#   press  comes at you face to face
#   flank  goes wide round to your side or back, and strikes only from there (or when you are busy
#          with another, or he is the last)
#   hold   stands off and closes a pace at a time, and strikes only once he is in reach
#   wait   hangs back out of it until a part falls to him
const FLANK_FROM := 16.0       # metres: further off than this he simply comes on
const FLANK_RING := 3.2        # how wide he goes round
const HOLD_FROM := 6.5         # where a holding man stands off
const HOLD_CLOSE := 0.45       # m/s he closes while holding
const WAIT_AT := 7.5
const REACT := 0.05            # seconds he needs to answer a blow he sees coming
const TWO_HANDED := ["halberd", "greatsword"]   # his kind's weapon takes both hands: no shield
const SHIELD_GUARD := "mx/block_idle"         # the sword-and-shield guard, shield up across the body
const OFF_HAND := {"halberd": 0.55, "bill": 0.55, "poleaxe": 0.55, "staff": 0.5, "fork": 0.5, "greatsword": -0.14, "longsword": -0.14, "estoc": -0.14}
const LINE_SPACING := 1.5     # metres between men in a line
const LINE_GAP := 0.3         # a line stands this far outside its reach of you
const CAPTAIN_BEHIND := 2.4   # a captain stands this far behind his line
var push := HOLD_FROM          # a holding man's distance, closing
var line_dir := Vector3.ZERO   # the way his line faces (Formation)
var line_slot := 0.0           # his place along it, in men from the middle
var line_spacing := LINE_SPACING   # metres between him and the next man (the Order stands closer)
var harry_until := 0.0          # a harrier falling back after his blow, until then
const LINE_PACE := 0.7          # a line walks in at this share of a run
const HARRY_OFF_FOR := Vector2(1.4, 2.6)   # seconds a harrier falls back and circles after a blow
const HARRY_OUT := 2.5          # metres beyond his reach he falls back to
const HARRY_PACE := 1.15        # and comes in this much quicker
const BREAK_PACE := 1.1         # a man breaking a line comes on hard
const ROLE_HEAVY := {"break": 0.25, "harry": 0.45}   # more heavies: a breaker's, and a harrier's one committed blow
var line_guards := 0           # a captain: how many still stand in his line
var _role_was := ""


## Whether he is at your side or back: behind the line of your shoulders.
func _on_flank() -> bool:
	if target == null:
		return false
	var to_me := global_position - target.global_position
	to_me.y = 0.0
	var face := target.facing()
	face.y = 0.0
	return to_me.length() > 0.01 and face.normalized().dot(to_me.normalized()) < -0.15


## Going wide round to your back (on his side of you), by the ways round walls.
func _round_the_flank() -> Vector3:
	var face := target.facing()
	face.y = 0.0
	var back := -face.normalized()
	var side := Vector3.UP.cross(back) * circle_dir
	var spot := target.global_position + (back * 0.8 + side * 0.6).normalized() * maxf(float(T.reach) + 1.2, FLANK_RING)
	var to := spot - global_position
	to.y = 0.0
	return _way_to(spot) * clampf(to.length() / 2.0, 0.4, 1.6)


## Standing off at a distance, drifting from side to side.
func _keep_at(range_m: float, dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	if now() > circle_flip:
		circle_flip = now() + randf_range(1.5, 3.5)
		circle_dir = -circle_dir
	if dist > range_m + 6.0:
		return _way_to(target.global_position) * 1.5
	var drift := right * circle_dir * 0.35
	if dist > range_m + 0.6:
		return _way_to(target.global_position) * 0.7 + drift
	if dist < range_m - 0.6:
		return -fwd * 0.6 + drift
	return drift


## In his place in the line (Formation): shoulder to shoulder with the others, walking in together
## to just outside his reach, then holding there. Never a run.
func _hold_line(fwd: Vector3) -> Vector3:
	var d := line_dir if line_dir != Vector3.ZERO else fwd
	var side := Vector3.UP.cross(d)
	var spot := target.global_position - d * (float(T.reach) + LINE_GAP) + side * line_slot * line_spacing
	return _walk_to(spot)


## A harrier: in quick for one blow, then out of reach and round to the other side, and in again.
func _harry(dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	if now() < harry_until:
		var out := -fwd if dist < float(T.reach) + HARRY_OUT else Vector3.ZERO
		return (out + right * circle_dir).limit_length(1.3)
	return _press(dist, fwd, right) * HARRY_PACE

## A captain: behind the middle of his line, until you come near him, or the line falls.
func _behind_the_line(fwd: Vector3) -> Vector3:
	var d := line_dir if line_dir != Vector3.ZERO else fwd
	return _walk_to(target.global_position - d * (float(T.reach) + LINE_GAP + CAPTAIN_BEHIND))


## Walking (never running) to a place, round walls; a place inside a wall becomes the nearest open
## ground.
func _walk_to(spot: Vector3) -> Vector3:
	if layout:
		var open := layout.nearest_walkable(Vector2(spot.x, spot.z))
		spot = Vector3(open.x, spot.y, open.y)
	var to := spot - global_position
	to.y = 0.0
	if to.length() < 0.25:
		return Vector3.ZERO
	return _way_to(spot) * clampf(to.length() * 0.8, 0.25, 1.0)


## Face to face: in from range round what is in the way, then the footwork at the edge of reach.
## Waiting a turn to swing, he hangs back a little.
func _press(dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	var waiting := is_waiting()
	var near := 3.0 if waiting else 1.9
	var far := 3.8 if waiting else 2.6
	if dist > far + 2.5:
		return _way_to(target.global_position) * 1.6
	if dist > far:
		return _way_to(target.global_position)
	if dist < near - 0.6:
		return -fwd * 0.8
	match step_intent:
		"drift":
			return (right * circle_dir + fwd * (0.25 if dist > near else 0.0)) * step_pace
		"in":
			return fwd * 0.8 * step_pace if dist > near - 0.2 else right * circle_dir * 0.4
		"out":
			return -fwd * 0.6 * step_pace
		"rush":
			return fwd * step_pace if dist > near - 0.3 else Vector3.ZERO
	return Vector3.ZERO


## How much of his life is gone, 0..1.
func _hurt() -> float:
	return clampf(1.0 - health / maxf(max_health, 1.0), 0.0, 1.0)


## Stepping back out of reach of a blow he sees coming: a quick hop back, then giving ground.
func _step_back(fwd: Vector3) -> void:
	velocity += -fwd * 4.0
	backoff_t = maxf(backoff_t, 0.5)


## Seen you, but not set on blood (standoff): he faces you, keeps his distance, drifts and warns
## you off. A wary man has had enough if you crowd him or will not go away; a timid one runs if
## you press him.
func _stand_off(dist: float, fwd: Vector3, right: Vector3, dt: float) -> void:
	warn_t += dt
	if standoff == 1 and (dist < crowd or (warn_t > OUTSTAYED and dist < WARN_NEAR)):
		provoked.emit(self)
		return
	if standoff == 2 and dist < TIMID_RUN and backoff_t <= 0.0:
		backoff_t = randf_range(5.0, 8.0)
		voice("fear")
	if randf() < dt * 0.3:
		voice("taunt", -3.0)
	if now() > circle_flip:
		circle_flip = now() + randf_range(1.5, 3.5)
		circle_dir = -circle_dir
	if backoff_t > 0.0:
		# running for it: face the way he runs
		var way := _way_to(global_position - fwd * 6.0)
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-8.0 * dt))
		_idle_move(way * SPEED * 1.4, dt)
		return
	var keep := WARY_KEEP if standoff == 1 else TIMID_KEEP
	var s := -0.75 if dist < keep - 1.0 else (0.5 if dist > keep + 2.5 else 0.0)
	_idle_move((right * circle_dir * 0.2 + fwd * s) * SPEED * pace, dt)


## His fastest, m/s: your run at his load, a touch under (Burden.top_speed), so a man who flees can
## be caught by one lighter than he is.
func top_speed() -> float:
	return Burden.top_speed(Player.RUN, pace, load_kg)


func _idle_move(v: Vector3, dt: float) -> void:
	var before := Vector3(velocity.x, 0, velocity.z)
	# weight has momentum, as yours does (Burden): a heavy man is slower to get going, to stop and
	# to turn, and cannot run as fast, so lighter men catch him up. A blow's step-through is quick
	# whatever he carries.
	var rate := Burden.accel(load_kg) if v.length() > before.length() else Burden.decel(load_kg)
	if state == "attack":
		rate = maxf(rate, 14.0)
	else:
		v = v.limit_length(top_speed())
	var flat := before.move_toward(v, rate * dt)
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
