class_name RaiderRoles
extends RefCounted
## A man's part in the fight, as the browser version's squads had it (raid-ai.js, squad): the
## parts are dealt out each second (the bridge), and each is its own way of fighting, not only a
## way of waiting a turn.
##   press    comes at you face to face
##   flank    goes wide round to your side or back, and strikes only from there (or when you are
##            busy with another, or he is the last)
##   hold     stands off and closes a pace at a time, and strikes only once he is in reach
##   wait     hangs back out of it until a part falls to him
##   line     walks in shoulder to shoulder with his line (Formation) and holds just outside reach
##   harry    in quick for one blow, then out and round, and in again
##   break    comes on hard at a line
##   captain  stands behind the middle of his line until you come near or it falls
## And a party not set on blood (standoff): it faces you, keeps its distance and warns you off.

const FLANK_FROM := 16.0       # metres: further off than this he simply comes on
const FLANK_RING := 3.2        # how wide he goes round
const FLANKED_COS := -0.15     # behind the line of your shoulders by this much, he is on your flank
const HOLD_FROM := 6.5         # where a holding man stands off
const HOLD_CLOSE := 0.45       # m/s he closes while holding
const WAIT_AT := 7.5
const LINE_GAP := 0.3          # a line stands this far outside its reach of you
const LINE_PACE := 0.7         # a line walks in at this share of a run
const CAPTAIN_BEHIND := 2.4    # a captain stands this far behind his line
const HARRY_OUT := 2.5         # metres beyond his reach a harrier falls back to
const HARRY_PACE := 1.15       # and comes in this much quicker
const BREAK_PACE := 1.1        # a man breaking a line comes on hard
const STALK_OUT := 1.8         # metres beyond his reach a stalker keeps while you face him
const TETHER := 4.5            # metres a man may stray from his knight before he comes back
const TETHER_FULL := 3.0       # metres past that, he only comes back
const SECOND_INSIDE := 0.25    # a man behind his line stands this far inside the reach of his polearm
const KEEP_FLIP := Vector2(1.5, 3.5)   # seconds a man keeping his distance drifts one way
const ELBOW_ROOM := 1.3        # metres he keeps from the men around him
const ELBOW_PUSH := 1.5        # how hard he steps away from a man inside it
const BANDIT_BACKS_OFF := 1.4  # a second, the chance a bandit faced by a raised guard gives ground
const BANDIT_WARY_WITHIN := 1.9    # metres beyond his reach a raised guard makes a bandit wary
const GIVE_GROUND_FOR := Vector2(0.5, 1.1)
const GIVES_GROUND_WITHIN := 2.5   # metres beyond his reach, a man giving ground backs away...
const GIVE_GROUND_PACE := 0.7      # ...at this share of a run
const ROUND_THE_SIDE := 0.6        # or, with a wall at his back, goes round the side at this

# pacing, as shares of a run
const RUN_IN := 1.6            # from out of reach, and after a man who backs away
const RUN_IN_BEYOND := 2.5     # metres past the far edge of his footwork he runs in
const FAR_OFF := 6.0           # metres past where he keeps, he comes on quickly...
const COME_ON := 1.5           # ...at this
const CLOSE_IN := 0.7          # nearer, he closes at this
const DRIFT := 0.35            # and drifts to the side at this
const BACK_OFF := 0.6          # too near, he backs off at this
const KEEP_SLACK := 0.6        # metres either side of his distance he is content
const TOO_NEAR_BACK := 0.8     # face to face and too near, he steps back at this
const STEP_IN := 0.8           # his footwork stepping in
const STEP_OUT := 0.6          # and out
const SIDESTEP := 0.4          # at the edge of his reach, a step to the side instead

const WINDED_BELOW := 0.22     # of his breath, he is winded
const KEEPS_OFF := 0.75        # a leader who keeps his reach (GangLeaders) gives ground inside this share of it
const TOO_CLOSE := 1.4         # and does not swing at a man nearer than this (metres)
const WARY_KEEP := 7.8         # where a wary man stands off you
const TIMID_KEEP := 11.5       # and a timid one
const TIMID_RUN := 4.7         # press a timid man this close and he runs for it
const TIMID_RUNS_FOR := Vector2(5.0, 8.0)
const OUTSTAYED := 9.0         # seconds a wary man stands you within WARN_NEAR before he has had enough
const WARN_NEAR := 14.0
const TAUNTS := 0.3            # a second, the chance he calls out a warning

