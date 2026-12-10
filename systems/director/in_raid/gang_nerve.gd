class_name GangNerve
extends DirectorAide
## How a gang's party in a raid weighs the men it meets (BanditNerve; the user, 2026-12-02 to
## 2026-12-07): you, the Duke's men and other gangs' parties, whom it falls on, goes round or runs
## from; the parties of a gang it holds a grudge against, which it seeks out; the places the Duke's
## men guard, which it keeps its looting from unless it would take them on; and the containers its
## gang's parties have picked clean.

const FEUD_SEEK := BanditNerve.NOTICE   # metres within which a party finds a gang it has a grudge against, or keeps after its prey
const HOST_SHY := 20.0             # metres a gang's party keeps its looting from a place the Duke's men hold
const RETHINK := 15.0              # seconds a party keeps to its mind about another before weighing it again

var _feuds_told := {}
var _minds := {}                  # "party:other" -> whether it means to fall on it, and until when (weigh)
var _picked_clean := {}           # "gang:what it came for" -> {container id: true}: what its parties have left nothing of that in, this raid


## Parties of a gang with a grudge against a gang that is here go after it, and say so once.
func after_moves() -> void:
	for b in d.bands:
		if b.is_gone() or b.engaged or b.breaking or b.gang_id < 0 or b.objective_kind() in [LeaveObjective.KIND, FeudObjective.KIND] or b.in_hall or b.keeps_ground():
			continue
		var rival := nearest_rival(b)
		if rival == null or not _mind(b, rival, b.pos.distance_to(rival.pos)):
			continue   # a rival it is no match for, or not yet: it keeps at its errand
		b.set_objective(FeudObjective.KIND)
		var key := "%d:%d" % [b.gang_id, rival.gang_id]
		if not _feuds_told.has(key):
			_feuds_told[key] = true
			d.say("%s have caught wind of %s: there is bad blood between them." % [b.called(), rival.called()], "info", "")


## A party of a gang meets you, of this strength, at `at` (BanditNerve.decide): it fights (true), or
## goes round you and keeps at its errand, or makes for a way out round you with what it carries
## (false). A party of no gang (the Host, the arena's) always fights. foe_busy: you are fighting
## someone else.
func meets(b: Warband, at: Vector2, theirs: int, foe_busy: bool) -> bool:
	if b.style == "" or b.in_hall or b.keeps_ground() or not d.weigh_odds:
		return true
	var choice := BanditNerve.decide(GangStyles.style(b.style), BanditNerve.strength(b.alive_units()), theirs, b.fill(), foe_busy, b.engaged)
	if choice == BanditNerve.FIGHT:
		return true
	_steer_clear(b, at, choice == BanditNerve.FLEE)
	return false


## A party of a gang has come within `dist` metres of another party (BanditNerve.NOTICE): whether it
## means to fall on it (BanditNerve.fight_chance, rolled once and kept for RETHINK). If it does not,
## it goes round, or off with what it carries; if it does and that party is a gang's, it goes after
## it (FeudObjective). A party of no gang (the Host) always means to.
func weigh(b: Warband, other: Warband, dist: float) -> bool:
	if b.style == "" or b.in_hall or b.keeps_ground() or not d.weigh_odds:
		return true
	if _mind(b, other, dist) or _came_for_its_charge(b, other):
		return true
	_steer_clear(b, other.pos, LootObjective.done(b) or b.fill() >= BanditNerve.FLEES_WITH)
	return false


## Whether a party is on its way to what this party of the Duke's guards: it weighed the guard when
## it chose the place (shies_from) and has come to take it on, so it does not go round them now
## (until 2026-12-07 it then rolled as for any of the Duke's men, three times in ten at best, and
## mostly went round the guard it had come for).
func _came_for_its_charge(b: Warband, other: Warband) -> bool:
	var c := d.raid.container(b.target_container)
	return c != null and guard_at(c.pos) == other and not shies_from(b, c.pos)


## Whether it means to fall on another party `dist` metres off: rolled (fight_chance) and kept for
## RETHINK; meaning to, it goes after a gang's party (_go_after).
func _mind(b: Warband, other: Warband, dist: float) -> bool:
	if b.engaged or b.prey == other.id:
		return true
	var key := "%d:%d" % [b.id, other.id]
	var mind: Dictionary = _minds.get(key, {})
	if mind.is_empty() or d.raid.elapsed >= float(mind.until):
		var kind := kind_of(b, other)
		var chance := BanditNerve.fight_chance(GangStyles.style(b.style), BanditNerve.strength(b.alive_units()), BanditNerve.strength(other.alive_units()),
			b.fill(), other.engaged, kind, GangBank.haul(other) / maxf(1.0, GangBank.cost_of(b)), dist)
		mind = {"until": d.raid.elapsed + RETHINK, "fight": d.dice.chance(chance), "kind": kind}
		_minds[key] = mind
		if mind.fight and kind != BanditNerve.HOST:
			_go_after(b, other, kind)
	return bool(mind.fight)


