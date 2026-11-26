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
