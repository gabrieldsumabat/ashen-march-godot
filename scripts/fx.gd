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


static func sparks(parent: Node, at: Vector3, dir: Vector3, amount := 22) -> void:
	## steel on steel: a spray of hot sparks and a brief flash of light
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.35
	p.explosiveness = 1.0
	var m := BoxMesh.new()
	m.size = Vector3(0.006, 0.006, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.75, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.2)
	mat.emission_energy_multiplier = 6.0
	m.material = mat
	p.mesh = m
	p.particle_flag_align_y = true
	p.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.7, 0.35)
	flash.light_energy = 3.0
	flash.omni_range = 2.5
	parent.add_child(flash)
	flash.global_position = at
	var tw := flash.create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.12)
	tw.tween_callback(flash.queue_free)
	p.get_tree().create_timer(0.8).timeout.connect(p.queue_free)


## The browser version's sounds (Sounds, baked from SoundBook) where there is one for this kind;
## the old synthesised ones otherwise.
const BANK := {"swoosh": "swing", "flesh": "hit", "clang": "clang", "thud": "thud", "grunt": "man0_effort"}


static func sound(parent: Node3D, kind: String, at: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if BANK.has(kind):
		var name: String = BANK[kind]
		if kind == "swoosh":
			name = "swing_light" if pitch > 1.1 else ("swing_heavy" if pitch < 0.85 else "swing")
		if Sounds.stream(name) != null:
			Sounds.at(parent.get_parent() if parent.get_parent() else parent, name, at, volume_db, 40.0)
			return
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