var man: Raider
var step_intent := "drift"     # his next short intention between blows (Footwork)
var step_pace := 1.0
var circle_flip := 0.0         # when he picks again
var _role_was := ""


func _init(raider: Raider) -> void:
	man = raider


## Where his part in the fight takes him this frame (in Raider.SPEED): pressing, flanking, holding
## off, walking in with his line, harrying; a bandit faced by a raised guard, or anyone short of
## breath, gives ground; a cut leg makes him limp; he keeps clear of the men around him.
func move(dist: float, fwd: Vector3, right: Vector3, flanked: bool, winded: bool, dt: float) -> Vector3:
	var reach := man.blows.next_reach()
	if man.role != _role_was:
		_role_was = man.role
		man.push = clampf(dist, reach + 0.3, HOLD_FROM)
	var step := _part_step(dist, fwd, right, flanked, reach, dt)
	if _bandit_backs_off(dist, reach, dt):
		man.backoff_t = man.dice.range_f(GIVE_GROUND_FOR.x, GIVE_GROUND_FOR.y)
	if man.keeps_reach and dist < reach * KEEPS_OFF:
		step = -fwd   # the Fen Warden keeps you at the end of his weapon
	elif (man.backoff_t > 0.0 or winded) and dist < reach + GIVES_GROUND_WITHIN:
		step = _give_ground(fwd, right)
	step = _keep_near_anchor(step)
	step *= man.pace * (man.body.pace_mult() if man.body else 1.0)
	return step + _elbow_room()


## A man whose party keeps near its knight (Raider.anchor) does not stray from him: past TETHER he
## comes back toward him, more the further he has strayed.
func _keep_near_anchor(step: Vector3) -> Vector3:
	var a := man.anchor
	if a == null or not is_instance_valid(a) or a.dead or a == man:
		return step
	var off := man.global_position.distance_to(a.global_position)
	if off <= TETHER:
		return step
	var pull := clampf((off - TETHER) / TETHER_FULL, 0.0, 1.0)
	return step.lerp(man.ways.toward(a.global_position), pull)


func _part_step(dist: float, fwd: Vector3, right: Vector3, flanked: bool, reach: float, dt: float) -> Vector3:
	var role := man.role
	if _comes_round():
		return Vector3.ZERO if role == CombatRole.WAIT else man.ways.toward(man.target.global_position) * (0.7 if role == CombatRole.HOLD else 1.0)
	if role == CombatRole.FLANK and not flanked and dist < FLANK_FROM:
		return _round_the_flank()
	if role == CombatRole.HOLD and dist > reach + 0.4:
		man.push = maxf(reach + 0.3, man.push - HOLD_CLOSE * dt)
		return _keep_at(man.push, dist, fwd, right)
	if role == CombatRole.WAIT:
		return _keep_at(WAIT_AT, dist, fwd, right)
	if role == CombatRole.LINE:
		if man.shield_model and man.state == RaiderState.IDLE:
			man.raise_guard(dist > reach + 0.5)   # behind the shield until he is in reach
		return _hold_line(fwd).limit_length(LINE_PACE)   # a steady walk in, never a run
	if role == CombatRole.HARRY:
		return _harry(dist, fwd, right)
	if role == CombatRole.STALK:
		return _stalk(dist, fwd, right, flanked)
	if role == CombatRole.SECOND:
		return _keep_at(maxf(reach - SECOND_INSIDE, Spacing.near(reach, false)), dist, fwd, right)
	if role == CombatRole.BREAK:
		return press(dist, fwd, right) * BREAK_PACE
	if role == CombatRole.CAPTAIN and man.line_guards > 0 and dist > reach + 0.6:
		return _behind_the_line(fwd)
	var step := press(dist, fwd, right)
	return step.limit_length(1.0) if role == CombatRole.CAPTAIN else step   # a captain comes on at a walk


