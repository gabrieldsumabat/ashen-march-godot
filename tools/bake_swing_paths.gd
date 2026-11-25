extends SceneTree
## Bakes first-person swing paths from motion-captured clips (the hybrid: Mixamo's human timing
## and arcs, the player's own first-person hands).
##
## For each clip: sample it on the character skeleton at 60 Hz, take the fist (palm centre) and the
## blade direction relative to the eye (head position, the body's facing at the clip's start), find
## the strike from the blade's speed (from the top of the wind-up, through peak speed, to where it
## has slowed), then shift the strike so its moment of impact passes through the middle of the view
## at arm's length. Writes assets/anims/fp_swings.json:
##   { cut_name: {"dt": 1/60, "keys": [[x, y, z, dx, dy, dz], ...], "impact": i, "clip": "mx/..."} }
##
## Run: Godot_console --headless --path <proj> --script res://tools/bake_swing_paths.gd

const OUT := "res://assets/anims/fp_swings.json"
const HZ := 60.0
# cut name -> clip
const CLIPS := {
	"mx_slash": "mx/slash",
	"mx_slash2": "mx/slash_2",
	"mx_attack": "mx/attack",
	"mx_axe_down": "mx/axe_down",
	"mx_axe_horiz": "mx/axe_horiz",
	"mx_axe_backhand": "mx/axe_backhand",
}
const IMPACT_AT := Vector3(0.1, -0.08, -0.45)   # camera space: where every blow passes through the view (within reach)
const GRIP_TILT := 0.26   # radians, as in FPArms.grip_tilt (15 degrees)
const FIT_W := 0.9
const FIT_H := 0.55
const MIN_DEPTH := 0.3
const SCREEN_LOW := 0.8    # share of the frame the fist may drop below the centre
const SCREEN_HIGH := 1.1   # a wind-up may lift the fist just out of the top
const SCREEN_SIDE := 0.95
const BLADE_BACK := 0.15   # how far the blade may point back toward the eye
const SLOW := 0.22   # the strike runs while the blade moves faster than this share of its peak speed


var _built: Array = []
var _frames := 0


func _initialize() -> void:
	_built = CharacterModel.build("Male_Ranger")
	root.add_child(_built[0])


func _process(_delta: float) -> bool:
	# sample once the nodes are ready (the animation player caches its tracks on entering the tree)
	_frames += 1
	if _frames < 3:
		return false
	_bake()
	return true


