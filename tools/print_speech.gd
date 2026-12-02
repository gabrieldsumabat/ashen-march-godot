extends SceneTree
## Prints every line every voice speaks (SpeechBook), one to a line, for tools/bake_speech.sh:
## LINE <tab> model <tab> speaker <tab> file <tab> words.


func _initialize() -> void:
	for v: Dictionary in SpeechBook.VOICES:
		for kind: String in SpeechBook.LINES:
			for key: String in SpeechBook.keys(kind):
				print("LINE\t%s\t%d\t%s\t%s" % [v.model, int(v.speaker), ProjectSettings.globalize_path(SpeechBook.file(str(v.id), kind, key)), SpeechBook.words(kind, key)])
	quit()
