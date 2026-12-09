class_name Gangs
extends RefCounted
## The bandit bands and the holds they keep (the user, 2026-12-06; docs/world-redesign.md), and
## what happens between them from raid to raid:
##   - there are four holds (HOLDS), each kept by a band under its leader
##   - a band grows (renown) each time one of its parties comes home, more with a haul
##   - it shrinks a little for every three of its men killed
##   - a big band slowly loses men overnight; a band that kills another's lieutenant is owed a grudge
##   - its leader killed, the band is destroyed and a new one rises in its place at once (the user,
##     2026-12-07), with a new gang's bank (GangBank.start)
##   - each band has a bank of silver that buys its parties in a raid (GangBank); each night it pays
##     its upkeep, and a band that can no longer pay for a party drifts apart, a new one in its place
##   - a band with no lieutenant left finds one overnight: he keeps its gate (RaidGangs)
##   - overnight, bands with a grudge may meet off the map
## Each change is told as a line for the report. Whoever keeps the Reeve's Hall is no band's man
## (HallBosses).

const HOLDS := ["rock_woods", "forest_camp", "outpost", "refugee_camp"]
const HOLD_NAMES := {"rock_woods": "Rock Woods", "forest_camp": "the Forest Camp", "outpost": "the Fortified Outpost", "refugee_camp": "the Refugee Camp",
	"abbey": "St Osyth's Abbey"}
## The hold the bandits take once the holy war's two sides have left it (the user, 2026-12-08), and
## what the leader of the band that takes it is called.
const KINGS_HOLD := "abbey"
const KING := "The Bandit King"
const CLASH_CHANCE := 0.3          # a night that two bands with a grudge meet off the map
const RECRUIT_CHANCE := 0.25       # a night a band short of lieutenants finds one
const MEN_PER_RENOWN := 3          # men a band loses for each renown it loses
const MOST_GAIN := 3               # renown a band can gain from one raid
const BLEEDS_ABOVE := 10           # a band bigger than this loses a little each night (men drift off)

var list: Array[Gang] = []
var next_id := 1
var used := {}                     # every leader's and lieutenant's name so far: never given twice
var opened: Array[String] = []     # holds that have come to be held besides the four (open_hold)


static func fresh(dice: Dice) -> Gangs:
	var g := Gangs.new()
	g.setup(dice)
	return g


func setup(dice: Dice) -> void:
	list.clear()
	next_id = 1
	used = {}
	for hold: String in HOLDS:
		_make(_free_style(dice), dice, hold)


## Every hold a band keeps: the four, and any opened since.
func holds() -> Array[String]:
	var out: Array[String] = []
	out.assign(HOLDS)
	out.append_array(opened)
	return out


## A place becomes a hold: a band moves into it with the next night (advance_day).
func open_hold(hold: String) -> void:
	if not hold in HOLDS and not hold in opened:
		opened.append(hold)


func gang(gang_id: int) -> Gang:
	for g in list:
		if g.id == gang_id:
			return g
	return null


## The gang a chronicle names ("gang:<id>"), or null.
func by_who(who: String) -> Gang:
	return gang(int(who.substr(5))) if who.begins_with("gang:") else null


## The band that keeps a hold.
func at_hold(hold: String) -> Gang:
	for g in list:
		if g.hold == hold:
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


## A band's leader is dead: the band is destroyed, and a new one rises in its place. The band that
## did it grows.
func _boss_falls(g: Gang, by: String, dice: Dice, lines: Array[String]) -> void:
	var winner := by_who(by)
	if winner and winner != g:
		winner.renown = mini(Gang.MOST_RENOWN, winner.renown + maxi(1, int(g.renown / 2) + 1))
	lines.append("%s is dead, and %s are finished%s." % [g.boss, g.called(),
		": you did it" if by == "player" else (", broken by %s" % winner.called() if winner and winner != g else "")])
	_replace(g, dice, lines)


## A band is gone, and a new one takes its hold at once, with a new gang's bank (the user,
## 2026-12-07: for now it just starts at the default amount).
func _replace(g: Gang, dice: Dice, lines: Array[String]) -> void:
	list.erase(g)
	for other in list:
		other.grudges.erase(g.who())
	if g.hold == "":
		return
	var risen := _make(_free_style(dice), dice, g.hold)
	lines.append("A new band has taken %s: %s, under %s." % [hold_name(g.hold), risen.called(), risen.boss])


static func hold_name(hold: String) -> String:
	return str(HOLD_NAMES.get(hold, hold))


# ------------------------------------------------------------------ overnight

## The night between raids. Returns lines for the morning report.
func advance_day(dice: Dice) -> Array[String]:
	var lines: Array[String] = []
	_clash(dice, lines)
	for g in list.duplicate():
		if GangBank.broke(g.bank, g.style):
			lines.append("%s are finished: %s can no longer pay his men, and they have drifted off." % [Wording.sentence(g.called()), g.boss])
			_replace(g, dice, lines)
			continue
		g.bank = GangBank.after_upkeep(g.bank, g.style)
		if g.lieutenants.is_empty() or (g.lieutenants.size() < 2 and dice.chance(RECRUIT_CHANCE)):
			g.lieutenants.append(_new_name(dice))
		if g.renown > BLEEDS_ABOVE:
			g.renown -= 1
	_fill_the_holds(dice, lines)
	return lines


## Every hold has its band: one with none (an old save's, standing empty) gets a new one.
func _fill_the_holds(dice: Dice, lines: Array[String]) -> void:
	for hold: String in holds():
		if at_hold(hold) == null:
			var g := _make(_free_style(dice), dice, hold)
			if hold == KINGS_HOLD:
				g.boss = KING
				lines.append("%s is the bandits' now: %s have moved in, and the man who leads them calls himself the Bandit King." % [hold_name(hold), g.called()])
			else:
				lines.append("A new band has moved into %s: %s, under %s." % [hold_name(hold), g.called(), g.boss])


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

func _make(style_id: String, dice: Dice, hold: String) -> Gang:
	var g := Gang.new()
	g.id = next_id
	next_id += 1
	g.hold = hold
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
		if not used.has(n) and not HallBosses.is_named(n):
			used[n] = true
			return n
	return "a new man"


func to_dict() -> Dictionary:
	return {"list": list.map(func(g: Gang) -> Dictionary: return g.to_dict()), "next": next_id, "used": used.keys(), "opened": opened.duplicate()}


## Old saves have no gangs: they get a fresh set. A save from before the holds had Black Tom's gang
## among them and no gang at a hold: his is taken out (he is no gang's man, HallBosses), and the rest
## take the holds in order. A hold a save left empty gets a new band.
func load_from(d: Dictionary, dice: Dice) -> void:
	list.clear()
	opened.assign(SaveRead.array_at(d, "opened").map(func(v: Variant) -> String: return str(v)).filter(func(h: String) -> bool: return HOLD_NAMES.has(h) and not h in HOLDS))
	for gd in SaveRead.array_at(d, "list"):
		if gd is Dictionary and not HallBosses.is_named(str((gd as Dictionary).get("boss", ""))):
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
		return
	_seat_at_holds()
	var told: Array[String] = []
	_fill_the_holds(dice, told)


## Every band keeps one hold and no two the same: a band with none (an old save's) takes a free one,
## and one too many is let go.
func _seat_at_holds() -> void:
	var taken := {}
	for g in list.duplicate():
		if g.hold in holds() and not taken.has(g.hold):
			taken[g.hold] = true
			continue
		g.hold = ""
		for hold: String in holds():
			if not taken.has(hold):
				g.hold = hold
				taken[hold] = true
				break
		if g.hold == "":
			list.erase(g)