func _bake() -> void:
	var skel: Skeleton3D = _built[1]
	var ap: AnimationPlayer = _built[2]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var b := {}
	for n in ["hand_r", "middle_01_r", "index_01_r", "pinky_01_r", "pelvis", "foot_r", "ball_r"]:
		b[n] = skel.find_bone(n)
	b["head"] = skel.find_bone("Head") if skel.find_bone("head") < 0 else skel.find_bone("head")
	var front_rest := skel.get_bone_global_rest(b.ball_r).origin - skel.get_bone_global_rest(b.foot_r).origin
	front_rest.y = 0.0
	front_rest = front_rest.normalized()
	var pelvis_rest := skel.get_bone_global_rest(b.pelvis).basis.orthonormalized()
	# the first-person shoulder, in camera space (player.gd: the arms model sits at (0, -1.85, 0.02)
	# under the camera, turned to face -Z, scaled 1.15), and the arm's reach from it
	var ua_rest := skel.get_bone_global_rest(skel.find_bone("upperarm_r")).origin
	var la_rest := skel.get_bone_global_rest(skel.find_bone("lowerarm_r")).origin
	var ha_rest := skel.get_bone_global_rest(b.hand_r).origin
	# the shoulder as the arms actually stand: in the sword idle the player's arms play
	ap.play("mx/idle")
	ap.seek(0.0, true)
	ap.advance(0.0)
	var ua_idle := skel.get_bone_global_pose(skel.find_bone("upperarm_r")).origin
	var shoulder := Vector3(-ua_idle.x, ua_idle.y, -ua_idle.z) * 1.15 + Player.ARMS_AT
	var reach := (ua_rest.distance_to(la_rest) + la_rest.distance_to(ha_rest)) * 1.15 + 0.06   # + wrist to fist
	print("SHOULDER ", shoulder, " REACH ", reach)
	var out := {}
	for cut in CLIPS:
		var clip: String = CLIPS[cut]
		if not ap.has_animation(clip):
			print("SKIP ", cut, ": no clip ", clip)
			continue
		var length := ap.get_animation(clip).length
		ap.play(clip)
		var raw: Array = []   # [pos, dir] in eye space
		var eye_basis := Basis()
		var n := int(length * HZ)
		for i in n + 1:
			ap.seek(minf(i / HZ, length), true)
			ap.advance(0.0)
			var head := skel.get_bone_global_pose(b.head).origin
			if i == 0:
				# the eye looks the way the hips face at the start (the torso's twist in the swing
				# then shows up as the hand's arc, as it does when you swing yourself)
				var pel := skel.get_bone_global_pose(b.pelvis).basis.orthonormalized()
				var fwd := pel * (pelvis_rest.inverse() * front_rest)
				fwd.y = 0.0
				fwd = fwd.normalized()
				eye_basis = Basis.looking_at(fwd, Vector3.UP)
			var eye := head + Vector3(0, 0.08, 0)
			var hand := skel.get_bone_global_pose(b.hand_r)
			var fist := hand.origin.lerp(skel.get_bone_global_pose(b.middle_01_r).origin, 0.6)
			# the grip runs across the palm, little finger to index finger, tipped a little toward the
			# fingers (the handle lies diagonally in a closed hand)
			var knuckles := skel.get_bone_global_pose(b.index_01_r).origin - skel.get_bone_global_pose(b.pinky_01_r).origin
			var along := skel.get_bone_global_pose(b.middle_01_r).origin - hand.origin
			var blade := (knuckles.normalized() * cos(GRIP_TILT) + along.normalized() * sin(GRIP_TILT)).normalized()
			var to_eye := eye_basis.inverse()
			raw.append([to_eye * (fist - eye), (to_eye * blade).normalized()])
		# blade tip speed, to find the strike
		var speed: Array = [0.0]
		for i in range(1, raw.size()):
			var tip0: Vector3 = raw[i - 1][0] + raw[i - 1][1] * 0.8
			var tip1: Vector3 = raw[i][0] + raw[i][1] * 0.8
			speed.append(tip0.distance_to(tip1) * HZ)
		var peak := 0
		for i in speed.size():
			if speed[i] > speed[peak]:
				peak = i
		var lim: float = speed[peak] * SLOW
		var s0 := peak
		while s0 > 1 and speed[s0 - 1] > lim:
			s0 -= 1
		var s1 := peak
		while s1 < speed.size() - 1 and speed[s1 + 1] > lim:
			s1 += 1
		# re-frame: the moment of impact (peak speed) passes through IMPACT_AT; then every pose is
		# kept within the first-person arm's reach of its shoulder, and in front of the eye
		# a full-body swing covers more height than a first-person view shows (strikes end down at
		# the hip), so the stroke is fitted into the view around its moment of impact: at most
		# FIT_W wide and FIT_H tall, shape and timing kept
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for i in range(s0, s1 + 1):
			lo = lo.min(raw[i][0])
			hi = hi.max(raw[i][0])
		var fit := Vector3(minf(1.0, FIT_W / maxf(hi.x - lo.x, 0.01)), minf(1.0, FIT_H / maxf(hi.y - lo.y, 0.01)), 1.0)
		var impact_raw: Vector3 = raw[peak][0]
		var keys: Array = []
		for i in range(s0, s1 + 1):
			var p: Vector3 = IMPACT_AT + ((raw[i][0] as Vector3) - impact_raw) * fit
			for _pass in 2:
				p = _on_screen(p)
				var from_sh := p - shoulder
				if from_sh.length() > reach * 0.92:
					p = shoulder + from_sh.normalized() * reach * 0.92
			var d: Vector3 = raw[i][1]
			keys.append([snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001),
				snappedf(d.x, 0.001), snappedf(d.y, 0.001), snappedf(d.z, 0.001)])
		# start the stroke where the fist starts to move: a still fist while the weapon cocks in
		# the hand is a dead pause once the blow is released (the wind-up already brings it there)
		var lead := 0
		while lead < peak - s0 - 4 and _fist(keys, lead + 1).distance_to(_fist(keys, lead)) < 0.006:
			lead += 1
		if lead > 0:
			keys = keys.slice(lead)
			peak -= lead
		# end the stroke where the fist turns back or stalls after the blow: a full-body swing wraps
		# round the body and returns, which from the eye swings back into you
		var imp := peak - s0
		var v_imp: Vector3 = _fist(keys, imp + 1) - _fist(keys, imp - 1)
		var end_i := keys.size() - 1
		var stalled := 0
		for i in range(imp + 1, keys.size()):
			var v: Vector3 = _fist(keys, i) - _fist(keys, i - 1)
			if v.dot(v_imp) < 0.0:
				end_i = i - 1
				break
			stalled = stalled + 1 if v.length() < 0.004 else 0
			if stalled >= 2:
				end_i = i - 2
				break
		keys = keys.slice(0, maxi(end_i, imp + 2) + 1)
		# and the blade never points back at you (an over-the-shoulder wind-up reads as the sword
		# coming at your face)
		for k in keys:
			var d := Vector3(k[3], k[4], k[5])
			if d.z > BLADE_BACK:
				# the part pointing back becomes pointing up: over the shoulder reads as raised
				d = Vector3(d.x, d.y + (d.z - BLADE_BACK), BLADE_BACK).normalized()
				k[3] = snappedf(d.x, 0.001)
				k[4] = snappedf(d.y, 0.001)
				k[5] = snappedf(d.z, 0.001)
		out[cut] = {"dt": 1.0 / HZ, "keys": keys, "impact": imp, "clip": clip}
		var first: Array = keys[0]
		var last: Array = keys[keys.size() - 1]
		print("CUT %s: %d samples (%.2fs), impact at %d, peak tip speed %.1f m/s, start (%.2f,%.2f,%.2f) end (%.2f,%.2f,%.2f), raw impact %s" % [
			cut, keys.size(), keys.size() / HZ, peak - s0, speed[peak], first[0], first[1], first[2], last[0], last[1], last[2], str(raw[peak][0])])
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	print("WROTE ", OUT)


static func _on_screen(p: Vector3) -> Vector3:
	## keep the fist in front of the eye and inside the frame (80 degree vertical view at 16:9:
	## the frame's half-height is 0.84 of the depth, its half-width 1.49)
	p.z = minf(p.z, -MIN_DEPTH)
	var depth := -p.z
	p.y = clampf(p.y, -0.84 * depth * SCREEN_LOW, 0.84 * depth * SCREEN_HIGH)
	p.x = clampf(p.x, -1.49 * depth * SCREEN_SIDE, 1.49 * depth * SCREEN_SIDE)
	return p

static func _fist(keys: Array, i: int) -> Vector3:
	var k: Array = keys[clampi(i, 0, keys.size() - 1)]
	return Vector3(k[0], k[1], k[2])