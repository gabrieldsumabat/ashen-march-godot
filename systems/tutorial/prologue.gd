class_name Prologue
extends RefCounted
## The tutorial's story, after the ring and through it: the day the Duke came. You are a mercenary
## of the Grey Company, hired to defend Dunmere. The captain drills you (Drill); the Duke's scouts
## come out of the wood and are beaten; a scout of your own comes running to say the battle is
## lost; the Duke's heavy foot follow him, and you fall back down the south road and get away, which
## begins the campaign. Falling in the fight cuts the day short and begins the campaign too.
## The scene gives the facts each frame (advance); this says what stage the day is at.

const RING := "ring"           # the captain's drill
const SKIRMISH := "skirmish"   # the Duke's scouts
const WARNING := "warning"     # the scouts are down: your own scout comes running
const ROUT := "rout"           # the Duke's heavy foot: get out by the south road
const AWAY := "away"           # you got out: the campaign begins
const FELL := "fell"           # you fell in the fight: the day is cut short, and the campaign begins

const HORN_AFTER := 5.0        # seconds after the drill before the scouts' horn
const WARNING_MOST := 14.0     # seconds at most before the host comes, whether the scout reached you or not
const LEAVE_TIME := 3.0        # seconds of standing in the way out that it takes to be gone

## Who fights. The first of each of the Duke's parties sets on you; the rest go for the Company.
const COMPANY := ["raider", "marauder", "marauder", "levy"]   # the captain, then his men; the second is the man you spar with
const SCOUTS := ["host_levy", "host_levy", "host_footman"]
const HOST := ["host_man_at_arms", "host_man_at_arms", "host_knight", "host_captain", "host_halberdier", "host_halberdier", "host_man_at_arms"]
const HOST_ON_YOU := 2         # how many of the host come after you; the rest cut the Company down

const CAPTAIN := "Captain Garrick"
const SPARRING_MAN := "Wat"
const RUNNER := "Company scout"
const EXIT_NAME := "The south road"

# what is said as the day turns
const SAID := {
	SKIRMISH: [CAPTAIN, "That is the picket's horn. The Duke's scouts, out of the north wood. Company, to me! You too: earn your silver."],
	WARNING: [CAPTAIN, "That is the last of them. Hold: someone is coming through the trees. One of ours."],
	ROUT: [RUNNER, "Run! The line is broken, the town is lost! The Duke's whole host is behind me. Run!"],
}
const HOLD_THEM := [CAPTAIN, "South, down the road, and do not stop! We will hold them as long as we can. Go!"]
const GOALS := {
	RING: "The captain is seeing what you can do.",
	SKIRMISH: "Beat off the Duke's scouts.",
	WARNING: "The scouts are beaten.",
	ROUT: "Fall back south down the track and get out by the green light.",
}

## The situation, shown a page at a time when a campaign begins, whether the tutorial was played
## or not (StoryPages): each a title, a window of stained glass (StoryPictures, by its kind) and
## a few words; the last window is what the game's colours mean.
const STORY_TITLE := "The Grey Company is gone"
const PAGES: Array[Dictionary] = [
	{"title": "A hired sword", "picture": "hired",
		"text": "Dunmere's silver bought the Grey Company, and you with it: a mercenary far from home, paid to stand between the town and the Duke."},
	{"title": "The Duke's host came", "picture": "duke",
		"text": "The Duke's host came, more spears than the Company had men. By nightfall the Grey Company was wiped out on the field north of the town, its banner trodden into the mud."},
	{"title": "The burning", "picture": "cellar",
		"text": "They looted and burned the town. From the cellar below the alehouse you heard the cries for help, and you hid there among Maud's people until silence fell."},
	{"title": "The road south", "picture": "road",
		"text": "Now it falls to you to survive. The Duke's men hold every road, and they hunt a soldier in a grey cloak. Your homeland lies south: gather food, and timber and iron for a cart, and when there is enough for the road, go."},
	{"title": "Read the colours", "picture": "colours",
		"text": "One thing more before you climb the ladder. Whatever you might do is marked in a colour, and the colour tells you whether you can. The cellar's own light burns green: it is your way back."},
]

var stage := RING
var drill := Drill.new()
var _since := 0.0        # seconds in this stage
var _leaving := 0.0      # seconds stood in the way out


## One frame of the day. facts: "scouts" (how many of the Duke's scouts stand), "warned" (your scout
## has reached you), "at_exit" (you stand in the way out), "dead" (you have fallen). Returns the
## stage the day has just turned to, or "" if it has not turned.
func advance(dt: float, facts: Dictionary) -> String:
	_since += dt
	if facts.get("dead", false) and stage in [SKIRMISH, WARNING, ROUT]:
		return _turn_to(FELL)
	match stage:
		RING:
			if not drill.finished():
				_since = 0.0
			elif _since >= HORN_AFTER:
				return _turn_to(SKIRMISH)
		SKIRMISH:
			if int(facts.get("scouts", 0)) <= 0:
				return _turn_to(WARNING)
		WARNING:
			if facts.get("warned", false) or _since >= WARNING_MOST:
				return _turn_to(ROUT)
		ROUT:
			_leaving = _leaving + dt if facts.get("at_exit", false) else 0.0
			if _leaving >= LEAVE_TIME:
				return _turn_to(AWAY)
	return ""


## The fight begun at once, for a check: the scouts come, the ring is done.
func begin_fight() -> void:
	drill.skip_to("")
	_turn_to(SKIRMISH)


func in_fight() -> bool:
	return stage in [SKIRMISH, WARNING, ROUT]


## The way out is shut until the day is lost.
func exit_open() -> bool:
	return stage == ROUT


## How far through slipping away you are, 0 to 1.
func leaving() -> float:
	return clampf(_leaving / LEAVE_TIME, 0.0, 1.0)


func goal() -> String:
	return str(GOALS.get(stage, ""))


func _turn_to(next: String) -> String:
	stage = next
	_since = 0.0
	_leaving = 0.0
	return next
