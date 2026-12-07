class_name RaidDirector
extends RefCounted
## Controls the factions during a raid. Nobody simply stands where they were put: every party
## has an objective from its strategy, and the director gives it its next errand once a second.
##   - parties are rolled from the campaign's faction presence on the map (PartyRoller)
##   - looting parties compete with you for the containers
##   - the bandits' parties set out from their holds and the Duke's from his castle; a guest's
##     reinforcements come in by the roads (RaidArrivals)
##   - at dusk every party grows bolder
##   - hostile parties that meet fight it out on the map (Brawls); the winners strip the dead (FightAftermath)
## Each faction's own rules are a part of their own: the church (RaidChurch), the Duke's Host
## (RaidHost) and the bandit gangs (RaidGangs).
## The 3D scene gives parties bodies, reports where they are and whether they are fighting,
## and reads their orders (dest, speed, roles). Parties without bodies are moved here.

const STEP := 1.0
const WAYS_A_STEP := 1            # ways found over the walk grid in one step, for all the parties with no bodies together: a long one takes 5 to 13 ms, and five in a step was a frame of 40
const STUCK_AFTER := 12.0   # seconds a party may stand without headway toward its goal before it gives the goal up
const HEADWAY := 1.5        # metres it must cover for that to count as headway
const FAR_FROM_PLAYERS := 40.0
const MAP_EDGE_MARGIN := 4.0       # metres a party keeps inside the map's edge
const HEARS_FIGHT := 60.0          # metres off a prowling party hears a fight
const SEES_LIGHT := 40.0           # and sees a light carried after dusk
const NOISE_FRESH := 4.0           # seconds a noise is worth going to after it was last heard

var raid: RaidState
var dice: Dice
var presence := {}
var party_size := 1
var spawnable: Array = []
var bands: Array[Warband] = []
var players: Array[Vector2] = []
var _ways_found := 0             # ways found over the walk grid in this step (WAYS_A_STEP)
var nav: NavGrid = null          # the walk grid once the scene has drawn it: a party with no bodies keeps to it (Warband.walk_alone)
var events: Array[Dictionary] = []
var noises: Array[Dictionary] = []   # {"at", "what", "t"}: fights and lights heard or seen (hear)
var new_bands: Array[Warband] = []
var lets_be: Array = []           # the sides that let you be this raid (Standing: friendly or sworn)
var sworn: Array = []             # the sides that come to your side in a fight
var hostile: Array = []           # the sides whose men set on you on sight
var sandbox := false               # the arena (raid.tscn -- --arena): nobody comes but whom you call up (RaidSandbox)
var weigh_odds := true             # a gang's party weighs the odds before it fights (BanditNerve); the arena may turn it off
var church := RaidChurch.new(self)
var host := RaidHost.new(self)
var bandits := RaidGangs.new(self)
var roller := PartyRoller.new(self)
var arrivals := RaidArrivals.new(self)
var fights := FightAftermath.new(self)
var gates := RaidGates.new(self)
var record := RaidLog.new()      # what happened, for reading after the raid
var last_killer: Warband = null   # the party whose man struck down the last to fall (report_death), or null
## What happened that the campaign remembers (Gangs, CampaignDirector, ChurchWar, HostNotice): who
## died and at whose hand, which parties got away, and what each part adds.
##   {"kind": "death", "faction", "who" (the dead man's band), "unit", "rank" and "name" (a leader),
##     "by" (Warband.who(), or "player", or ""), "share" (how much it weighs for the campaign: PartyScale)}
##   {"kind": "left", "faction", "who", "haul", "breaking"}
var chronicle: Array[Dictionary] = []
var parts: Array[RaidPart] = [church, bandits, host]
var _acc := 0.0
var _dusk_told := false
var _next_id := 1


## presence: faction -> weight (CampaignDirector.presence_for_raid). spawnable: unit ids the 3D
## scene can build; empty means any (tests).
func _init(raid_state: RaidState, presence_weights: Dictionary, dice_in: Dice, party_n := 1, spawnable_units: Array = []) -> void:
	raid = raid_state
	presence = presence_weights
	dice = dice_in
	party_size = maxi(1, party_n)
	spawnable = spawnable_units
	arrivals.begin()


