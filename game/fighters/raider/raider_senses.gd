class_name RaiderSenses
extends RaiderPart
## What a man notices in a raid, as the browser version had it: he sees you only where he is
## looking and no wall stands between, grows sure of you over a moment (Senses), comes to look at
## what he half saw or heard, and when he loses you in a fight he goes to where you were and
## searches the corners round about.

const SENSE_EVERY := 0.12      # seconds between looks
const LOOK_PACE := 0.55        # of his running pace, going to look
const LOOK_GIVE_UP := 12.0     # seconds walking to a place before he gives it up
const LOOK_TURN := 1.3         # rad/s he turns about once there
const LOOK_WAIT := Vector2(2.5, 4.0)      # seconds he looks about a place
const SEARCH_WAIT := Vector2(1.5, 3.0)    # and about each corner he searches
const SEARCH_ROUND := 12.0     # metres round where he lost you that he searches
const SEARCH_AWARE := 0.5      # how sure of you he stays while he searches
const LOSE_AFTER := 16.0       # seconds chasing where you were before he stops and searches
const HUNT_PACE := 1.2         # of his running pace, going to where he lost you
const NOISE_REACH := 30.0      # a fight is heard this far off
const SEARCH_CORNERS := 4      # corners he searches when he loses you (one more if he is skilled)
const GLANCE_BACK := 0.8       # seconds turning back after a glance
const GLANCE_TURN_RATE := 7.0
const CRIES := 0.7             # the chance he cries out on going to look
const GRUMBLES := 0.6          # and grumbles on giving up
const LOOK_AT_HIS_MAN := 0.25  # seconds between looks at whether anything stands between him and his man

var search_left := 0           # corners round where he lost you still to search
var _sense_t := 0.0
var _glance_t := -1.0          # seconds to his next glance; -1 until his first look
var _glance_left := 0.0
var _glance_from := 0.0
var _glance_to := 0.0
var _poi := Vector3.ZERO       # the place he is going to look at
var _look_t := 0.0
var _look_wait := 0.0
var _target_look := 0.0        # when he next looks at whether anything stands between him and his man


## A few times a second: whether he sees his man, and how sure of him that makes him.
func sense(dt: float) -> void:
	_sense_t -= dt
	if _sense_t > 0.0:
		return
	_sense_t = SENSE_EVERY
	var target := man.target
	var band := view_band(target)
	man.sees_target = band != "none"
	if man.sees_target:
		man.last_seen = target.global_position
		man.lost_t = 0.0
		if man.engaged:
			return
		var crouched := _crouched(target)
		var sight_m := Senses.sight(man.view, FightGround.dusk, crouched, false, FightGround.raid_time) * target.seen_mult()
		man.awareness += Senses.gain(man.global_position.distance_to(target.global_position), sight_m, crouched, band == "edge") * SENSE_EVERY
		var lets_you_be := (man.friendly or not man.on_his_ground(target)) and target.is_player_side()
		if man.awareness >= Senses.SURE and lets_you_be:
			man.awareness = Senses.SURE - 0.05
		elif man.awareness >= Senses.SURE:
			man.engage()
		elif Senses.goes_to_look(man.awareness, lets_you_be) and not man.looking:
			come_to_look(target.global_position, man.awareness)
	elif not man.engaged:
		man.awareness = maxf(0.0, man.awareness - Senses.FADE * SENSE_EVERY)


## Where he has someone in his sight (Senses.view_band): "full", "edge" or "none" (too far,
## behind him, still at the edge of his eye, or a wall between).
func view_band(t: Fighter) -> String:
	if t == null or not is_instance_valid(t) or t.dead:
		return "none"
	var to := t.global_position - man.global_position
	var flat := Vector2(to.x, to.z)
	var crouched := _crouched(t)
	if flat.length() > Senses.sight(man.view, FightGround.dusk, crouched, man.engaged, FightGround.raid_time) * t.seen_mult():
		return "none"
	var face := man.facing()
	var where := "fighting" if man.engaged else ("looking" if man.looking else "idle")
	var moving := Vector2(t.velocity.x, t.velocity.z).length() > Senses.MOVING
	var band := Senses.view_band(where, Vector2(face.x, face.z), flat, crouched, moving)
	if band == "none" or not sees_point(t.global_position):
		return "none"
	return band


## Whether no wall stands between him and a place.
func sees_point(p: Vector3) -> bool:
	return FightGround.layout == null or FightGround.layout.sees(man.map_pos(), Vector2(p.x, p.z))


static func _crouched(t: Fighter) -> bool:
	return t != null and t.is_crouched()


## Standing at his ease he looks about now and then (Senses.GLANCE_*): round over his shoulder for
## a moment, then back the way he was facing. Walking, he looks where he goes.
func glance(dt: float, standing: bool) -> void:
	if not standing:
		_glance_left = 0.0
		return
	if _glance_left > 0.0:
		_glance_left -= dt
		var aim := _glance_to if _glance_left > GLANCE_BACK else _glance_from
		man.rotation.y = lerp_angle(man.rotation.y, aim, 1.0 - exp(-GLANCE_TURN_RATE * dt))
		return
	if _glance_t < 0.0:
		_glance_t = man.dice.range_f(Senses.GLANCE_EVERY.x, Senses.GLANCE_EVERY.y)
	_glance_t -= dt
	if _glance_t <= 0.0:
		_glance_t = man.dice.range_f(Senses.GLANCE_EVERY.x, Senses.GLANCE_EVERY.y)
		turn_toward_angle(man.rotation.y + man.dice.range_f(-Senses.GLANCE_TURN, Senses.GLANCE_TURN))


