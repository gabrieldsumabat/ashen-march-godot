class_name RaiderWays
extends RefCounted
## How a man finds his way about a raid: straight where nothing is in the way, else corner to
## corner over the walk grid (Route, NavGrid), through doorways and round tables and fences. And
## whether he is getting anywhere (StuckWatch): held fast, he steps clear.

const WAYS_A_FRAME := 2        # ways found over the walk grid in one frame, by all the men together
const DODGE_PACE := 1.4        # m/s at least, stepping clear of what holds him fast
const SPOT_TRIES := 8          # places tried round a point for one a man could stand on
const RESEAT_LIFT := 0.1       # metres over the ground a man is put down when he is moved out of a wall

static var _ways_frame := -1
static var _ways_found := 0

var man: Raider
var route := Route.new()       # his way to where he is going, round what stands in it
var watch := StuckWatch.new()  # whether he is going nowhere
var _dodge := Vector3.ZERO     # stuck, the way he steps to get clear...
var _dodge_until := 0.0        # ...until then


func _init(raider: Raider) -> void:
	man = raider


## Which way to go to reach a place, as a flat unit direction (zero once there).
func toward(goal: Vector3) -> Vector3:
	var here := man.map_pos()
	var step := Vector2(goal.x, goal.z)
	if Raider.nav:
		var began := Time.get_ticks_usec()
		step = route.next(Raider.nav, here, step, Fighter.now(), RaiderWays._may_find_a_way)
		FightTrace.way_us += Time.get_ticks_usec() - began
	var d := Vector3(step.x - here.x, 0.0, step.y - here.y)
	return d.normalized() if d.length() > 0.12 else Vector3.ZERO


## Finding a way costs: only so many are found in a frame, and whoever asks after that keeps the
## way he has until the next.
static func _may_find_a_way() -> bool:
	var frame := Engine.get_physics_frames()
	if frame != _ways_frame:
		_ways_frame = frame
		_ways_found = 0
	_ways_found += 1
	return _ways_found <= WAYS_A_FRAME


## Whether a man could stand at a place.
static func open_at(p: Vector2) -> bool:
	if Raider.nav:
		return Raider.nav.open_at(p)
	return Raider.layout == null or Raider.layout.walkable_at(p)


## The open ground nearest a place.
static func open_near(p: Vector2) -> Vector2:
	if Raider.nav:
		return Raider.nav.nearest_open(p)
	return Raider.layout.nearest_walkable(p) if Raider.layout else p


## A place he could stand, somewhere round a point.
func spot_near(at: Vector3, radius: float) -> Vector3:
	for i in SPOT_TRIES:
		var p := Vector2(at.x, at.z) + Vector2(man.dice.range_f(-radius, radius), man.dice.range_f(-radius, radius))
		if open_at(p):
			return Vector3(p.x, at.y, p.y)
	return at


## Walking (never running) to a place, round walls; a place inside a wall becomes the nearest open
## ground.
func walk_to(spot: Vector3) -> Vector3:
	var open := open_near(Vector2(spot.x, spot.z))
	spot = Vector3(open.x, spot.y, open.y)
	var to := spot - man.global_position
	to.y = 0.0
	if to.length() < 0.25:
		return Vector3.ZERO
	return toward(spot) * clampf(to.length() * 0.8, 0.25, 1.0)


## What he means to step by this frame: his wish, or while he is stepping clear of what held him,
## that step at no less than DODGE_PACE.
func step_for(wish: Vector3) -> Vector3:
	if man.state != RaiderState.ATTACK and Fighter.now() < _dodge_until:
		return _dodge * maxf(wish.length(), DODGE_PACE)
	return wish


## Whether he is getting where he means to go (StuckWatch). Held fast, he finds his way afresh from
## where he really stands and steps to one side, then the other, then back and round
## (StuckWatch.way_out), until he is clear. Counted for the test runs.
func watch_step(dt: float, going: Vector3) -> void:
	var before := watch.stretches
	var held := watch.feed(dt, going.length(), man.map_pos())
	FightTrace.stretches += watch.stretches - before
	if not held:
		return
	var was := route.corners.slice(0, 2)
	var was_goal := route.goal
	var against := _pressed_against()
	route.forget()
	var step := StuckWatch.step(StuckWatch.way_out(watch.in_a_row), Vector2(going.x, going.z))
	_dodge = Vector3(step.x, 0.0, step.y)
	_dodge_until = Fighter.now() + StuckWatch.SIDESTEP_FOR
	if watch.in_a_row >= StuckWatch.GIVE_UP and reseat():
		watch.in_a_row = 0
	FightTrace.held(man.display_name, man.role, man.global_position, watch.in_a_row, against, was_goal, was)


## What he is pressed against, for the trace: "a man", or the piece of the world, or "nothing".
func _pressed_against() -> String:
	for i in man.get_slide_collision_count():
		var met := man.get_slide_collision(i)
		if absf(met.get_normal().y) > 0.7:
			continue
		var what := met.get_collider() as Node
		if what is Fighter:
			return "a man"
		return str(what.get_parent().name) if what else "something"
	return "nothing"


## A man who stands where no man can (in a wall he was set down in, or pushed into) is put on the
## open ground nearest him. True if he was moved.
func reseat() -> bool:
	var nav := Raider.nav
	if nav == null or nav.open_at(man.map_pos()):
		return false
	var open := nav.nearest_open(man.map_pos())
	if not nav.open_at(open):
		return false
	man.global_position = Raider.land.on_the_ground(open) + Vector3.UP * RESEAT_LIFT   # the open ground may lie higher or lower than where he was
	man.velocity = Vector3.ZERO
	route.forget()
	return true