# ------------------------------------------------------------------ setting up

## The parties already on the map when you arrive: more on harder maps and for bigger parties.
func populate() -> void:
	roller.populate()


## A party of a faction, from one of its templates for this tier (PartyRoller).
func make_band(faction: String, template_id := "", assault := false) -> Warband:
	return roller.make_band(faction, template_id, assault)


## A party comes onto the map, whoever sent it: for a co-op party it takes its whole make-up again
## for each extra player (PartyScale).
func add(b: Warband) -> void:
	b.id = _next_id
	_next_id += 1
	PartyScale.trim(b)
	for u in PartyScale.extra_men(b.units, party_size):
		b.add_man(u)
	bands.append(b)


## A guest drops into the raid: parties that come from now on are sized for the bigger party, and a
## party of reinforcements comes in by a road shortly (PartyScale).
func party_joined() -> void:
	party_size += 1
	arrivals.expect_reinforcements()


func can_build(unit: String) -> bool:
	return spawnable.is_empty() or unit in spawnable


# ------------------------------------------------------------------ running

func tick(dt: float, player_positions: Array[Vector2]) -> void:
	players = player_positions
	_acc += dt
	while _acc >= STEP:
		_acc -= STEP
		step()


## Whether a party with no bodies may find its way over the walk grid in this step (WAYS_A_STEP):
## one that may not goes on by the way it has, and finds its own in a later step.
func _may_find_a_way() -> bool:
	_ways_found += 1
	return _ways_found <= WAYS_A_STEP


func step() -> void:
	_ways_found = 0
	for i in range(noises.size() - 1, -1, -1):
		if raid.elapsed - float(noises[i].t) > NOISE_FRESH:
			noises.remove_at(i)
	arrivals.step()
	for p in parts:
		p.step()
	_run_dusk()
	gates.update_held()
	for b in bands:
		if b.is_gone():
			continue
		if b.breaking and b.objective_kind() != LeaveObjective.KIND:
			b.set_objective(LeaveObjective.KIND)
		if b.is_going_round():
			b.detour_left -= STEP
			if b.engaged or b.arrived() or b.detour_left <= 0.0:
				b.detour_left = 0.0
				b.has_dest = false
		elif not b.engaged:
			b.objective.step(b, self)
			bandits.keep_out_of_the_hall(b)
		if not b.bodily and b.has_dest and not b.engaged:
			b.walk_alone(nav, STEP, raid.elapsed, _may_find_a_way)
		_watch_headway(b)
	for p in parts:
		p.after_moves()
	record.watch(raid.elapsed, bands)


## A party stuck on its way (a leader against a wall, a goal off the walkable ground) gives the goal
## up after STUCK_AFTER, so its errand picks another instead of it standing there all raid.
func _watch_headway(b: Warband) -> void:
	if b.engaged or not b.has_dest or b.arrived():
		b.stuck_for = 0.0
		b.headway_from = b.pos
		return
	if b.headway_from == Vector2.INF or b.pos.distance_to(b.headway_from) >= HEADWAY:
		if b.headway_from != Vector2.INF:
			b.gave_up = 0
		b.stuck_for = 0.0
		b.headway_from = b.pos
		return
	b.stuck_for += STEP
	if b.stuck_for >= STUCK_AFTER:
		record.note(raid.elapsed, "errand", "%s are stuck on their way and turn to something else" % RaidLog.name_of(b), b.id, b.pos)
		b.gave_up += 1
		b.give_up_goal()


func _run_dusk() -> void:
	if _dusk_told or not raid.is_dusk():
		return
	_dusk_told = true
	for b in bands:
		b.aggression = mini(Aggression.SAVAGE, b.aggression + 1)
	say("The light is going. Whatever is out here with you is growing bolder.", "threat", "")


## A way in clear of every player: one of the map's starts or exits.
func quiet_way_in() -> Dictionary:
	return arrivals.quiet_way_in()


