class_name Gangs
extends RefCounted
## The bandit gangs in the hills, and what happens between them from raid to raid:
##   - a gang grows (renown) each time one of its parties gets off the map, more with a haul
##   - it shrinks a little for every three of its men killed
##   - a big gang slowly loses men overnight; a gang that kills another's lieutenant is owed a grudge
##   - its boss killed, the first lieutenant leads and holds a grudge against the killer (you, or
##     the gang that did it); a new lieutenant may rise from the ranks
##   - a gang with no boss and no lieutenant, or whose boss falls when it cannot pay for another party,
##     is swallowed by the gang that broke it, or scatters
##   - each gang has a bank of silver that buys its parties in a raid (GangBank); each night it pays
##     its upkeep, and a gang that can no longer pay for a party drifts apart
##   - overnight, gangs with a grudge may meet off the map; a gang gone is replaced by a new one
## Each change is told as a line for the report. Black Tom's gang holds the Reeve's Hall at first.

const COUNT := 4
const BLACK_TOM := "Black Tom"
const CLASH_CHANCE := 0.3          # a night that two gangs with a grudge meet off the map
const RISE_CHANCE := 0.5           # a new lieutenant rises when the last one takes over
const RECRUIT_CHANCE := 0.25       # a night a gang short of lieutenants finds one
const MEN_PER_RENOWN := 3          # men a gang loses for each renown it loses
const MOST_GAIN := 3               # renown a gang can gain from one raid
const BLEEDS_ABOVE := 10           # a gang bigger than this loses a little each night (men drift off)

var list: Array[Gang] = []
var next_id := 1
var used := {}                     # every boss's and lieutenant's name so far: never given twice


static func fresh(dice: Dice) -> Gangs:
	var g := Gangs.new()
	g.setup(dice)
	return g


func setup(dice: Dice) -> void:
	list.clear()
	next_id = 1
	used = {BLACK_TOM: true}
	var tom := _make("deserters", dice)
	tom.boss = BLACK_TOM
	tom.holds_hall = true
	tom.renown = 3
	while list.size() < COUNT:
		_make(_free_style(dice), dice)


func gang(gang_id: int) -> Gang:
	for g in list:
		if g.id == gang_id:
			return g
	return null


## The gang a chronicle names ("gang:<id>"), or null.
func by_who(who: String) -> Gang:
	return gang(int(who.substr(5))) if who.begins_with("gang:") else null


func hall_holder() -> Gang:
	for g in list:
		if g.holds_hall:
			return g
	return null


# ------------------------------------------------------------------ after a raid

## What the raid's chronicle (RaidDirector.chronicle) does to the gangs. Returns lines to tell.
func apply(chronicle: Array, dice: Dice) -> Array[String]:
	var lines: Array[String] = []
	var gained := {}
	for e: Dictionary in chronicle:
		if e.kind == "left":
			gained[e.who] = int(gained.get(e.who, 0)) + 1 + (1 if int(e.haul) > 0 and not e.breaking else 0)
	for who in gained:
		var g := by_who(str(who))
		if g:
			g.renown = mini(Gang.MOST_RENOWN, g.renown + mini(MOST_GAIN, int(gained[who])))
	var lost := {}
	for e: Dictionary in chronicle:
		if e.kind == "death":
			lost[e.who] = float(lost.get(e.who, 0.0)) + float(e.get("share", 1.0))   # a co-op party's kills weigh their share
	for who in lost:
		var g := by_who(str(who))
		if g:
			g.renown = maxi(0, g.renown - int(float(lost[who]) / MEN_PER_RENOWN + 0.0001))
	for e: Dictionary in chronicle:
		if e.kind != "death" or str(e.get("rank", "")) == "":
			continue
		var g := by_who(str(e.who))
		if g == null:
			continue
		if e.rank == LeaderRank.BOSS and str(e.get("name", "")) == g.boss:
			_boss_falls(g, str(e.by), dice, lines)
		elif e.rank == LeaderRank.LIEUTENANT and g.lieutenants.has(str(e.get("name", ""))):
			g.lieutenants.erase(str(e.name))
			var killers := by_who(str(e.by))
			if killers and killers != g and not g.has_grudge(killers.who()):
				g.grudges.append(killers.who())
				lines.append("%s, one of %s's lieutenants, is dead at the hands of %s, and %s wants them paid back." % [e.name, g.boss, killers.called(), g.boss])
			else:
				lines.append("%s, one of %s's lieutenants, is dead." % [e.name, g.boss])
	return lines


func _boss_falls(g: Gang, by: String, dice: Dice, lines: Array[String]) -> void:
	var old := g.boss
	if g.lieutenants.is_empty() or GangBank.broke(g.bank, g.style):   # a boss out with its last party: it dies with him
		var winner := by_who(by)
		if winner and winner != g:
			_swallow(g, winner, lines)
		else:
			_scatter(g, by, lines)
		return
	g.boss = g.lieutenants.pop_front()
	var avenger := ""
	if (by == "player" or (by.begins_with("gang:") and by != g.who() and by_who(by) != null)) and not g.has_grudge(by):
		g.grudges.append(by)
	if by == "player":
		avenger = ", and wants your blood"
	elif by_who(by) != null:
		avenger = ", sworn to pay back %s" % by_who(by).called()
	lines.append("%s is dead. %s leads %s now%s." % [old, g.boss, g.called(), avenger])
	if g.lieutenants.is_empty() and dice.chance(RISE_CHANCE):
		g.lieutenants.append(_new_name(dice))


