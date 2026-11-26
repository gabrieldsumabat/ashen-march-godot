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
	expect(_level("res://assets/sounds/man3_pain_0.wav").y > _level("res://assets/sounds/man3_sigh_0.wav").y)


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
