class_name Drill
extends RefCounted
## The training ring of the tutorial: the Grey Company's captain takes you through every move you
## have, one lesson at a time. A lesson is what he says, what you are asked to do (with the keys
## for it, as the player has bound them: worded), the deed that passes it and how many times, and
## what the man you spar with does meanwhile. The scene tells the drill each deed it sees you do
## (did); a lesson you cannot get past he waves on after a while (wait), so nobody is stuck in it.

# deeds the scene reports
const LOOKED := "looked"
const WALKED := "walked"
const RAN := "ran"
const CROUCHED := "crouched"
const JUMPED := "jumped"
const DODGED := "dodged"
const STRUCK := "struck"       # a light blow landed on the sparring man
const HEAVY := "heavy"         # a heavy landed on him
const THRUST := "thrust"       # the point landed on him
const BLOCKED := "blocked"     # your guard stopped a blow of his
const PARRIED := "parried"
const PUSHED := "pushed"
const FEINTED := "feinted"     # a blow begun and taken back into the guard
const EVADED := "evaded"       # a blow of his dodged
const TORCH := "torch"

# what the sparring man does
const REST := "rest"           # stands at his mark
const TARGET := "target"       # comes to you and takes your blows: no guard, no blows of his own
const GUARDS := "guards"       # holds his guard up and does not strike
const LIGHT := "light"         # strikes light blows only
const RED := "red"             # strikes heavies no guard stops

const PATIENCE := 75.0         # seconds the captain gives a lesson before he waves it on
## A parry stops the blow too: it counts where a blocked blow is asked for.
const COUNTS_AS := {PARRIED: [BLOCKED], HEAVY: [], THRUST: [STRUCK]}

const LESSONS := [
	{"id": "look", "deed": LOOKED, "times": 1, "spar": REST,
		"says": "So you are the new blade the town's silver bought. Let me see what we paid for. Eyes up: look about you.",
		"task": "Move the mouse to look round."},
	{"id": "walk", "deed": WALKED, "times": 1, "spar": REST,
		"says": "Walk the ring. I want to see how you carry yourself.",
		"task": "{move_forward} {move_left} {move_back} {move_right}: walk."},
	{"id": "run", "deed": RAN, "times": 1, "spar": REST,
		"says": "Now run. There is a deal of running in this trade.",
		"task": "Hold {sprint} as you move: run. It spends your breath."},
	{"id": "crouch", "deed": CROUCHED, "times": 1, "spar": REST,
		"says": "Get low. A man crouched is seen later and heard less.",
		"task": "Hold {crouch}: crouch."},
	{"id": "jump", "deed": JUMPED, "times": 1, "spar": REST,
		"says": "And up. Ditches do not fill themselves in for you.",
		"task": "{dodge} with no direction held: jump."},
	{"id": "dodge", "deed": DODGED, "times": 2, "spar": REST,
		"says": "Now the step that keeps you alive. Sideways or back, and quick.",
		"task": "Hold a direction and press {dodge}: dodge. Each dodge in a row carries you less far."},
	{"id": "strike", "deed": STRUCK, "times": 3, "spar": TARGET,
		"says": "Wat, stand for it. You: cut at him. Light blows, one into the next.",
		"task": "{attack}: a light blow. Keep pressing for a chain of them."},
	{"id": "heavy", "deed": HEAVY, "times": 1, "spar": TARGET,
		"says": "Now put your back into one.",
		"task": "Hold {attack} to draw a heavy blow, and let go to strike. A heavy staggers a man and breaks his guard."},
	{"id": "thrust", "deed": THRUST, "times": 1, "spar": TARGET,
		"says": "An edge skates off mail. The point finds the gaps in it. Give him the point.",
		"task": "{thrust}: a thrust."},
	{"id": "guard", "deed": BLOCKED, "times": 2, "spar": LIGHT,
		"says": "Your turn to stand for it. Guard up. Wat, lay on.",
		"task": "Hold {guard}: guard. Every blow you stop costs breath, and with none left your guard is beaten down."},
	{"id": "parry", "deed": PARRIED, "times": 1, "spar": LIGHT,
		"says": "Better than stopping a blow is turning it. Raise your guard just as it falls, and face him.",
		"task": "Press {guard} just before his blow lands: a parry. He reels, and your next blow comes quicker and harder."},
	{"id": "push", "deed": PUSHED, "times": 1, "spar": GUARDS,
		"says": "A man hiding behind his guard wants shoving. Shove him.",
		"task": "With {guard} held, press {attack}: a push. Keep {attack} held and you stab out of it."},
	{"id": "feint", "deed": FEINTED, "times": 1, "spar": TARGET,
		"says": "Begin a blow and take it back. A man who guards against nothing is open to the next.",
		"task": "Begin a blow with {attack}, then press {guard} before it falls: a feint."},
	{"id": "evade", "deed": EVADED, "times": 1, "spar": RED,
		"says": "Last. When the steel glints red, no guard will stop it. Do not be there.",
		"task": "A red glint: dodge as it falls (a direction and {dodge}). A yellow glint is a heavy: it breaks your guard, so parry it or dodge."},
	{"id": "torch", "deed": TORCH, "times": 1, "spar": REST,
		"says": "The light is going. Get your torch out: one hand for it, one for your sword.",
		"task": "{torch}: your torch out, or away."},
]
const PASSED := "You will do. Get some water in you; the Duke is three days off yet, they say."

var index := 0        # the lesson in hand; LESSONS.size() once the drill is done
var count := 0        # how many times its deed has been done
var waited := 0.0     # how long it has been asked for


func finished() -> bool:
	return index >= LESSONS.size()


## The lesson in hand, or {} once the drill is done.
func lesson() -> Dictionary:
	return {} if finished() else LESSONS[index]


## What the sparring man does in the lesson in hand; at rest once the drill is done.
func spar() -> String:
	return str(lesson().get("spar", REST))


## You have done a deed. True if it was the lesson's own (or one that counts as it) and was counted.
func did(deed: String) -> bool:
	if finished():
		return false
	var wanted := str(lesson().deed)
	if deed != wanted and not (COUNTS_AS.get(deed, []) as Array).has(wanted):
		return false
	count += 1
	if count >= int(lesson().times):
		_next()
	return true


## Time passing on the lesson in hand. True if the captain has waved it on.
func wait(dt: float) -> bool:
	if finished():
		return false
	waited += dt
	if waited < PATIENCE:
		return false
	_next()
	return true


## Goes straight to a lesson (for captures and checks): by its id, or past the last with "".
func skip_to(id: String) -> void:
	index = LESSONS.size()
	for i in LESSONS.size():
		if str(LESSONS[i].id) == id:
			index = i
	count = 0
	waited = 0.0


func _next() -> void:
	index += 1
	count = 0
	waited = 0.0


## A lesson's task with each {action} said as the player's own keys for it (names: action -> keys
## named); an action nobody has a name for is left as it stands.
static func worded(task: String, names: Dictionary) -> String:
	var out := task
	for action: String in names:
		out = out.replace("{%s}" % action, "[%s]" % str(names[action]))
	return out


## Every action a task names in braces.
static func actions_in(task: String) -> Array[String]:
	var out: Array[String] = []
	var from := task.find("{")
	while from >= 0:
		var to := task.find("}", from)
		if to < 0:
			break
		var action := task.substr(from + 1, to - from - 1)
		if not out.has(action):
			out.append(action)
		from = task.find("{", to)
	return out
