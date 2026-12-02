class_name MoveBook
extends RefCounted
## Reads the moves made from scratch (MoveKeys): their lengths and strikes, every control at any
## moment of them, and the gaits and the rise each set makes from its stance. Baked into
## res://assets/anims/forged_lib.res by tools/forge_moves.gd and played as "fm/<name>".

const FPS := 30.0
## Degrees a cut's true edge may be off the way its blade travels while it can land (edge_off).
const EDGE_OFF_MOST := 30.0
## Controls that travel on a curve through their keys (the rest go straight from key to key).
const CURVED := ["grip", "hand_l", "hips"]

static var _solver: PoseRig
static var _tracks := {}
static var _made := {}


static func names() -> Array:
	return MoveKeys.MOVES.keys() + _gaits().keys()


## A move by name: one keyed by hand (MOVES) or a gait made from its set's stance.
static func move_of(move: String) -> Dictionary:
	return MoveKeys.MOVES[move] if MoveKeys.MOVES.has(move) else _gaits().get(move, {})


static func _gaits() -> Dictionary:
	if _made.is_empty():
		for set_name: String in MoveKeys.GAIT_SETS:
			for gait: String in MoveKeys.GAITS:
				_made["%s_%s" % [set_name, gait]] = _gait(str(MoveKeys.GAIT_SETS[set_name].get(gait, set_name)), MoveKeys.GAITS[gait])
			for fall: String in MoveKeys.FALLS:
				_made["%s_%s" % [set_name, fall]] = (MoveKeys.FALLS[fall] as Dictionary).merged({"stance": set_name})
			if set_name != "ease":   # nobody at ease is knocked down; "ease_rise" is a captive getting off his knees
				_made["%s_rise" % set_name] = _rise(set_name)
		_made["spear_advance"] = (MoveKeys.MOVES.pole_advance as Dictionary).merged({"stance": "spear"}, true)
		_made["ease_stand"] = {"stance": "ease", "length": 3.0, "loop": true, "keys": [
			{"t": 0.0}, {"t": 1.5, "hips": Vector3(0.0, -0.026, 0.004), "chest_turn": Vector3(4, 0, 0)}, {"t": 3.0, "back": true}]}
	return _made


## Getting up after being knocked onto his back ("<set>_fall_back" laid him there, weapon still
## in his right hand): he sits up off his left hand, gets his feet under him, and comes up through
## a crouch into his stance, the left hand going back to the weapon last.
static func _rise(set_name: String) -> Dictionary:
	var up := stance(set_name)
	var held := float(up.off_hand) != 0.0
	return {"stance": "down_back", "length": MoveKeys.RISE, "ends": set_name, "keys": [
		{"t": 0.0},
		{"t": 0.42, "ease": "out",
			"hips": Vector3(0.0, -0.7, -0.42), "hips_turn": Vector3(-30, -6, 0), "chest_turn": Vector3(26, 0, 0), "head_turn": Vector3(10, 6, 0),
			"foot_l": Vector3(0.18, 0.0, 0.14), "heel_l": 0.0, "foot_r": Vector3(-0.2, 0.0, 0.02), "heel_r": 0.0,
			"grip": Vector3(-0.42, 0.34, -0.2), "point": Vector3(0.2, 0.25, 0.9), "elbow_r": Vector3(-0.8, 0.0, -0.5),
			"hand_l": Vector3(0.38, 0.1, -0.62), "roll_l": 0.0, "elbow_l": Vector3(0.6, 0.2, -0.7)},
		{"t": 0.86, "ease": "inout",
			"hips": Vector3(0.0, -0.42, -0.08), "hips_turn": Vector3(30, -12, 0), "chest_turn": Vector3(24, 4, 0), "head_turn": Vector3(-22, 10, 0),
			"foot_l": Vector3(0.16, 0.0, 0.2), "foot_r": Vector3(-0.19, 0.0, -0.14), "heel_r": 24.0,
			"grip": (up.grip as Vector3) + Vector3(0.0, -0.32, 0.08), "point": up.point, "elbow_r": up.elbow_r,
			"hand_l": Vector3(0.3, 0.5, 0.26), "roll_l": 60.0, "elbow_l": Vector3(0.7, -0.4, -0.5)},
		{"t": 1.25, "ease": "inout",
			"hips": (up.hips as Vector3) + Vector3(0.0, -0.07, 0.0), "hips_turn": up.hips_turn, "chest_turn": up.chest_turn, "head_turn": up.head_turn,
			"foot_l": up.foot_l, "foot_r": up.foot_r, "toe_l": up.toe_l, "toe_r": up.toe_r, "heel_r": 0.0,
			"grip": up.grip, "point": up.point,
			"hand_l": ((up.grip as Vector3) + Vector3(0.14, 0.0, 0.12)) if held else (up.hand_l as Vector3), "roll_l": up.roll_l, "elbow_l": up.elbow_l,
			"off_hand": 0.0},
		{"t": MoveKeys.RISE, "to": set_name},
	]}