## A bandit faced by a raised guard, near enough, now and then gives ground.
func _bandit_backs_off(dist: float, reach: float, dt: float) -> bool:
	return man.team.begins_with("bandits") and not man.boss_voice and man.target.guard_up and dist < reach + BANDIT_WARY_WITHIN and man.backoff_t <= 0.0 and man.dice.chance(dt * BANDIT_BACKS_OFF)


## Backing away; with a wall at his back, round the side instead.
func _give_ground(fwd: Vector3, right: Vector3) -> Vector3:
	var behind := man.global_position - fwd * 1.2
	if not RaiderWays.open_at(Vector2(behind.x, behind.z)):
		return right * man.circle_dir * ROUND_THE_SIDE
	return -fwd * GIVE_GROUND_PACE


## He keeps clear of the men around him (but his man).
func _elbow_room() -> Vector3:
	var out := Vector3.ZERO
	for f in man.get_tree().get_nodes_in_group("fighters"):
		if f != man and f != man.target and not f.dead:
			var away: Vector3 = man.global_position - f.global_position
			away.y = 0.0
			if away.length() < ELBOW_ROOM:
				out += away.normalized() * (ELBOW_ROOM - away.length()) * ELBOW_PUSH
	return out


## Whether a wall or a table stands between him and his man, so that his part's own footwork (a
## distance kept, a step back, a drift to one side: all measured straight through whatever is
## there) would only walk him into it: he comes round by the way first (a waiting man stands). A
## flanker and a man of a line go to their own places, and find their own ways there.
func _comes_round() -> bool:
	if man.target_clear or man.role in [CombatRole.FLANK, CombatRole.STALK, CombatRole.LINE]:
		return false
	return not (man.role == CombatRole.CAPTAIN and man.line_guards > 0)


## Whether it is his part to strike now: the one in front whenever he can; a flanker from your side
## or back; a holder once he has closed to reach; a waiting man not at all; a harrier once he has
## come round again. Any of them when you are busy with someone else, or he is the last of them.
func may_strike(dist: float, flanked: bool) -> bool:
	var reach := man.blows.next_reach()
	var busy := man.target.in_a_swing()
	var alone := man.get_tree().get_nodes_in_group("fighters").filter(func(f): return f != man and f.team == man.team and not f.dead).is_empty()
	match man.role:
		CombatRole.WAIT:
			return alone
		CombatRole.HOLD, CombatRole.LINE:
			return dist <= Spacing.far(reach, false) or busy or alone   # at his post, near enough to step in
		CombatRole.CAPTAIN:
			return dist <= reach + 0.5 or man.line_guards == 0 or alone
		CombatRole.FLANK:
			return flanked or busy or alone
		CombatRole.HARRY:
			return Fighter.now() >= man.harry_until
		CombatRole.STALK:
			return Fighter.now() >= man.harry_until and (flanked or busy or alone)
		CombatRole.SECOND:
			return dist <= Spacing.far(reach, false) or alone   # a foe just out of his reach he steps in on
	return true


## Whether he is at his man's side or back: behind the line of his shoulders.
func on_flank() -> bool:
	if man.target == null:
		return false
	var to_me := man.global_position - man.target.global_position
	to_me.y = 0.0
	var face := man.target.facing()
	face.y = 0.0
	return to_me.length() > 0.01 and face.normalized().dot(to_me.normalized()) < FLANKED_COS


## Going wide round to your back (on his side of you), by the ways round walls.
func _round_the_flank() -> Vector3:
	var face := man.target.facing()
	face.y = 0.0
	var back := -face.normalized()
	var side := Vector3.UP.cross(back) * man.circle_dir
	var spot := man.target.global_position + (back * 0.8 + side * 0.6).normalized() * maxf(man.blows.next_reach() + 1.2, FLANK_RING)
	var to := spot - man.global_position
	to.y = 0.0
	return man.ways.toward(spot) * clampf(to.length() / 2.0, 0.4, 1.6)