## A fight is over and this party won it (FightAftermath).
func after_fight(winner: Warband, at: Vector2, since: float, spread := 0.0, foe_faction := "") -> void:
	fights.after_fight(winner, at, since, spread, foe_faction)


# ------------------------------------------------------------------ what the scene tells us

func band(band_id: int) -> Warband:
	for b in bands:
		if b.id == band_id:
			return b
	return null


func report_position(band_id: int, at: Vector2) -> void:
	var b := band(band_id)
	if b:
		b.pos = at


func report_engaged(band_id: int, engaged: bool) -> void:
	var b := band(band_id)
	if b:
		b.engaged = engaged
		if not engaged:
			b.has_dest = false


## A member died. Each part hears of it; a player's kill brings an alarm for factions that answer
## for their dead, and the fall of an elite may break the fodder's nerve. killer_band: the band whose
## man struck him down, if it was not a player (-1 if nobody knows).
func report_death(band_id: int, index: int, by_player: bool, at: Vector2, killer_band := -1) -> void:
	var b := band(band_id)
	if b == null or not b.kill(index):
		return
	var killer := band(killer_band)
	last_killer = killer
	note_death(b, index, "player" if by_player else (killer.who() if killer else ""))
	record.note(raid.elapsed, "death", "%s of %s falls to %s" % [FactionDb.unit_name(b.units[index]), RaidLog.name_of(b), "you" if by_player else (RaidLog.name_of(killer) if killer else "his wounds")], b.id, at)
	for p in parts:
		p.on_death(b, index, by_player, at)
	var was_elite := FactionDb.is_elite(b.units[index])
	if b.alive_count() == 0:
		return
	if was_elite and not b.has_elite() and b.aggression < Aggression.SAVAGE and b.faction != FactionDb.HOST:   # the Host's break by strength alone (RaidHost)
		if dice.chance(float(StrategyBook.TACTICS[b.tactic].break_chance) * b.morale):
			b.breaking = true
			b.engaged = false
			say("%s lose heart and run." % b.called(), "good", b.faction)
			return
	b.aggression = maxi(b.aggression, Aggression.BOLD)


## A man of a party is dead: the chronicle records whose hand struck him down.
func note_death(b: Warband, index: int, by: String) -> void:
	var named := b.rank_of(index) != "" or (index == 0 and b.title != "")
	chronicle.append({"kind": "death", "faction": b.faction, "who": b.who(), "unit": b.units[index], "rank": b.rank_of(index),
		"name": b.title if b.rank_of(index) != "" else "", "by": by, "share": PartyScale.death_share("named" if named else "", party_size)})


## A party walked off the map (LeaveObjective), with what it took.
func note_left(b: Warband) -> void:
	chronicle.append({"kind": "left", "faction": b.faction, "who": b.who(), "haul": b.haul, "breaking": b.breaking})
	bandits.on_left(b)


## The raid is over: each part leaves what the campaign should know in the chronicle.
func closing(exit_id: String, outcome: String) -> void:
	for p in parts:
		p.closing(exit_id, outcome)


# ------------------------------------------------------------------ helpers for objectives

## A way out for a party to hold: the nearest one nobody else holds (RaidGates). "" if there is none.
func free_gate(b: Warband) -> String:
	return gates.free_gate(b)


## Where a party holding a gate stands: a few metres inside it.
func gate_post(exit_id: String) -> Vector2:
	return gates.gate_post(exit_id)


## The ground a party holds, which its men leave to go and look at nothing (a fight heard, a body
## seen): the ground it keeps to (Warband.ground: the lord's hall, a band's hold, the castle), the
## church for the side holding it, the place a party of the Host holds (the user, 2026-12-03). {} for
## a party holding nothing. {"pos", "radius"}.
func ground_kept(b: Warband) -> Dictionary:
	if not b.ground.is_empty():
		return b.ground
	var holding := b.objective_kind() == GuardObjective.KIND or (b.objective_kind() == StripObjective.KIND and b.after_strip == GuardObjective.KIND)
	if not holding:
		return {}
	if b.faction in FactionDb.CHURCH_SIDES:
		return church.ground()
	if b.faction == FactionDb.HOST:
		return {"pos": b.post, "radius": RaidHost.HOLD_REACH}
	return {}


