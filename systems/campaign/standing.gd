class_name Standing
extends RefCounted
## Where you stand with the two sides at the church, the Order of the White Hart and the Sultan's
## men: -100..100 each. One side at a time: whatever raises you with one lowers you with the other,
## by half as much. Brother Anselm does the talking (relics sent, the casket, their errands).
##   hostile   below -30   their men set on you on sight
##   wary      -30 to 19   they warn you off (where you start)
##   friendly  20 to 59    they let you be, unless you strike one of them
##   sworn     60 and up   as friendly, and they come to your side in a fight

const SIDES := FactionDb.CHURCH_SIDES
const START := -10
const HOSTILE := -30
const FRIENDLY := 20
const SWORN := 60
const KILL := -15              # one of their men, by your hand
const KILL_RIVAL := 8          # one of the other side's
const FELL := -5               # you fell to them
const ERRAND := 20             # their errand done: ERRAND_KILLS of the other side's men
const ERRAND_KILLS := 3
const CASKET := 50
const TURNED := -60            # the other side, when the casket goes to its rival
## What each standing means for you, in a few words (the camp says it).
const SAYS := {"hostile": "their men set on you on sight", "wary": "they warn you off", "friendly": "they let you be", "sworn": "they will fight at your side"}

var score := {FactionDb.THE_ORDER: START, FactionDb.MAMLUKS: START}
var errand_kills := {FactionDb.THE_ORDER: 0, FactionDb.MAMLUKS: 0}   # toward each side's errand


static func rival(side: String) -> String:
	return FactionDb.MAMLUKS if side == FactionDb.THE_ORDER else FactionDb.THE_ORDER


static func name_of(side: String) -> String:
	return "the Order" if side == FactionDb.THE_ORDER else "the Sultan's men"


func band(side: String) -> String:
	var s := int(score.get(side, START))
	if s < HOSTILE:
		return "hostile"
	if s >= SWORN:
		return "sworn"
	if s >= FRIENDLY:
		return "friendly"
	return "wary"


## Whether their men let you be (friendly or sworn).
func lets_be(side: String) -> bool:
	return band(side) in ["friendly", "sworn"]


## A deed for (delta > 0) or against (delta < 0) a side; a gain costs the other side half as much.
func deed(side: String, delta: int) -> void:
	score[side] = clampi(int(score[side]) + delta, -100, 100)
	if delta > 0:
		var other := rival(side)
		score[other] = clampi(int(score[other]) - delta / 2, -100, 100)


## Men of a side you killed in a raid. Returns lines for the report.
func killed(side: String, n: int) -> Array[String]:
	var lines: Array[String] = []
	if n <= 0:
		return lines
	var other := rival(side)
	for i in n:
		deed(side, KILL)
		deed(other, KILL_RIVAL)
	if band(other) != "hostile":
		errand_kills[other] = int(errand_kills[other]) + n
		if int(errand_kills[other]) >= ERRAND_KILLS:
			errand_kills[other] = 0
			deed(other, ERRAND)
			lines.append("Brother Anselm brings word: %s know what you did to %s, and count it as done for them." % [name_of(other), name_of(side)])
	return lines


## You lifted the casket from under the eyes of those who held the church: they will not forget it.
func lifted_under_guard(side: String) -> void:
	score[side] = -100


## The casket, seen by Brother Anselm to one side: that side owes you much, the other turns on you.
func casket_given(side: String) -> void:
	deed(side, CASKET)
	var other := rival(side)
	score[other] = mini(int(score[other]), TURNED)


## What the errand of a side is, and how far along it is, for Brother Anselm to say.
func errand_text(side: String) -> String:
	if band(side) == "hostile":
		return "%s will not deal with you." % Wording.sentence(name_of(side))
	return "%s want %d of %s dead (%d so far)." % [Wording.sentence(name_of(side)), ERRAND_KILLS, name_of(rival(side)), int(errand_kills[side])]


func to_dict() -> Dictionary:
	return {"score": score.duplicate(), "errand_kills": errand_kills.duplicate()}


func load_from(d: Dictionary) -> void:
	var raw_score := SaveRead.dict_at(d, "score")
	var raw_kills := SaveRead.dict_at(d, "errand_kills")
	for side in SIDES:
		score[side] = clampi(SaveRead.whole_at(raw_score, side, START), -100, 100)
		errand_kills[side] = maxi(0, SaveRead.whole_at(raw_kills, side))
