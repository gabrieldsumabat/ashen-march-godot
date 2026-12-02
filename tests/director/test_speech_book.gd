extends TestCase


func when_a_line_is_said_then_every_voice_has_it_recorded() -> void:
	for v: Dictionary in SpeechBook.VOICES:
		for kind: String in SpeechBook.LINES:
			for key: String in SpeechBook.keys(kind):
				var path := SpeechBook.file(str(v.id), kind, key)
				expect(ResourceLoader.exists(path), path)


func when_a_man_says_a_line_then_it_is_in_his_own_voice_every_time() -> void:
	var cry := SpeechBook.cry("sighted", "there")
	expect(SpeechBook.is_line(cry))
	expect_eq(SpeechBook.sound_of(5, cry), SpeechBook.sound_of(5, cry))
	expect_eq(SpeechBook.sound_of(0, cry), SpeechBook.sound(SpeechBook.voice_of(0), "sighted", "there"))
	expect_false(SpeechBook.is_line("alert"), "a plain cry is not words")


func when_the_men_differ_then_their_voices_differ() -> void:
	var heard := {}
	for speaker in SpeechBook.VOICES.size():
		heard[SpeechBook.voice_of(speaker)] = true
	expect_eq(heard.size(), SpeechBook.VOICES.size())


func when_a_line_is_recorded_then_it_is_known_as_a_sound() -> void:
	var name := SpeechBook.sound("alan", "plea", "easy")
	expect(SoundBook.recorded().has(name))
