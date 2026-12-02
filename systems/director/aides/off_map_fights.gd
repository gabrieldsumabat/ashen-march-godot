class_name OffMapFights
extends DirectorAide
## Hostile parties that meet far from any player fight it out on paper; the winner strips the dead.

const RANGE := 12.0
const AFTER := 90.0                   # nobody is at each other's throats in the first minutes
const CHANCE := 0.25                  # per second that two hostile parties stand close
const FEUD_RANGE_FACTOR := 2.5        # a gang with a grudge starts the fight from further off
const FEUD_CHANCE_FACTOR := 2.0
const LEADER_ESCAPES := 0.45          # a beaten party's boss or lieutenant gets away
const HOLDING := 1.5                  # how much harder men fight to hold their post
const LOSER_COST := 0.5               # of the loser's strength, what the winner pays in men
const FIELD_PADDING := 10.0           # metres added to half the spread when the winner strips the field


func step() -> void:
	if d.raid.elapsed < AFTER:
		return
	for i in d.bands.size():
		var a := d.bands[i]
		if a.is_gone() or a.engaged or d.near_player(a.pos, RaidDirector.FAR_FROM_PLAYERS):
			continue
		for j in range(i + 1, d.bands.size()):
			var b := d.bands[j]
			if b.is_gone() or b.engaged or not FactionDb.are_hostile(a.faction, b.faction, a.band_no, b.band_no):
				continue
			if not d.church.may_fall_out(a, b):
				continue
			var feud := d.bandits.feuding(a, b)
			if not feud and (a.in_hall or b.in_hall):
				continue   # nobody storms the hall but a gang with a grudge against whoever holds it
			if a.pos.distance_to(b.pos) > RANGE * (FEUD_RANGE_FACTOR if feud else 1.0) or d.near_player(b.pos, RaidDirector.FAR_FROM_PLAYERS):
				continue
			if d.dice.chance(CHANCE * (FEUD_CHANCE_FACTOR if feud else 1.0)):
				resolve(a, b)


## A fight is over and this party won it: before anything else it strips the dead of both sides
## where they fell (StripObjective), then leaves the map with what it carries, or goes back to the
## post it holds. at: where the dead lie; since: when the fight began; spread: how far apart the two
## sides fought (the field it strips).
func after_fight(winner: Warband, at: Vector2, since: float, spread := 0.0, foe_faction := "") -> void:
	if winner == null or winner.is_gone() or winner.breaking:
		return
	winner.strip_at = at
	winner.strip_since = since
	winner.strip_field = maxf(StripObjective.FIELD, spread * 0.5 + FIELD_PADDING)
	winner.after_strip = winner.objective_kind() if _holds_post(winner) else ""
	winner.has_dest = false
	winner.set_objective(StripObjective.KIND)
	d.church.after_fight(winner, foe_faction)


## Two parties fight it out away from the players: the stronger usually wins and is bloodied,
## and takes what the loser carried. A beaten party's boss or lieutenant usually gets away; men
## holding a post fight harder for it.
func resolve(a: Warband, b: Warband) -> Warband:
	var sa := a.strength() * _holding(a) * FactionDb.drill(a.faction)
	var sb := b.strength() * _holding(b) * FactionDb.drill(b.faction)
	var winner := a if d.dice.chance(sa / maxf(0.01, sa + sb)) else b
	var loser := b if winner == a else a
	var cost := loser.strength() * LOSER_COST
	for i in loser.units.size():
		if i == 0 and loser.leader_rank != "" and d.dice.chance(LEADER_ESCAPES):
			continue
		if loser.kill(i):
			d.note_death(loser, i, winner.who())
	if loser.alive_count() > 0:
		loser.breaking = true   # the leader got away, and runs
	winner.loot.append_array(loser.loot)
	loser.loot.clear()
	for i in range(winner.units.size() - 1, -1, -1):
		if cost <= 0.0 or winner.alive_count() <= 1:
			break
		if winner.alive[i] and not FactionDb.is_elite(winner.units[i]):
			winner.kill(i)
			d.note_death(winner, i, loser.who())
			cost -= float(FactionDb.UNITS[winner.units[i]].strength)
	d.say("Steel rings out in the distance: %s are fighting %s." % [a.called(), b.called()], "info", "")
	after_fight(winner, loser.pos, d.raid.elapsed - 1.0, winner.pos.distance_to(loser.pos), loser.faction)
	return winner


func _holds_post(b: Warband) -> bool:
	return b.objective_kind() in [GuardObjective.KIND, HoldGateObjective.KIND]


## Men holding a post (a hall, a gate) fight harder for it.
func _holding(b: Warband) -> float:
	return HOLDING if _holds_post(b) else 1.0