## Standing off at a distance, drifting from side to side.
func _keep_at(range_m: float, dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	_flip_now_and_then()
	if dist > range_m + FAR_OFF:
		return man.ways.toward(man.target.global_position) * COME_ON
	var drift := right * man.circle_dir * DRIFT
	if dist > range_m + KEEP_SLACK:
		return man.ways.toward(man.target.global_position) * CLOSE_IN + drift
	if dist < range_m - KEEP_SLACK:
		return -fwd * BACK_OFF + drift
	return drift


func _flip_now_and_then() -> void:
	if Fighter.now() > circle_flip:
		circle_flip = Fighter.now() + man.dice.range_f(KEEP_FLIP.x, KEEP_FLIP.y)
		man.circle_dir = -man.circle_dir


## In his place in the line (Formation): shoulder to shoulder with the others, walking in together
## to just outside his reach, then holding there. Never a run.
func _hold_line(fwd: Vector3) -> Vector3:
	var d := man.line_dir if man.line_dir != Vector3.ZERO else fwd
	var side := Vector3.UP.cross(d)
	var spot := man.target.global_position - d * (man.blows.next_reach() + LINE_GAP) + side * man.line_slot * man.line_spacing
	return man.ways.walk_to(spot)


## A harrier: in quick for one blow, then out of reach and round to the other side, and in again.
func _harry(dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	if Fighter.now() < man.harry_until:
		var out := -fwd if dist < man.blows.next_reach() + HARRY_OUT else Vector3.ZERO
		return (out + right * man.circle_dir).limit_length(1.3)
	return press(dist, fwd, right) * HARRY_PACE


## A stalker: out of reach and round to your back while you face him; in for your arms and legs once
## you have turned away or are busy with a blow at someone else; then out and round again.
func _stalk(dist: float, fwd: Vector3, right: Vector3, flanked: bool) -> Vector3:
	if Fighter.now() < man.harry_until:
		var out := -fwd if dist < man.blows.next_reach() + HARRY_OUT else Vector3.ZERO
		return (out + right * man.circle_dir).limit_length(1.3)
	if flanked or man.target.in_a_swing():
		return press(dist, fwd, right) * HARRY_PACE
	if dist < man.blows.next_reach() + STALK_OUT:
		return (-fwd * BACK_OFF + right * man.circle_dir).limit_length(1.2)
	return _round_the_flank()


## A captain: behind the middle of his line, until you come near him, or the line falls.
func _behind_the_line(fwd: Vector3) -> Vector3:
	var d := man.line_dir if man.line_dir != Vector3.ZERO else fwd
	return man.ways.walk_to(man.target.global_position - d * (man.blows.next_reach() + LINE_GAP + CAPTAIN_BEHIND))


## Face to face: in from range round what is in the way, then the footwork at the edge of the
## reach of the blow he means to strike (Spacing). Waiting a turn to swing, he hangs back a little.
## A man who backs away from him he follows straight, with no footwork, until he has him.
func press(dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	var waiting := man.is_waiting()
	var reach := man.blows.next_reach()
	var near := Spacing.near(reach, waiting)
	var far := Spacing.far(reach, waiting)
	if dist > far + RUN_IN_BEYOND:
		return man.ways.toward(man.target.global_position) * RUN_IN
	if dist > far or not man.target_clear:
		return man.ways.toward(man.target.global_position)
	if dist < near - Spacing.TOO_NEAR:
		return -fwd * TOO_NEAR_BACK
	if not waiting and man.away_speed(fwd) > Spacing.BACKING and dist > reach - Spacing.SPARE:
		return fwd * RUN_IN
	var pace := step_pace
	match step_intent:
		"drift":
			return (right * man.circle_dir + fwd * (0.25 if dist > near else 0.0)) * pace
		"in":
			return fwd * STEP_IN * pace if dist > near - 0.2 else right * man.circle_dir * SIDESTEP
		"out":
			return -fwd * STEP_OUT * pace
		"rush":
			return fwd * pace if dist > near - 0.3 else Vector3.ZERO
	return Vector3.ZERO


## Seen you, but not set on blood (standoff): he faces you, keeps his distance, drifts and warns
## you off. A wary man has had enough if you crowd him or will not go away; a timid one runs if
## you press him.
func stand_off(dist: float, fwd: Vector3, right: Vector3, dt: float) -> void:
	man.warn_t += dt
	if man.standoff == 1 and (dist < man.crowd or (man.warn_t > OUTSTAYED and dist < WARN_NEAR)):
		man.provoked.emit(man)
		return
	if man.standoff == 2 and dist < TIMID_RUN and man.backoff_t <= 0.0:
		man.backoff_t = man.dice.range_f(TIMID_RUNS_FOR.x, TIMID_RUNS_FOR.y)
		man.voice("fear")
	if man.dice.chance(dt * TAUNTS):
		man.voice("taunt", -3.0)
	_flip_now_and_then()
	if man.backoff_t > 0.0:
		var way := man.ways.toward(man.global_position - fwd * 6.0)   # running for it: he faces the way he runs
		man.turn_to(way, dt, 8.0)
		man.walk(way * Raider.SPEED * 1.4, dt)
		return
	var keep := WARY_KEEP if man.standoff == 1 else TIMID_KEEP
	var s := -0.75 if dist < keep - 1.0 else (0.5 if dist > keep + 2.5 else 0.0)
	man.walk((right * man.circle_dir * 0.2 + fwd * s) * Raider.SPEED * man.pace, dt)


## Face to face with his man: warning him off, answering his swing, dodging or raising a guard as he meant to (or,
## winded, giving ground with his guard down, the sooner to get his breath back: the user, 2026-12-03), or
## moving by his part in the fight and, when it is his turn and the blow will land, striking.
func fight(dist: float, fwd: Vector3, dt: float) -> void:
	var target := man.target
	var right := Vector3.UP.cross(fwd)
	if man.standoff > 0 and target.is_player_side():
		stand_off(dist, fwd, right, dt)
		return
	if man.defence.read_blows_coming(target, dist, fwd):   # every wind-up at him: his foe's and any other man's beside him
		return
	if man.dodge_at > 0.0 and Fighter.now() >= man.dodge_at:
		if Fighter.now() - man.dodge_at < RaiderDefence.DODGE_LATE:
			man.defence.dodge()
			return
		man.dodge_at = -1.0   # he was busy when it was due: the blow has come and gone
	if man.block_at > 0.0 and Fighter.now() >= man.block_at:
		man.defence.raise_his_guard()
		return
	if Fighter.now() > circle_flip:
		_pick_footwork()
	var flanked := on_flank()
	var winded := man.winded()
	var away := man.away_speed(fwd)
	man.senses.look_at_his_man()
	var opening := target.stagger_t > 0.0 or (bool(man.rank_n.punish) and target.in_a_swing() and target.swing_seen().is_empty())
	var giving_ground := (man.backoff_t > 0.0 or winded) and not opening
	var will_land := man.target_clear and Spacing.commits(dist, man.blows.next_reach(), away, man.blows.next_tell_time(), man.top_speed())
	var my_turn := may_strike(dist, flanked) and not giving_ground and (Fighter.now() >= man.next_attack or opening) and not (man.keeps_reach and dist < TOO_CLOSE)
	var step := move(dist, fwd, right, flanked, winded, dt) * Raider.SPEED
	if my_turn and not will_land and man.target_clear and Raider._holders(target) < man.attacker_limit():
		step = _into_reach(fwd)   # his turn, and his weapon will not reach from where he stands
	if dist < Raider.FOOTWORK_WITHIN:
		step = step.limit_length(Spacing.chase_speed(away, Burden.fight_speed(Player.WALK, man.pace, man.load_kg), man.top_speed()))
	man.walk(step, dt)
	if my_turn and will_land and man.blows.affordable() and Raider.take_token(man):
		man.blows.start()


## His turn to strike and his man out of his own weapon's reach (a short axe in a line spaced for
## longer ones, a place in the fight kept just too far off): whatever his part, he steps in until
## the blow he means will land (Spacing.commits).
func _into_reach(fwd: Vector3) -> Vector3:
	return fwd * Raider.SPEED * man.pace * (man.body.pace_mult() if man.body else 1.0)


## His next short intention between blows (Footwork).
func _pick_footwork() -> void:
	var f := Footwork.pick(man.dice)
	step_intent = f.intent
	if f.turn:
		man.circle_dir = -man.circle_dir
	if float(f.pace) >= 0.0:
		step_pace = float(f.pace)
	circle_flip = Fighter.now() + float(f.beat)