## A gait as a looping move in a stance: each foot is on the ground for half the cycle, carried
## back under him as he goes, then lifted and swung through; the hips ride over the planted foot
## and the chest turns a little against them. The arms keep the stance, weapon and all, unless the
## hands are free to swing.
static func _gait(stance_name: String, g: Dictionary) -> Dictionary:
	var start := stance(stance_name)
	var way := Vector3((g.way as Vector2).x, 0.0, (g.way as Vector2).y)
	var ahead := way.z > 0.0
	var sideways := absf(way.x) > 0.0
	var feet := {"l": Vector3(0.19 if sideways else 0.12, 0.0, 0.06 if sideways else 0.03), "r": Vector3(-0.19 if sideways else -0.13, 0.0, -0.06 if sideways else 0.0)}
	var hips_turn := (start.hips_turn as Vector3) * Vector3(1.0, 1.0 - float(g.square), 1.0)
	var free := float(start.off_hand) == 0.0 and float(g.swing) > 0.0 and stance_name.begins_with("ease")
	var keys: Array = []
	for i in 9:
		var p := (i % 8) / 8.0
		var key := {"t": float(g.time) * i / 8.0, "ease": "linear"}
		for side: String in ["l", "r"]:
			var q := fposmod(p + (0.0 if side == "l" else 0.5), 1.0)
			var along := 0.0
			var up := 0.0
			var heel := 0.0
			if q < 0.5:   # planted, and carried back under him
				var u := q / 0.5
				along = float(g.step) * (0.5 - u)
				heel = 20.0 * maxf(0.0, (u - 0.7) / 0.3) if ahead else 0.0
			else:   # lifted and swung through
				var u := (q - 0.5) / 0.5
				along = float(g.step) * (u * u * (3.0 - 2.0 * u) - 0.5)
				up = float(g.lift) * sin(PI * u)
				heel = (20.0 * (1.0 - u) - 12.0 * u * u) if ahead else 6.0 * sin(PI * u)
			key["foot_" + side] = (feet[side] as Vector3) + way * along + Vector3(0.0, up, 0.0)
			key["heel_" + side] = heel
			key["toe_" + side] = minf(float(start["toe_" + side]), 24.0 if sideways else 12.0)
		var swing := sin(TAU * p)
		key["hips"] = (start.hips as Vector3) + Vector3(0.012 * swing, float(g.sink) - 0.25 * float(g.lift) * (0.5 + 0.5 * cos(2.0 * TAU * p)), 0.0)
		key["hips_turn"] = hips_turn + Vector3(float(g.lean) * 0.4, 4.0 * swing * way.z, 0.0)
		key["chest_turn"] = (start.chest_turn as Vector3) + Vector3(float(g.lean) * 0.6, -5.0 * swing * way.z, 0.0)
		if free:   # the right hand goes forward with the left foot
			key["grip"] = (start.grip as Vector3) + Vector3(0.0, 0.03 * absf(swing), float(g.swing) * swing)
			key["hand_l"] = (start.hand_l as Vector3) + Vector3(0.0, 0.03 * absf(swing), -float(g.swing) * swing)
		keys.append(key)
	return {"stance": stance_name, "length": float(g.time), "loop": true, "stride": 2.0 * float(g.step), "pace": 2.0 * float(g.step) / float(g.time), "keys": keys}