func say(text: String, severity: String, faction: String) -> void:
	events.append({"text": Wording.sentence(text), "severity": severity, "faction": faction})
	record.note(raid.elapsed, "told", Wording.sentence(text))


## What a man of a party says aloud, for whoever is near to hear (the HUD shows it): who, and
## his words.
func speak(who: String, line: String, faction: String) -> void:
	events.append({"text": "%s: \"%s\"" % [who, line], "severity": "info", "faction": faction, "who": who, "line": line})


func drain_events() -> Array[Dictionary]:
	var out := events.duplicate()
	events.clear()
	return out


func drain_new_bands() -> Array[Warband]:
	var out := new_bands.duplicate()
	new_bands.clear()
	return out


## Something a prowling party hears or sees from afar (ProwlObjective): a fight ("fight"), or a light
## carried in the dark ("light"). The scene tells it each time it is still going on. side: the side of a
## party in the fight ("": you, or a light).
func hear(at: Vector2, what: String, side := "") -> void:
	noises.append({"at": at, "what": what, "t": raid.elapsed, "side": side})


## The nearest fresh noise a party at `at` would go to, or Vector2.INF: a fight within HEARS_FIGHT, a
## light within SEES_LIGHT once the light is going. side: the listener's; a fight between sides it would
## not fall out with (FactionDb.will_quarrel: the church's two, to anyone else) does not draw it.
func noise_near(at: Vector2, side := "") -> Vector2:
	var best := Vector2.INF
	for n: Dictionary in noises:
		if raid.elapsed - float(n.t) > NOISE_FRESH:
			continue
		if side != "" and str(n.get("side", "")) != "" and not FactionDb.will_quarrel(side, str(n.side)):
			continue
		if n.what == "light" and not raid.is_dusk():
			continue
		var reach := HEARS_FIGHT if n.what == "fight" else SEES_LIGHT
		var p: Vector2 = n.at
		if p.distance_to(at) <= reach and (best == Vector2.INF or p.distance_to(at) < best.distance_to(at)):
			best = p
	return best


func near_player(at: Vector2, radius: float) -> bool:
	for p in players:
		if p.distance_to(at) <= radius:
			return true
	return false


func patrol_points() -> Array:
	return raid.map.anchors.patrol


## Where this party may walk its rounds: the Host keeps clear of the bandit lord in his hall
## (RaidGangs.LORD_CLEAR), so the raid opens with them apart; another gang's party keeps out of his
## hall (RaidGangs.may_go).
func patrol_points_for(b: Warband) -> Array:
	var all := patrol_points()
	var clear := all
	if b.faction == FactionDb.HOST:
		clear = all.filter(func(p: Vector2) -> bool: return bandits.clear_of_lord(p))
	else:
		clear = all.filter(func(p: Vector2) -> bool: return bandits.may_go(b, p))
	return clear if not clear.is_empty() else all


func post_points() -> Array:
	return raid.map.anchors.posts


func hub() -> Vector2:
	return raid.map.anchors.hub


## Where a party goes when it leaves: home (Warband.home: its hold's way in, the castle's ward), or
## for one that came in by a road, the nearest road off the map (RaidArrivals.roads_in).
func way_home(b: Warband) -> Vector2:
	if b.home != Vector2.INF:
		return b.home
	var best := b.pos
	var best_d := INF
	for e: Dictionary in arrivals.roads_in():
		var dist: float = b.pos.distance_to(e.pos)
		if dist < best_d:
			best_d = dist
			best = e.pos
	return best


func clamp_to_map(at: Vector2) -> Vector2:
	var half := float(raid.map.half_size)
	var ground: Rect2 = (raid.map.get("bounds", Rect2(-half, -half, half * 2.0, half * 2.0)) as Rect2).grow(-MAP_EDGE_MARGIN)
	return at.clamp(ground.position, ground.end)


func live_bands() -> Array[Warband]:
	var out: Array[Warband] = []
	for b in bands:
		if not b.is_gone():
			out.append(b)
	return out
