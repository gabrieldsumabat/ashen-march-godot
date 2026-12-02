class_name SpeechBook
extends RefCounted
## What the men of a party say aloud, and the voices they say it in. Each line is spoken, not shown:
## recorded once in each voice by Piper (tools/bake_speech.sh) into assets/voices/speech/, and played
## from the man who says it (WarbandBridge).

## What a party that means to fight shouts on seeing you; what a wary one says to warn you off; what
## a timid one says as it backs away. key -> words.
const LINES := {
	"sighted": {"there": "There! Take him!", "one_of_them": "One of them, by God. On him!",
		"stand": "You! Stand where you are!", "alone": "He is alone. Bring him down."},
	"warning": {"ours": "That is ours. Walk on.", "nearer": "Not one step nearer.", "own": "Find your own. Go on."},
	"plea": {"no_quarrel": "No quarrel. No quarrel.", "going": "We are going. Leave it.", "easy": "Easy. Easy now."},
}
## The voices (Piper models), each a man's: id, the model's file, and its speaker where a model has
## several (-1: it has one).
const VOICES := [
	{"id": "alan", "model": "en_GB-alan-medium", "speaker": -1},
	{"id": "northern", "model": "en_GB-northern_english_male-medium", "speaker": -1},
	{"id": "spike", "model": "en_GB-semaine-medium", "speaker": 1},
	{"id": "obadiah", "model": "en_GB-semaine-medium", "speaker": 2},
]
const DIR := "res://assets/voices/speech/%s/%s.wav"
const CRY := "say_"
const REACH := 55.0   # metres a shouted line carries


## The keys of a kind of line ("sighted", "warning", "plea").
static func keys(kind: String) -> Array:
	return (LINES[kind] as Dictionary).keys()


## The words of a line.
static func words(kind: String, key: String) -> String:
	return str(LINES[kind][key])


## The voice a man speaks in, by his own voice number (Fighter.speaker): the same man, the same voice.
static func voice_of(speaker: int) -> String:
	return str(VOICES[posmod(speaker, VOICES.size())].id)


## The sound a man of this voice saying this line is known by (Sounds, SoundBook.recorded).
static func sound(voice: String, kind: String, key: String) -> String:
	return "say_%s_%s_%s" % [voice, kind, key]


## A line as a cry (Fighter.voice): what a man is told to say, whoever he is. It goes over the wire
## to a guest's copy of him as any cry does.
static func cry(kind: String, key: String) -> String:
	return "%s%s_%s" % [CRY, kind, key]


## Whether a cry is a spoken line.
static func is_line(cry_name: String) -> bool:
	return cry_name.begins_with(CRY)


## The sound of a spoken line (a cry) in the voice of the man saying it (by Fighter.speaker).
static func sound_of(speaker: int, cry_name: String) -> String:
	return "say_%s_%s" % [voice_of(speaker), cry_name.substr(CRY.length())]


## Where that line in that voice is kept.
static func file(voice: String, kind: String, key: String) -> String:
	return DIR % [voice, kind + "_" + key]
