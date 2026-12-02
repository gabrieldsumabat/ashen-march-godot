extends SceneTree
## Bakes the recorded voice lines the game uses (SoundBook.ACTORS) from the packs as downloaded
## (assets/voices_src/, not in git) into small copies in assets/voices/: mono, 16-bit, 22 kHz,
## silence trimmed from both ends, each pack lifted so its loudest line peaks just under full.
##   godot --headless --path . -s res://tools/bake_voices.gd

const SRC := "res://assets/voices_src/%s/%s.wav"
const OUT := "res://assets/voices/%s/%s.wav"
const RATE := 22050
const PEAK := 0.89          # -1 dB
const QUIET := 0.012        # below this at either end is trimmed
const PAD := 0.03           # seconds of room kept either side


func _initialize() -> void:
	var started := Time.get_ticks_msec()
	var made := 0
	var jobs := SoundBook.voice_sources()
	for pack: String in jobs:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/voices/" + pack))
		var lines := {}
		var loudest := 0.0
		for file: String in jobs[pack]:
			var w := WavFile.read(SRC % [pack, file])
			if w == null:
				push_error("cannot read " + SRC % [pack, file])
				continue
			var s := _trim(w.resampled(RATE))
			lines[file] = s
			for v in s:
				loudest = maxf(loudest, absf(v))
		var gain := PEAK / maxf(loudest, 0.0001)
		for file: String in lines:
			_save(lines[file], gain, OUT % [pack, file])
			made += 1
		print("%s: %d lines, lifted %.1f dB" % [pack, lines.size(), linear_to_db(gain)])
	print("baked %d voice lines in %.1f s" % [made, (Time.get_ticks_msec() - started) / 1000.0])
	quit()


static func _trim(s: PackedFloat32Array) -> PackedFloat32Array:
	var first := 0
	var last := s.size() - 1
	while first < last and absf(s[first]) < QUIET:
		first += 1
	while last > first and absf(s[last]) < QUIET:
		last -= 1
	var pad := int(PAD * RATE)
	return s.slice(maxi(0, first - pad), mini(s.size(), last + pad))


static func _save(s: PackedFloat32Array, gain: float, path: String) -> Error:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	var fade := mini(int(0.01 * RATE), s.size() / 2)
	for i in s.size():
		var k := 1.0
		if i < fade:
			k = float(i) / fade
		elif i >= s.size() - fade:
			k = float(s.size() - 1 - i) / fade
		data.encode_s16(i * 2, int(clampf(s[i] * gain * k, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w.save_to_wav(ProjectSettings.globalize_path(path))