## He turns his head that way at once (a sound, a glance), and back again after.
func turn_toward(at: Vector3) -> void:
	var to := at - man.global_position
	if man.engaged or man.looking or Vector2(to.x, to.z).length() < 0.3:
		return
	turn_toward_angle(atan2(-to.x, -to.z))


func turn_toward_angle(yaw: float) -> void:
	if _glance_left <= 0.0:
		_glance_from = man.rotation.y
	_glance_to = yaw
	_glance_left = Senses.GLANCE_FOR + GLANCE_BACK


## Something half seen or heard: he goes to look. search: how many corners round about he tries
## once there, if it was you he lost.
func come_to_look(at: Vector3, aware := 0.35, cry := "huh", search := 0) -> void:
	if man.engaged or man.dead or man.state == RaiderState.FLEE:
		return
	if not man.may_go_to(at):
		turn_toward(at)   # it is off the ground his party holds: he looks, and stays
		return
	man.awareness = maxf(man.awareness, aware)
	if not man.looking and cry != "" and man.dice.chance(CRIES):
		man.voice(cry, -4.0)
	man.looking = true
	_poi = at
	_look_t = 0.0
	_look_wait = man.dice.range_f(LOOK_WAIT.x, LOOK_WAIT.y)
	search_left = maxi(search_left, search)


## Going to look, then looking about, then searching the corners round where he lost you.
func look_about(dt: float) -> void:
	_look_t += dt
	var to := _poi - man.global_position
	to.y = 0.0
	if to.length() > 1.2 and _look_t < LOOK_GIVE_UP:
		var way := man.ways.toward(_poi)
		man.turn_to(way, dt, 6.0)
		man.walk(way * Raider.SPEED * LOOK_PACE, dt)
		return
	man.walk(Vector3.ZERO, dt)
	man.rotation.y += LOOK_TURN * dt
	_look_wait -= dt
	if _look_wait > 0.0:
		return
	if search_left > 0:
		search_left -= 1
		man.awareness = maxf(man.awareness, SEARCH_AWARE)
		_poi = man.ways.spot_near(man.last_seen, SEARCH_ROUND)
		_look_t = 0.0
		_look_wait = man.dice.range_f(SEARCH_WAIT.x, SEARCH_WAIT.y)
		return
	man.looking = false
	if man.dice.chance(GRUMBLES):
		man.voice("hmph", -4.0)


## Fighting, he has lost sight of you: to where he saw you last, at a run and looking where he
## goes (so he sees you again as he comes round), and if you are not there he gives up the fight
## and searches round about.
func hunt_lost(dt: float) -> void:
	man.lost_t += dt
	var to := man.last_seen - man.global_position
	to.y = 0.0
	if to.length() > 1.5 and man.lost_t < LOSE_AFTER:
		var way := man.ways.toward(man.last_seen)
		man.turn_to(way, dt, 8.0)
		man.walk(way * Raider.SPEED * HUNT_PACE, dt)
		return
	man.disengage()
	come_to_look(man.ways.spot_near(man.last_seen, 3.0), 0.6, "call", SEARCH_CORNERS + (1 if man.skill > 0.5 else 0))


## A footfall heard (Senses.step_heard: how far it carries): men in reach who are not fighting grow
## warier with each, half as far through a wall, and past Senses.SUSPECT turn and come to look.
## Hearing alone never makes a man sure of you.
static func hear_step(tree: SceneTree, at: Vector3, reach: float) -> void:
	if FightGround.layout == null or tree == null or reach <= 0.0:
		return
	var here := Vector2(at.x, at.z)
	for f in tree.get_nodes_in_group("fighters"):
		var r := f as Raider
		if r == null or r.engaged or r.dead or r.state == RaiderState.FLEE or r.friendly:
			continue   # a man whose side lets you be pays your steps no mind
		var d := r.global_position.distance_to(at)
		if d >= reach:
			continue
		var heard_reach := reach * (Senses.THROUGH_WALL if FightGround.layout.hushed(r.map_pos(), here) else 1.0)
		var gain := Senses.hearing_gain(d, heard_reach)
		if gain <= 0.0:
			continue
		r.awareness = minf(Senses.HEARING_TOPS, r.awareness + gain)
		if Senses.goes_to_look(r.awareness, false):
			r.senses.come_to_look(at, r.awareness)
		else:
			r.senses.turn_toward(at)   # his head comes round, and his eyes do the rest


## A fight is heard: men within reach of it who are not fighting come to look, unless it is between
## sides they would not fall out with (FactionDb.will_quarrel: the Order hearing bandits and the Duke's
## men at it): those only turn their heads. side: the side of the man whose blow it was ("": you).
static func hear(tree: SceneTree, at: Vector3, reach := NOISE_REACH, side := "") -> void:
	if FightGround.layout == null or tree == null:
		return
	for f in tree.get_nodes_in_group("fighters"):
		var r := f as Raider
		if r == null or r.engaged or r.dead or r.global_position.distance_to(at) >= reach:
			continue
		if side != "" and r.side != "" and not FactionDb.will_quarrel(r.side, side):
			r.senses.turn_toward(at)
			continue
		r.senses.come_to_look(at + Vector3(r.dice.range_f(-1, 1), 0, r.dice.range_f(-1, 1)), 0.35)


## Whether anything stands between him and his man (a table, a wall's end): looked at a few times
## a second. With something in the way he goes round it, and does not swing across it.
func look_at_his_man() -> void:
	if FightGround.nav == null or Fighter.now() < _target_look:
		return
	_target_look = Fighter.now() + LOOK_AT_HIS_MAN + man.ways.route.stagger * 0.2
	var his := man.target.map_pos()
	man.target_clear = FightGround.nav.clear(man.map_pos(), his) or not FightGround.nav.open_at(his)