## Metres a second a gait carries him when its clip plays at its own speed.
static func pace(move: String) -> float:
	return float(move_of(move).get("pace", 1.0))


static func length(move: String) -> float:
	return float(move_of(move).length)


## When a blow's wind-up tops out, in seconds into the move: its last key before the blow begins.
static func top_of(move: String) -> float:
	var m := move_of(move)
	var top := 0.0
	for key: Dictionary in m.keys:
		if float(key.t) <= float(m.strike[0]) - 0.05:
			top = maxf(top, float(key.t))
	return top


## When a blow lands, in seconds into the move: the middle of the time it can (Raider).
static func lands_at(move: String) -> float:
	var m := move_of(move)
	return (float(m.strike[0]) + float(m.strike[1])) * 0.5


## Degrees the weapon swings through from the top of a blow's wind-up to where it lands. A blow
## wound up through a wide arc is seen coming (SwingTell).
static func swung_through(move: String) -> float:
	var top := (controls_at(move, top_of(move)).point as Vector3).normalized()
	var landing := (controls_at(move, lands_at(move)).point as Vector3).normalized()
	return rad_to_deg(top.angle_to(landing))


## A stance's controls, every one filled in.
static func stance(stance_name: String) -> Dictionary:
	var s: Dictionary = MoveKeys.STANCES[stance_name]
	var base: Dictionary = stance(s.from) if s.has("from") else PoseRig.DEFAULTS
	var out := base.merged(s, true)
	out.erase("from")
	return out


## The times of the move's keys.
static func key_times(move: String) -> Array[float]:
	var out: Array[float] = []
	for key: Dictionary in move_of(move)["keys"]:
		out.append(float(key.t))
	return out


