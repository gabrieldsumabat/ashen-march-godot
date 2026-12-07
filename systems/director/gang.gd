class_name Gang
extends RefCounted
## One bandit band and the hold it keeps (MapDb "holds"): its name, its leader and his kind
## (GangStyles: his own way, his guard's, his lieutenants'), its lieutenants, its renown, and whom
## it holds a grudge against. Its parties are of any kind (the user, 2026-12-06: the kinds of gang
## became kinds of party). Renown grows each time one of its parties comes home (more men, a
## tougher leader).

const MOST_RENOWN := 30
const BOSS_UNIT := "bandit_boss"
const LIEUTENANT_UNIT := "bandit_lieutenant"

var id := 0
var name := ""
var style := "rabble"
var boss := ""
var lieutenants: Array[String] = []
var renown := 0
var grudges: Array[String] = []     # "player" or another gang's who() ("gang:<id>")
var hold := ""                # the hold it keeps (a MapDb "holds" id)
var bank := 0.0               # silver it has to field its parties with (GangBank)


func who() -> String:
	return "gang:%d" % id


## Its name in the middle of a sentence ("the Gallows Lot"), or its boss's ("Black Tom's men").
func called() -> String:
	return name


## How big its boss's body is, as a share of a boss's (Body.for_rank): a gang that has grown has a
## bigger man at its head.
func boss_size() -> float:
	return minf(1.6, 1.0 + 0.02 * renown)


## How strong it is, to weigh off-map fights and who swallows whom.
func strength() -> float:
	return 3.0 + renown / 3.0


func has_grudge(against: String) -> bool:
	return against in grudges


func wants() -> Array:
	return GangStyles.style(style).wants


## The men a leader of it brings: as many as its style sends, more as it grows (GangStyles.roll_units).
func party_units(dice: Dice) -> Array[String]:
	return GangStyles.roll_units(style, dice, renown)


## Its scouts: the first it sends out in a raid, its common men and no named leader.
func scout_units(dice: Dice) -> Array[String]:
	return GangStyles.roll_units(style, dice)


func to_dict() -> Dictionary:
	return {"id": id, "name": name, "style": style, "boss": boss, "lieutenants": lieutenants.duplicate(),
		"renown": renown, "grudges": grudges.duplicate(), "hold": hold, "bank": bank}


static func from_dict(d: Dictionary) -> Gang:
	var g := Gang.new()
	g.id = SaveRead.whole_at(d, "id")
	g.name = str(d.get("name", "a gang"))
	g.style = str(d.get("style", "rabble")) if GangStyles.STYLES.has(str(d.get("style", ""))) else "rabble"
	g.boss = str(d.get("boss", ""))
	for l in SaveRead.array_at(d, "lieutenants"):
		g.lieutenants.append(str(l))
	g.renown = clampi(SaveRead.whole_at(d, "renown"), 0, MOST_RENOWN)
	for gr in SaveRead.array_at(d, "grudges"):
		g.grudges.append(str(gr))
	g.hold = str(d.get("hold", ""))
	g.bank = maxf(0.0, SaveRead.number_at(d, "bank", GangBank.start(g.style)))   # a save from before the banks: a new gang's
	return g