## What another party is to a gang's: a rival gang's, another gang's, or the Duke's (anyone of no gang).
func kind_of(b: Warband, other: Warband) -> String:
	if other.gang_id < 0 or other.style == "":
		return BanditNerve.HOST
	return BanditNerve.RIVAL if feuding(b, other) else BanditNerve.GANG


func _go_after(b: Warband, other: Warband, kind: String) -> void:
	if b.objective_kind() == LeaveObjective.KIND or b.breaking:
		return
	b.prey = other.id
	b.set_objective(FeudObjective.KIND)
	if kind == BanditNerve.GANG:
		d.record.note(d.raid.elapsed, "errand", "%s go after %s for what they carry" % [RaidLog.name_of(b), RaidLog.name_of(other)], b.id, b.pos)


## It goes round a party at `at` and keeps at its errand, or (off) makes for a way out round it.
func _steer_clear(b: Warband, at: Vector2, off: bool) -> void:
	if b.is_going_round():
		return
	if off and b.objective_kind() != LeaveObjective.KIND:
		b.set_objective(LeaveObjective.KIND)
		if d.near_player(b.pos, LeaveObjective.SEEN_LEAVING):
			d.say("%s think better of it and make off with what they carry." % b.called(), "info", b.faction)
	if off or b.objective_kind() == LeaveObjective.KIND:
		b.shunned = at
		off = true
	else:
		LootObjective.turned_back(b, at, d.raid)
	var way := d.way_home(b) if off else (b.dest if b.has_dest else d.hub())
	b.go_round(at, way, Warband.HURRY if off else Warband.WALK)


## The nearest party of a gang this party's gang holds a grudge against, within FEUD_SEEK.
func nearest_rival(b: Warband) -> Warband:
	var g := d.bandits.gang_of(b)
	if g == null or g.grudges.is_empty():
		return null
	return d.nearest_band(b.pos, func(o: Warband) -> bool:
		return not o.is_gone() and o != b and g.has_grudge(o.who()) and o.pos.distance_to(b.pos) <= FEUD_SEEK)


## Two parties whose gangs have a grudge between them, either way.
func feuding(a: Warband, b: Warband) -> bool:
	if d.bandits.gangs == null:
		return false
	var ga := d.bandits.gang_of(a)
	var gb := d.bandits.gang_of(b)
	return (ga != null and ga.has_grudge(b.who())) or (gb != null and gb.has_grudge(a.who()))


## The party of the Duke's that guards a place (it holds ground within HOST_SHY of it), or null.
func guard_at(at: Vector2) -> Warband:
	for o in d.bands:
		if o.faction == FactionDb.HOST and o.holds != "" and not o.is_gone() and o.pos.distance_to(at) < HOST_SHY:
			return o
	return null


## Whether a gang's party keeps its looting from a place the Duke's men guard: it does unless it
## would take the guard on (BanditNerve.decide: its kind's nerve, the odds, what it carries). A
## party that would comes for what they guard, and that is what the two fight over (the user,
## 2026-12-07: "I'd want them to fight but the fights should be more purposeful"); one that would
## not loots elsewhere, as every party did (2026-12-04).
func shies_from(b: Warband, at: Vector2) -> bool:
	var guard := guard_at(at)
	if guard == null:
		return false
	return BanditNerve.decide(GangStyles.style(b.style), BanditNerve.strength(b.alive_units()), BanditNerve.strength(guard.alive_units()), b.fill(), guard.engaged, false) != BanditNerve.FIGHT


## A gang's party has been through a container and left nothing it came for in it: no party of its
## gang after the same goes back to it this raid (picked_clean), so the next looks further off.
func note_picked_clean(b: Warband, container_id: String) -> void:
	if b.gang_id >= 0:
		_picked_clean.get_or_add(_agenda(b), {})[container_id] = true


func picked_clean(b: Warband, container_id: String) -> bool:
	return b.gang_id >= 0 and _picked_clean.get(_agenda(b), {}).has(container_id)


static func _agenda(b: Warband) -> String:
	return "%d:%s" % [b.gang_id, b.want]