## The pose at each of the move's keys: PoseRig controls, and "t".
static func full_keys(move: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in key_times(move):
		var pose := controls_at(move, t)
		pose["t"] = t
		out.append(pose)
	return out


## PoseRig controls at a time in the move.
static func controls_at(move: String, t: float) -> Dictionary:
	var out := {"edge_free": 0.0}
	var tracks := _tracks_of(move)
	for control: String in tracks:
		out[control] = _along(tracks[control], t, control in CURVED)
	return out


## The worst angle, in degrees, between the way the true edge faces and the way the blade is
## travelling while the move's blow can land: 0 is a clean cut, 90 strikes with the flat. A thrust
## travels along its blade and has no edge to lead, so it reports 0.
static func edge_off(move: String) -> float:
	var m: Dictionary = move_of(move)
	if not m.has("strike") or m.get("thrust", false):
		return 0.0
	var rig := _rig()
	var hand := rig.bone("hand_r")
	var worst := 0.0
	var t := float(m.strike[0])
	while t < float(m.strike[1]):
		var now := rig.solve(controls_at(move, t))[hand]
		var soon := rig.solve(controls_at(move, t + 1.0 / FPS))[hand]
		var blade := now.basis * PoseRig.SEAT.y
		var reach := PoseRig.SEAT_AT + PoseRig.SEAT.y * 0.5   # half a metre up the blade, in the hand
		var travel := soon * reach - now * reach
		travel -= blade * travel.dot(blade)
		if travel.length() > 0.005:
			worst = maxf(worst, rad_to_deg(travel.angle_to(now.basis * PoseRig.SEAT.x)))
		t += 1.0 / FPS
	return worst

static func eased(u: float, how: String) -> float:
	match how:
		"linear":
			return u
		"in":
			return u * u
		"out":
			return 1.0 - (1.0 - u) * (1.0 - u)
	return u * u * (3.0 - 2.0 * u)


## Each control's own keys through the move, as [t, value, ease], the edge settled at every key
## where the wrist is easiest (PoseRig.eased_edge).
static func _tracks_of(move: String) -> Dictionary:
	if _tracks.has(move):
		return _tracks[move]
	var m: Dictionary = move_of(move)
	var start := stance(m.stance)
	var tracks := {}
	for control: String in PoseRig.DEFAULTS:
		tracks[control] = [[0.0, start[control], "inout"]]
	for key: Dictionary in m["keys"]:
		var named: Dictionary = key
		if key.get("back", false):
			named = start
		elif key.has("to"):
			named = stance(key.to)
		for control: String in PoseRig.DEFAULTS:
			if not named.has(control):
				continue
			if float(key.t) > 0.0:
				(tracks[control] as Array).append([float(key.t), named[control], str(key.get("ease", "inout"))])
			else:
				tracks[control][0][1] = named[control]
	var settled := []
	var carried := Vector3.ZERO   # the edge a cut landed with, kept through its follow-through: the blade does not spin in the hand
	var keeps := bool(m.get("keep_edge", false))   # a thrust: the edge stays as the stance holds it, from first to last
	for t in key_times(move):
		var pose := {}
		for control: String in tracks:
			pose[control] = _along(tracks[control], t, control in CURVED)
		if _leads(m, t):
			var travel := _blade_at(tracks, t + 0.5 / FPS) - _blade_at(tracks, t - 0.5 / FPS)
			if travel.length() > 0.001:
				pose["edge"] = travel
				pose["edge_free"] = PoseRig.EDGE_GIVE
		elif carried != Vector3.ZERO and (keeps or not _returns(m, t)):
			pose["edge"] = carried
			pose["edge_free"] = PoseRig.EDGE_GIVE
		var edge := _rig().eased_edge(pose)
		carried = edge if (keeps or _leads(m, t) or (carried != Vector3.ZERO and not _returns(m, t))) else Vector3.ZERO
		settled.append([t, edge, "inout"])
	tracks["edge"] = settled
	tracks.erase("edge_free")
	_tracks[move] = tracks
	return tracks


## Whether the key at a time goes back to a stance.
static func _returns(m: Dictionary, t: float) -> bool:
	for key: Dictionary in m["keys"]:
		if is_equal_approx(float(key.t), t):
			return bool(key.get("back", false)) or key.has("to")
	return false


static func _leads(m: Dictionary, t: float) -> bool:
	for key: Dictionary in m["keys"]:
		if is_equal_approx(float(key.t), t):
			return bool(key.get("lead", false))
	return false


## A point half a metre up the blade at a time, from the grip and the point asked for.
static func _blade_at(tracks: Dictionary, t: float) -> Vector3:
	var grip: Vector3 = _along(tracks["grip"], t, true)
	var point: Vector3 = _along(tracks["point"], t, false)
	return grip + point.normalized() * 0.5


## A control's value at a time, between the two of its own keys the time falls between.
static func _along(track: Array, t: float, curved: bool) -> Variant:
	var i := 0
	while i < track.size() - 2 and t >= float(track[i + 1][0]):
		i += 1
	var a: Array = track[i]
	var b: Array = track[mini(i + 1, track.size() - 1)]
	var span := float(b[0]) - float(a[0])
	var u := eased(clampf((t - float(a[0])) / span, 0.0, 1.0) if span > 0.0 else 0.0, str(b[2]))
	if a[1] is float:
		return lerpf(a[1], b[1], u)
	if curved:
		var before: Array = track[maxi(i - 1, 0)]
		var after: Array = track[mini(i + 2, track.size() - 1)]
		return (a[1] as Vector3).cubic_interpolate(b[1], before[1], after[1], u)
	return (a[1] as Vector3).lerp(b[1], u)


static func _rig() -> PoseRig:
	if _solver == null:
		_solver = PoseRig.new()
	return _solver
