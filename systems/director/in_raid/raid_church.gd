class_name RaidChurch
extends RaidPart
## The church in a raid. Where the Order of the White Hart and the Sultan's men both are
## (ChurchWar), one of them holds the church when you come, and a party of the other comes against
## it partway through. Once one side's party is beaten, both pull back off the map, the winners
## stripping what they can carry first; the church stands empty for the rest of the raid. The Order
## keeps the church and nothing else, and closes ranks when you kill one of its brothers.

const ASSAULT_AT := Vector2(0.12, 0.4)   # how far into the raid the other side comes (share of it)
const QUARREL_REACH := 12.0     # metres past the church's grounds within which the bandits and a church side fight over it

var holder := ""          # who holds the church this raid ("order", "mamluks"); "" the old way (ChurchWar)
var decided := false      # its clash is over for this raid: both sides have pulled back
var assault_at := -1.0    # when the other side comes against the church
var _posts := 0


## The holders at the church when you arrive: one party, two on a harder map.
func setup() -> void:
	if holder == "":
		return
	if pos() == Vector2.INF:
		holder = ""
		return
	for i in (2 if d.raid.tier >= 2 else 1):
		var b := d.make_band(holder)
		if b:
			b.pos = b.post
			d.add(b)
	assault_at = d.raid.duration * d.dice.range_f(ASSAULT_AT.x, ASSAULT_AT.y)


func step() -> void:
	if holder == "" or decided or assault_at < 0.0 or d.raid.elapsed < assault_at:
		return
	assault_at = -1.0
	_send_assault()


## One of the Order killed by you: the brothers at the church close ranks and fight on sight.
func on_death(b: Warband, _index: int, by_player: bool, _at: Vector2) -> void:
	if not by_player or b.faction != FactionDb.THE_ORDER:
		return
	var told := false
	for o in d.bands:
		if o.faction == FactionDb.THE_ORDER and not o.is_gone() and o.aggression < Aggression.BOLD:
			o.aggression = Aggression.BOLD
			if not told:
				told = true
				d.say("A bell at the church: the brothers of the White Hart close ranks.", "threat", FactionDb.THE_ORDER)


## A party of a church side takes a post by the church: a line (the Sultan's men harry), and they
## never run. False if the map has no church.
func keep(b: Warband) -> bool:
	var church := MapDb.zone_in(d.raid.map, "church")
	if church.is_empty():
		return false
	var a := _posts * 2.4
	_posts += 1
	b.post = d.clamp_to_map(church.pos + Vector2(cos(a), sin(a)) * float(church.get("radius", 8.0)) * 0.55)
	var ground := MapDb.layout(d.raid.map_id)
	if ground:
		b.post = ground.nearest_walkable(b.post)   # never inside the church's walls
	b.adopt(StrategyBook.HOLD_POST, _tactic_of(b.faction))
	b.morale = 0.0
	return true


## How a church side fights: the Sultan's men harry, the Order holds a line (even the assault, which
## StrategyBook has harrying).
func _tactic_of(side: String) -> String:
	return StrategyBook.HARRY if side == FactionDb.MAMLUKS else StrategyBook.LINE


## The other side comes in by a road and makes for the church.
func _send_assault() -> void:
	var side := Standing.rival(holder)
	var b := d.make_band(side, "", true)
	var way := d.quiet_way_in()
	if b == null or way.is_empty():
		return
	b.adopt(StrategyBook.ASSAULT, _tactic_of(side))
	b.aggression = maxi(b.aggression, Aggression.WARY)
	b.pos = way.pos
	d.add(b)
	d.new_bands.append(b)
	if side == FactionDb.MAMLUKS:
		d.say("Yellow banners near %s: the Sultan's men are coming for the church." % Wording.mid(way.name), "threat", side)
	else:
		d.say("White surcoats near %s: the Order of the White Hart is coming to take back its church." % Wording.mid(way.name), "threat", side)


## The middle of the map's church, or Vector2.INF if it has none.
func pos() -> Vector2:
	var church := MapDb.zone_in(d.raid.map, "church")
	return Vector2.INF if church.is_empty() else church.pos


## The nearest party of the other side still holding the church, or null.
func defender(attacker: Warband) -> Warband:
	var best: Warband = null
	for b in d.bands:
		if b.is_gone() or b.breaking or b.faction != Standing.rival(attacker.faction) or b.objective_kind() != GuardObjective.KIND:
			continue
		if best == null or b.pos.distance_to(attacker.pos) < best.pos.distance_to(attacker.pos):
			best = b
	return best


## They came to an empty church: nothing to fight; they look it over and go, their errand there done.
func empty(b: Warband) -> void:
	decided = true
	b.set_objective(LeaveObjective.KIND)


## Whether two hostile parties that meet come to blows: a party going against the church fights only
## the church's holders on its way (it is not to be drawn off by everyone it passes). Only sides that
## quarrel there come to blows at all (FactionDb.will_quarrel: the bandits and a church side only at the
## church, that is while the bandits are on its grounds, the Host never with a church side).
func may_fall_out(a: Warband, b: Warband) -> bool:
	var outsider := b if a.faction in FactionDb.CHURCH_SIDES else a
	if not FactionDb.will_quarrel(a.faction, b.faction, at_church(outsider.pos)):
		return false
	for pair: Array in [[a, b], [b, a]]:
		var x: Warband = pair[0]
		var y: Warband = pair[1]
		if x.objective_kind() == AssaultObjective.KIND and y.faction != Standing.rival(x.faction):
			return false
	return true


## A fight is over: if it was between the two sides, the church is settled.
func after_fight(winner: Warband, foe_faction: String) -> void:
	if d.sandbox:
		return   # the arena has no church to settle: the winners go back to where they were called up
	if winner.faction in FactionDb.CHURCH_SIDES and foe_faction in FactionDb.CHURCH_SIDES and foe_faction != winner.faction:
		_settle(winner)


## One side's party is beaten at the church: both pull back, their objective there done (the winners
## strip what they can carry first). The power between them moves (ChurchWar, from the chronicle).
func _settle(winner: Warband) -> void:
	if decided:
		return
	decided = true
	d.chronicle.append({"kind": "clash", "winner": winner.faction})
	for b in d.bands:
		if b.is_gone() or not (b.faction in FactionDb.CHURCH_SIDES):
			continue
		if b == winner:
			b.after_strip = ""
			if b.faction == FactionDb.THE_ORDER:   # the Order strips the Sultan's dead, takes the church's goods, and goes
				b.after_strip = LootObjective.KIND
				b.want = "church"
		elif b.faction == winner.faction:
			if not b.engaged:
				b.set_objective(LeaveObjective.KIND)
		else:
			b.breaking = true
	d.say("%s have beaten %s at the church. Both sides are pulling back." % [Wording.sentence(FactionDb.called(winner.faction)), FactionDb.called(Standing.rival(winner.faction))], "info", "")


## Whether a place is at the church, near enough to quarrel over its goods (QUARREL_REACH past its zone).
func at_church(at: Vector2) -> bool:
	var g := ground()
	return not g.is_empty() and at.distance_to(g.pos) <= float(g.radius)


## The church's ground, out to QUARREL_REACH past its zone: what its holders keep to. {} with no church.
func ground() -> Dictionary:
	var church := MapDb.zone_in(d.raid.map, "church")
	return {} if church.is_empty() else {"pos": church.pos, "radius": float(church.get("radius", 8.0)) + QUARREL_REACH}
