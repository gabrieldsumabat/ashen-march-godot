class_name Fx
extends RefCounted
## Impact effects: blood spurts and synthesised sounds (no recordings; everything generated here).

static var _sounds := {}
const RATE := 22050


static func blood(parent: Node, at: Vector3, dir: Vector3, amount := 18) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.7
	p.explosiveness = 0.95
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.012
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.02, 0.02)
	mat.roughness = 0.4
	m.material = mat
	p.mesh = m
	p.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.6
	p.lifetime = 0.5
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(1.2).timeout.connect(p.queue_free)


static func sound(parent: Node3D, kind: String, at: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = _synth(kind)
	s.volume_db = volume_db
	s.pitch_scale = pitch * randf_range(0.92, 1.08)
	s.unit_size = 6.0
	parent.add_child(s)
	s.global_position = at
	s.play()
	s.finished.connect(s.queue_free)


static func _synth(kind: String) -> AudioStreamWAV:
	if _sounds.has(kind):
		return _sounds[kind]
	var dur := {"swoosh": 0.28, "flesh": 0.22, "clang": 0.6, "thud": 0.18, "grunt": 0.3}.get(kind, 0.2) as float
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / dur
		var v := 0.0
		var white := randf() * 2.0 - 1.0
		match kind:
			"swoosh":  # filtered noise rising and falling
				var cut := 0.05 + 0.35 * sin(u * PI)
				lp += (white - lp) * cut
				v = lp * sin(u * PI) * 0.9
			"flesh":  # wet slap: low thump plus a short noise burst
				lp += (white - lp) * 0.25
				v = sin(TAU * 90.0 * t * (1.0 - u * 0.5)) * exp(-t * 28.0) * 0.9 + lp * exp(-t * 35.0) * 1.2
			"clang":  # steel: inharmonic partials ringing out
				v = (sin(TAU * 1240.0 * t) * 0.5 + sin(TAU * 2410.0 * t) * 0.3 + sin(TAU * 3590.0 * t) * 0.2) * exp(-t * 9.0)
				v += white * exp(-t * 60.0) * 0.5
			"thud":
				lp += (white - lp) * 0.08
				v = sin(TAU * 70.0 * t) * exp(-t * 30.0) + lp * exp(-t * 20.0) * 1.5
			"grunt":  # a wordless voiced grunt
				var f := 120.0 * (1.0 - u * 0.3)
				var saw := fmod(t * f, 1.0) * 2.0 - 1.0
				lp2 += (saw - lp2) * 0.15
				v = lp2 * sin(min(u * 6.0, 1.0) * PI * 0.5) * (1.0 - u) * 1.2
		var s := int(clampf(v, -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	_sounds[kind] = w
	return w