## A broken gang's men go over to the gang that broke it, which grows.
func _swallow(loser: Gang, winner: Gang, lines: Array[String]) -> void:
	winner.renown = mini(Gang.MOST_RENOWN, winner.renown + maxi(1, int(loser.renown / 2) + 1))
	if loser.holds_hall:
		winner.holds_hall = true
	_remove(loser)
	lines.append("%s have swallowed what was left of %s. %s has more men than ever." % [Wording.sentence(winner.called()), loser.called(), winner.boss])


func _scatter(g: Gang, by: String, lines: Array[String]) -> void:
	_remove(g)
	lines.append("%s are finished: with %s dead there is nobody to hold them together%s." % [Wording.sentence(g.called()), g.boss if g.boss != "" else "their boss", ", and you did it" if by == "player" else ""])


func _remove(g: Gang) -> void:
	list.erase(g)
	for other in list:
		other.grudges.erase(g.who())
	if g.holds_hall and hall_holder() == null and not list.is_empty():
		_strongest().holds_hall = true


## A boss known to be dead (a save from before the gangs, where you had killed him): his gang
## goes on as if it had just happened.
func fallen(boss_name: String, by: String, dice: Dice) -> Array[String]:
	var lines: Array[String] = []
	for g in list:
		if g.boss == boss_name:
			_boss_falls(g, by, dice, lines)
			break
	return lines


# ------------------------------------------------------------------ overnight

## The night between raids. Returns lines for the morning report.
func advance_day(dice: Dice) -> Array[String]:
	var lines: Array[String] = []
	_clash(dice, lines)
	for g in list.duplicate():
		if GangBank.broke(g.bank, g.style) and not g.holds_hall:
			_remove(g)
			lines.append("%s are finished: %s can no longer pay his men, and they have drifted off." % [Wording.sentence(g.called()), g.boss])
			continue
		g.bank = GangBank.after_upkeep(g.bank, g.style)
		if g.lieutenants.size() < 2 and dice.chance(RECRUIT_CHANCE):
			g.lieutenants.append(_new_name(dice))
		if g.renown > BLEEDS_ABOVE:
			g.renown -= 1
	while list.size() < COUNT:
		var g := _make(_free_style(dice), dice)
		lines.append("A new gang has come down from the hills: %s, under %s." % [g.called(), g.boss])
	if hall_holder() == null and not list.is_empty():
		var h := _strongest()
		h.holds_hall = true
		lines.append("%s have taken the Reeve's Hall." % Wording.sentence(h.called()))
	return lines


## One feud, at most, comes to blows each night: the stronger gang usually wins, and the loser's
## boss falls.
func _clash(dice: Dice, lines: Array[String]) -> void:
	for g in list:
		for gr in g.grudges:
			var rival := by_who(gr)
			if rival == null or not dice.chance(CLASH_CHANCE):
				continue
			var g_wins := dice.chance(g.strength() / (g.strength() + rival.strength()))
			var winner := g if g_wins else rival
			var loser := rival if g_wins else g
			lines.append("%s and %s fought it out in the hills." % [Wording.sentence(g.called()), rival.called()])
			_boss_falls(loser, winner.who(), dice, lines)
			return


# ------------------------------------------------------------------ making gangs

func _make(style_id: String, dice: Dice) -> Gang:
	var g := Gang.new()
	g.id = next_id
	next_id += 1
	g.style = style_id
	g.name = _new_gang_name(style_id, dice)
	list.append(g)   # before naming its men, so no name is drawn twice
	g.boss = _new_name(dice)
	g.lieutenants.append(_new_name(dice))
	if dice.chance(0.5):
		g.lieutenants.append(_new_name(dice))
	g.renown = dice.range_i(0, 1)
	g.bank = GangBank.start(style_id)
	return g


func _free_style(dice: Dice) -> String:
	var taken := list.map(func(g: Gang) -> String: return g.style)
	var free := GangStyles.STYLES.keys().filter(func(s: String) -> bool: return not s in taken)
	return str(dice.pick(free)) if not free.is_empty() else str(dice.pick(GangStyles.STYLES.keys()))


func _new_gang_name(style_id: String, dice: Dice) -> String:
	var taken := list.map(func(g: Gang) -> String: return g.name)
	var free := (GangStyles.style(style_id).names as Array).filter(func(n: String) -> bool: return not n in taken)
	return str(dice.pick(free)) if not free.is_empty() else "the %s Band" % style_id.capitalize()


## A name nobody has had: a first name and a surname or byname (GangStyles.FIRST, LAST).
func _new_name(dice: Dice) -> String:
	for attempt in 60:
		var n := "%s %s" % [dice.pick(GangStyles.FIRST), dice.pick(GangStyles.LAST)]
		if not used.has(n):
			used[n] = true
			return n
	return "a new man"


func _strongest() -> Gang:
	var best: Gang = null
	for g in list:
		if best == null or g.strength() > best.strength():
			best = g
	return best


func to_dict() -> Dictionary:
	return {"list": list.map(func(g: Gang) -> Dictionary: return g.to_dict()), "next": next_id, "used": used.keys()}


## Old saves have no gangs: they get a fresh set.
func load_from(d: Dictionary, dice: Dice) -> void:
	list.clear()
	for gd in SaveRead.array_at(d, "list"):
		if gd is Dictionary:
			list.append(Gang.from_dict(gd))
	next_id = SaveRead.whole_at(d, "next", 1)
	used = {}
	for n in SaveRead.array_at(d, "used"):
		used[str(n)] = true
	for g in list:
		used[g.boss] = true
		for l in g.lieutenants:
			used[l] = true
	for g in list:
		next_id = maxi(next_id, g.id + 1)
	if list.is_empty():
		setup(dice)
