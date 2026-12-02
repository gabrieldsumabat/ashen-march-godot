extends SceneTree
## Every spoken line (SpeechBook) as Piper read it, shouted (Shout) and trimmed, written over itself.
## Run by tools/bake_speech.sh straight after Piper; run alone it would shout a shout again.

const Bake := preload("res://tools/bake_voices.gd")
const TRIES := 20   # Windows may hold a file Piper has just written for a moment (a scan): try again


func _initialize() -> void:
	var done := 0
	var failed: Array[String] = []
	for v: Dictionary in SpeechBook.VOICES:
		for kind: String in SpeechBook.LINES:
			for key: String in SpeechBook.keys(kind):
				var path := SpeechBook.file(str(v.id), kind, key)
				var w := WavFile.read(path)
				if w == null:
					failed.append(path)
					continue
				var shouted := Bake._trim(Shout.of(w.resampled(Bake.RATE)))
				var err := FAILED
				for i in TRIES:
					err = Bake._save(shouted, 1.0, path)
					if err == OK:
						break
					OS.delay_msec(250)
				if err == OK:
					done += 1
				else:
					failed.append(path)
	print("shouted %d lines" % done)
	for path in failed:
		print("NOT SHOUTED %s" % path)
	quit()
