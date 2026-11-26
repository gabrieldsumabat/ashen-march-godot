extends TestCase


func _level(path: String) -> Vector2:
	var f := FileAccess.open(path, FileAccess.READ)
	var bytes := f.get_buffer(f.get_length())
	var peak := 0.0
	var sum := 0.0
	var n := 0
	for i in range(44, bytes.size() - 1, 2):
		var v := absf(bytes.decode_s16(i) / 32768.0)
		peak = maxf(peak, v)
		sum += v * v
		n += 1
	return Vector2(peak, sqrt(sum / maxf(1.0, n)))


func when_the_bank_is_baked_then_every_sound_has_all_its_variants() -> void:
	var bank := SoundBook.all()
	for name: String in bank:
		for v in int(bank[name][1]):
			expect(FileAccess.file_exists("res://assets/sounds/%s_%d.wav" % [name, v]), "%s_%d.wav" % [name, v])


func when_any_sound_is_baked_then_it_is_heard_and_does_not_clip() -> void:
	var bank := SoundBook.all()
	for name: String in bank:
		var lv := _level("res://assets/sounds/%s_0.wav" % name)
		expect(lv.x > 0.02, "%s is too quiet (peak %.3f)" % [name, lv.x])
		expect(lv.x <= 0.98, "%s clips" % name)


func when_a_man_cries_out_in_pain_then_it_is_louder_than_his_sigh() -> void:
	var pain: String = SoundBook.recorded()["v_warrior_pain"].files[0]
	var sigh: String = SoundBook.recorded()["v_warrior_sigh"].files[0]
	expect(_level(pain).y > _level(sigh).y)


func when_a_sound_is_recorded_then_every_one_of_its_files_is_there() -> void:
	for name: String in SoundBook.recorded():
		for path: String in SoundBook.recorded()[name].files:
			expect(ResourceLoader.exists(path), path)


func when_a_sound_is_recorded_then_it_is_not_also_baked() -> void:
	var baked := SoundBook.all()
	for name: String in SoundBook.recorded():
		expect(not baked.has(name), name)


func when_a_man_in_mail_walks_on_grass_then_his_harness_is_heard_over_the_grass() -> void:
	var names := Sounds.step_layers("grass", "mail").map(func(l: Array) -> String: return l[0])
	expect_eq(names, ["foot_grass", "rattle_mail"])


func when_a_man_walks_in_mud_then_the_step_is_recorded_and_the_suck_is_made() -> void:
	var names := Sounds.step_layers("mud").map(func(l: Array) -> String: return l[0])
	expect_eq(names, ["foot_snow", "step_mud"])


func when_any_ground_is_walked_on_then_every_layer_of_the_step_can_be_played() -> void:
	for surface: String in SoundBook.SURFACES:
		for kit in ["", "mail", "plate"]:
			for layer: Array in Sounds.step_layers(surface, kit):
				expect(Sounds.stream(layer[0]) != null, "%s on %s (%s)" % [layer[0], surface, kit])


func when_a_blow_lands_on_a_man_then_it_sounds_of_what_he_wears() -> void:
	expect_eq(Fx.blow_on("none"), "flesh")
	expect_eq(Fx.blow_on("armored"), "on_mail")
	expect_eq(Fx.blow_on("super"), "on_plate")


func when_a_blow_sounds_then_every_layer_of_it_can_be_played() -> void:
	for kind: String in Fx.BANK:
		for layer: Array in Fx.BANK[kind]:
			var name: String = layer[0]
			if kind == "swoosh":
				name = "swing_heavy"
			expect(Sounds.stream(name) != null, "%s in %s" % [name, kind])


## Every kind of cry the game asks for, for every man and both captains.
const ASKED := ["effort", "oof", "pain", "death", "alert", "taunt", "call", "roar", "fear", "huh", "hmph", "sigh", "mutter", "laugh", "yawn", "cough", "sniff", "whistle"]


func when_any_man_makes_any_cry_then_there_is_a_sound_for_it() -> void:
	for man in SoundBook.MEN:
		for kind: String in ASKED:
			var line := SoundBook.voice_line(man, kind)
			expect(Sounds.stream(line.name) != null, "man %d %s (%s)" % [man, kind, line.name])
	for boss in SoundBook.BOSS_VOICES.size():
		for kind: String in ASKED:
			expect(Sounds.stream(SoundBook.voice_line(boss, kind, true).name) != null, "captain %d %s" % [boss, kind])


func when_a_man_of_the_yelling_pack_is_hurt_then_he_cries_out_in_his_own_voice() -> void:
	expect_eq(SoundBook.voice_line(5, "pain").name, "v_yell2_pain")


func when_a_man_speaks_then_it_is_in_the_words_of_the_actor_who_speaks_at_his_own_pitch() -> void:
	var line := SoundBook.voice_line(5, "alert")
	expect_eq(line.name, "v_warrior_alert")
	expect_ne(float(line.pitch), float(SoundBook.voice_line(0, "alert").pitch))


func when_a_captain_roars_then_it_is_his_heaviest_taunt_and_deeper_than_his_men() -> void:
	var roar := SoundBook.voice_line(0, "roar", true)
	expect_eq(roar.name, "v_warrior_taunt")
	expect(float(roar.pitch) < 0.85)


func when_a_voice_line_is_baked_then_it_is_small_and_mono() -> void:
	for pack: String in SoundBook.voice_sources():
		for line: String in SoundBook.voice_sources()[pack]:
			var path := SoundBook.VOICES + "%s/%s.wav" % [pack, line]
			expect(FileAccess.file_exists(path), path)
			var f := FileAccess.open(path, FileAccess.READ)
			if f:
				var head := f.get_buffer(44)
				expect_eq(head.decode_u16(22), 1, "%s mono" % line)
				expect_eq(head.decode_u32(24), 22050, "%s 22 kHz" % line)


func when_you_walk_then_your_own_footfalls_are_well_under_a_man_walking_near_you() -> void:
	expect(Sounds.step_db(3.5, true) < Sounds.step_db(1.8, false) - 8.0)


func when_you_crouch_then_your_footfalls_are_quieter() -> void:
	expect(Sounds.step_db(2.0, true, true) < Sounds.step_db(2.0, true) - 4.0)


func when_a_man_runs_then_his_footfalls_are_louder_than_when_he_walks() -> void:
	expect(Sounds.step_db(4.5, false) > Sounds.step_db(1.5, false))


func when_footfalls_play_then_they_are_softened_and_have_no_echo() -> void:
	Sounds.setup()
	var steps := AudioServer.get_bus_index(Sounds.STEPS)
	expect(steps >= 0, "a Steps bus")
	expect_eq(String(AudioServer.get_bus_send(steps)), "Master", "not through the world's reverb")
	expect(AudioServer.get_bus_effect(steps, 0) is AudioEffectLowPassFilter, "softened")
