class_name RaidDirector
extends RefCounted
## Controls the factions during a raid. Nobody simply stands where they were put: every party
## has an objective from its strategy, and the director gives it its next errand once a second.
##   - parties are rolled from the campaign's faction presence on the map
##   - a faction that answers for its dead sends its nearest party hunting a while after a kill
##   - looting parties compete with you for the containers
##   - more parties come in by the roads as the clock runs down, and some days a notable
##   - at dusk every party grows bolder
##   - hostile parties that meet far from any player fight it out; the winners strip the dead
## Each faction's own rules are a part of their own: the church (RaidChurch), the Duke's Host
## (RaidHost) and the bandit gangs (RaidGangs).
## The 3D scene gives parties bodies, reports where they are and whether they are fighting,
## and reads their orders (dest, speed, roles). Parties without bodies are moved here.

const STEP := 1.0
const ARRIVAL_FIRST := [80.0, 140.0]
const ARRIVAL_GAP := [110.0, 190.0]
const ARRIVALS_STOP := 100.0          # no new parties in the last 100 s
const ALARM_DELAY := [12.0, 26.0]
const INFIGHT_RANGE := 12.0
const INFIGHT_AFTER := 90.0           # nobody is at each other's throats in the first minutes
const INFIGHT_CHANCE := 0.25          # per second that two hostile parties stand close
const SPAWN_APART := 20.0             # hostile parties don't start on top of each other
const FAR_FROM_PLAYERS := 40.0
const ARRIVE_CLEAR := 45.0            # new parties come in by a way that is this far from players
const NOTABLE_CHANCE := 0.5
const LEADER_ESCAPES := 0.45       # a beaten party's boss or lieutenant gets away from an off-map fight
const HOLDING := 1.5               # how much harder men fight to hold their post
const GATE_INSIDE := 5.0           # metres inside a way out that a party holding it stands
const GATE_HOLD_RANGE := 9.0       # how near its post a party must be for the gate to be held
const GATE_CLEAR_OF_START := 30.0  # no party holds a gate this near the road you came in by

var raid: RaidState
var dice: Dice
var presence := {}
var party_size := 1
var spawnable: Array = []
var bands: Array[Warband] = []
var players: Array[Vector2] = []
var events: Array[Dictionary] = []
var new_bands: Array[Warband] = []
var lets_be: Array = []           # the sides that let you be this raid (Standing: friendly or sworn)
var sworn: Array = []             # the sides that come to your side in a fight
var hostile: Array = []           # the sides whose men set on you on sight
var church := RaidChurch.new(self)
var host := RaidHost.new(self)
var bandits := RaidGangs.new(self)
## What happened that the campaign remembers (Gangs, CampaignDirector, ChurchWar, HostNotice): who
## died and at whose hand, which parties got away, and what each part adds.
##   {"kind": "death", "faction", "who" (the dead man's band), "unit", "rank" and "name" (a leader),
##     "by" (Warband.who(), or "player", or ""), "share" (how much it weighs for the campaign: PartyScale)}
##   {"kind": "left", "faction", "who", "haul", "breaking"}
var chronicle: Array[Dictionary] = []
var _parts: Array[RaidPart] = [church, bandits, host]
var _acc := 0.0
var _next_arrival := 0.0
var _reinforce_at := -1.0           # a guest dropped in: when their reinforcements come (raid seconds)
var _alarm := {}
var _dusk_told := false
var _notable_at := -1.0
var _next_id := 1
var _next_band_no := 1
var _wants := {}                      # bandit band number -> what it came for


## presence: faction -> weight (CampaignDirector.presence_for_raid). spawnable: unit ids the 3D
## scene can build; empty means any (tests).
func _init(raid_state: RaidState, presence_weights: Dictionary, dice_in: Dice, party_n := 1, spawnable_units: Array = []) -> void:
	raid = raid_state
	presence = presence_weights
	dice = dice_in
	party_size = maxi(1, party_n)
	spawnable = spawnable_units
	_next_arrival = dice.range_f(ARRIVAL_FIRST[0], ARRIVAL_FIRST[1])
	if dice.chance(NOTABLE_CHANCE):
		_notable_at = raid.duration * dice.range_f(0.25, 0.6)


# ------------------------------------------------------------------ setting up

## The parties already on the map when you arrive: more on harder maps and for bigger parties.
func populate() -> void:
	for p in _parts:
		p.begin()
	var free_posts := dice.shuffled(post_points())
	var count := 3 + raid.tier   # a bigger party meets bigger parties, not more of them (PartyScale)
	if raid.event == "muster":
		count += 1
	for i in count:
		var b := _roll_band()
		if b == null:
			continue
		if b.objective_kind() == "guard" and b.post == Vector2.ZERO:
			if free_posts.is_empty():
				var strategy := "patrol_line" if b.faction != "bandits" else "scavenge"
				b.follow(strategy, StrategyBook.tactic_of(strategy), StrategyBook.objective_of(strategy))
			else:
				b.post = free_posts.pop_back()
		if b.objective_kind() == "gate":
			b.gate = free_gate(b)
			if b.gate != "":
				b.post = gate_post(b.gate)
		b.pos = b.post if b.objective_kind() in ["guard", "gate"] and b.post != Vector2.ZERO else _spawn_point(b)
		add(b)
	for p in _parts:
		p.setup()
	if raid.event == "fever":
		for b in bands:
			b.fever = true
		say("Camp fever is going round their camps: everyone you meet up here is weaker today.", "good", "")


## A patrol anchor clear of any hostile party, if one can be found in a few tries.
func _spawn_point(b: Warband) -> Vector2:
	var p := Vector2.ZERO
	for attempt in 8:
		p = clamp_to_map(dice.pick(patrol_points()) + Vector2(dice.range_f(-6, 6), dice.range_f(-6, 6)))
		var clear := true
		for o in bands:
			if FactionDb.are_hostile(b.faction, o.faction, b.band_no, o.band_no) and o.pos.distance_to(p) < SPAWN_APART:
				clear = false
		if clear:
			return p
	return p


## arriving: a party coming in by a road (never the Order, who keep their church).
func _roll_band(arriving := false) -> Warband:
	var factions := []
	var weights := []
	for f in presence:
		if arriving and f == "order":
			continue
		if f in FactionDb.CHURCH_SIDES and (church.holder != "" or f == "mamluks"):
			continue   # they come to the church, and only there (RaidChurch)
		if float(presence[f]) > 0.0 and not _templates(f).is_empty():
			factions.append(f)
			weights.append(float(presence[f]))
	var faction: Variant = dice.pick_weighted(factions, weights)
	if faction == null:
		return null
	return make_band(str(faction))


## A party of a faction, from one of its templates for this tier (it grows for a co-op party as it is
## added). Bandits come from the gangs unless a template is asked for. A church side keeps the church
## (RaidChurch.keep) unless it comes against it (assault).
func make_band(faction: String, template_id := "", assault := false) -> Warband:
	if faction == "bandits" and template_id == "" and bandits.has_gangs():
		return bandits.make_band()
	var templates := _templates(faction)
	if templates.is_empty():
		return null
	var t: Dictionary = {}
	for cand in templates:
		if cand.id == template_id:
			t = cand
	if t.is_empty():
		t = dice.pick_weighted(templates, templates.map(func(x: Dictionary) -> float: return x.weight))
	var b := Warband.of(faction, t.units)
	b.template = t.id
	b.aggression = int(FactionDb.FACTIONS[faction].aggression)
	var strategy := StrategyBook.choose(faction, b.units, dice)
	b.follow(strategy, StrategyBook.tactic_of(strategy), StrategyBook.objective_of(strategy))
	if faction == "bandits":
		b.band_no = _next_band_no
		_next_band_no += 1
	b.want = _want_for(b)
	if faction in FactionDb.CHURCH_SIDES and not assault and not church.keep(b):
		return null
	return b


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
	if raid.time_left() > ARRIVALS_STOP:
		_reinforce_at = raid.elapsed + dice.range_f(PartyScale.REINFORCE_AFTER.x, PartyScale.REINFORCE_AFTER.y)


func _templates(faction: String) -> Array:
	var out := []
	for t in FactionDb.FACTIONS.get(faction, {}).get("templates", []):
		if raid.tier < int(t.tiers[0]) or raid.tier > int(t.tiers[1]):
			continue
		if faction == "host" and not host.sends(t):
			continue
		if t.units.all(func(u: String) -> bool: return can_build(u)):
			out.append(t)
	return out


func can_build(unit: String) -> bool:
	return spawnable.is_empty() or unit in spawnable


## The first man of a party who is not an elite, to fill it out for each extra player.
func fodder_of(units: Array) -> String:
	for u in units:
		if not FactionDb.is_elite(u):
			return u
	return units[0]


## Every bandit band comes for one thing; parties of the same band share it.
func _want_for(b: Warband) -> String:
	var wants: Array = FactionDb.FACTIONS[b.faction].wants
	if wants.is_empty():
		return ""
	if b.band_no >= 0:
		if not _wants.has(b.band_no):
			_wants[b.band_no] = dice.pick(wants)
		return _wants[b.band_no]
	return str(dice.pick(wants))


# ------------------------------------------------------------------ running

func tick(dt: float, player_positions: Array[Vector2]) -> void:
	players = player_positions
	_acc += dt
	while _acc >= STEP:
		_acc -= STEP
		step()


func step() -> void:
	_run_alarm()
	_run_arrivals()
	for p in _parts:
		p.step()
	_run_dusk()
	_update_held()
	for b in bands:
		if b.is_gone():
			continue
		if b.breaking and b.objective_kind() != "leave":
			b.set_objective("leave")
		if not b.engaged:
			b.objective.step(b, self)
		if not b.bodily and b.has_dest and not b.engaged:
			b.pos = b.pos.move_toward(b.dest, b.speed * STEP)
	for p in _parts:
		p.after_moves()
	_run_infighting()


func _run_alarm() -> void:
	if _alarm.is_empty():
		return
	_alarm.t -= STEP
	if _alarm.t > 0.0:
		return
	var at: Vector2 = _alarm.at
	var faction: String = _alarm.faction
	_alarm = {}
	var best: Warband = null
	for b in bands:
		if b.is_gone() or b.faction != faction or b.engaged or b.objective_kind() == "guard" or b.boss_id != "":
			continue
		if best == null or b.pos.distance_to(at) < best.pos.distance_to(at):
			best = b
	if best == null:
		return
	best.set_objective("hunt")
	best.hunt_point = at
	best.aggression = 3
	say("A horn, short and angry: %s know one of theirs is down, and where." % FactionDb.called(faction), "threat", faction)


func _run_arrivals() -> void:
	if raid.time_left() < ARRIVALS_STOP:
		return
	if _reinforce_at >= 0.0 and raid.elapsed >= _reinforce_at:
		_reinforce_at = -1.0
		var more := _roll_band(true)
		if more:
			_arrive(more, "")
	_next_arrival -= STEP
	if _next_arrival <= 0.0:
		var progress := raid.elapsed / maxf(1.0, raid.duration)
		var live := bands.filter(func(x: Warband) -> bool: return not x.is_gone()).size()
		_next_arrival = dice.range_f(ARRIVAL_GAP[0], ARRIVAL_GAP[1]) * (1.0 - 0.25 * progress) * (1.6 if live > 9 else 1.0)
		var b := _roll_band(true)
		if b:
			_arrive(b, "")
	if _notable_at >= 0.0 and raid.elapsed >= _notable_at:
		_notable_at = -1.0
		_arrive_notable()


func _arrive(b: Warband, announcement: String) -> void:
	var way := quiet_way_in()
	if way.is_empty():
		return
	b.pos = way.pos
	if b.objective_kind() == "guard":
		b.follow("patrol_line", "line", "patrol")
	b.aggression = maxi(b.aggression, 2 if b.faction != "bandits" else 1)
	add(b)
	new_bands.append(b)
	if announcement == "":
		if bandits.hunts_you(b):
			announcement = "Voices near %s: %s are up here, and they are looking for you." % [Wording.mid(way.name), b.called()]
		elif b.objective_kind() == "loot":
			announcement = "Voices near %s: %s have come up, looking for %s%s." % [Wording.mid(way.name), b.called(), FactionDb.seeking(b.want), _making_for(b.want)]
		else:
			announcement = "A horn near %s: more of %s are coming in." % [Wording.mid(way.name), b.called()]
	say(announcement, "threat", b.faction)


## Where a party that came for this will go first, for the news: ", making for the smithy"; "" if
## this map has no such place.
func _making_for(want: String) -> String:
	for place: String in FactionDb.places_for(want):
		for c: RaidContainer in raid.containers.values():
			if c.place == place:
				return ", making for " + str(LootTables.PLACES[place].name)
	return ""


func _arrive_notable() -> void:
	var options := FactionDb.NOTABLES.filter(func(n: Dictionary) -> bool:
		return float(presence.get(n.faction, 0.0)) > 0.0 and can_build(n.unit))
	var n: Dictionary = dice.pick(options) if not options.is_empty() else {}
	if n.is_empty():
		return
	var b := Warband.of(n.faction, [n.unit] + n.with)
	b.title = n.name
	b.hp_mult = float(n.get("hp_mult", 1.0))
	b.aggression = 3
	b.follow("manhunt", "flank", "hunt")
	b.hunt_point = players[0] if not players.is_empty() else hub()
	b.band_no = _next_band_no if b.faction == "bandits" else -1
	_next_band_no += 1
	_arrive(b, n.say)


## A way in clear of every player: one of the map's starts or exits.
func quiet_way_in() -> Dictionary:
	var ways := []
	for list_name in ["starts", "exits"]:
		for e in raid.map.get(list_name, []):
			if not near_player(e.pos, ARRIVE_CLEAR):
				ways.append({"pos": e.pos, "name": e.name})
	return dice.pick(ways) if not ways.is_empty() else {}


func _run_dusk() -> void:
	if _dusk_told or not raid.is_dusk():
		return
	_dusk_told = true
	for b in bands:
		b.aggression = mini(3, b.aggression + 1)
	say("The light is going. Whatever is out here with you is growing bolder.", "threat", "")


func _run_infighting() -> void:
	if raid.elapsed < INFIGHT_AFTER:
		return
	for i in bands.size():
		var a := bands[i]
		if a.is_gone() or a.engaged or near_player(a.pos, FAR_FROM_PLAYERS):
			continue
		for j in range(i + 1, bands.size()):
			var b := bands[j]
			if b.is_gone() or b.engaged or not FactionDb.are_hostile(a.faction, b.faction, a.band_no, b.band_no):
				continue
			if not church.may_fall_out(a, b):
				continue
			var feud := bandits.feuding(a, b)
			if not feud and (a.in_hall or b.in_hall):
				continue   # nobody storms the hall but a gang with a grudge against whoever holds it
			if a.pos.distance_to(b.pos) > INFIGHT_RANGE * (2.5 if feud else 1.0) or near_player(b.pos, FAR_FROM_PLAYERS):
				continue
			if dice.chance(INFIGHT_CHANCE * (2.0 if feud else 1.0)):
				resolve_fight(a, b)


## A fight is over and this party won it: before anything else it strips the dead of both sides
## where they fell (StripObjective), then leaves the map with what it carries, or goes back to the
## post it holds. at: where the dead lie; since: when the fight began; spread: how far apart the two
## sides fought (the field it strips).
func after_fight(winner: Warband, at: Vector2, since: float, spread := 0.0, foe_faction := "") -> void:
	if winner == null or winner.is_gone() or winner.breaking:
		return
	winner.strip_at = at
	winner.strip_since = since
	winner.strip_field = maxf(StripObjective.FIELD, spread * 0.5 + 10.0)
	winner.after_strip = winner.objective_kind() if _holds_post(winner) else ""
	winner.has_dest = false
	winner.set_objective("strip")
	church.after_fight(winner, foe_faction)


func _holds_post(b: Warband) -> bool:
	return b.objective_kind() in ["guard", "gate"]


## Men holding a post (a hall, a gate) fight harder for it.
func _holding(b: Warband) -> float:
	return HOLDING if _holds_post(b) else 1.0


## Two parties fight it out away from the players: the stronger usually wins and is bloodied,
## and takes what the loser carried. A beaten party's boss or lieutenant usually gets away; men
## holding a post fight harder for it.
func resolve_fight(a: Warband, b: Warband) -> Warband:
	var sa := a.strength() * _holding(a) * FactionDb.drill(a.faction)
	var sb := b.strength() * _holding(b) * FactionDb.drill(b.faction)
	var winner := a if dice.chance(sa / maxf(0.01, sa + sb)) else b
	var loser := b if winner == a else a
	var cost := loser.strength() * 0.5
	for i in loser.units.size():
		if i == 0 and loser.leader_rank != "" and dice.chance(LEADER_ESCAPES):
			continue
		if loser.kill(i):
			_note_death(loser, i, winner.who())
	if loser.alive_count() > 0:
		loser.breaking = true   # the leader got away, and runs
	winner.loot.append_array(loser.loot)
	loser.loot.clear()
	for i in range(winner.units.size() - 1, -1, -1):
		if cost <= 0.0 or winner.alive_count() <= 1:
			break
		if winner.alive[i] and not FactionDb.is_elite(winner.units[i]):
			winner.kill(i)
			_note_death(winner, i, loser.who())
			cost -= float(FactionDb.UNITS[winner.units[i]].strength)
	say("Steel rings out in the distance: %s are fighting %s." % [a.called(), b.called()], "info", "")
	after_fight(winner, loser.pos, raid.elapsed - 1.0, winner.pos.distance_to(loser.pos), loser.faction)
	return winner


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
	_note_death(b, index, "player" if by_player else (killer.who() if killer else ""))
	for p in _parts:
		p.on_death(b, index, by_player, at)
	var was_elite := FactionDb.is_elite(b.units[index])
	if by_player and FactionDb.FACTIONS[b.faction].answers_alarm and _alarm.is_empty():
		_alarm = {"at": at, "faction": b.faction, "t": dice.range_f(ALARM_DELAY[0], ALARM_DELAY[1])}
	if b.alive_count() == 0:
		return
	if was_elite and not b.has_elite() and b.aggression < 3:
		if dice.chance(float(StrategyBook.TACTICS[b.tactic].break_chance) * b.morale):
			b.breaking = true
			b.engaged = false
			say("%s lose heart and run." % b.called(), "good", b.faction)
			return
	b.aggression = maxi(b.aggression, 2)


func _note_death(b: Warband, index: int, by: String) -> void:
	var named := b.rank_of(index) != "" or (index == 0 and b.title != "")
	chronicle.append({"kind": "death", "faction": b.faction, "who": b.who(), "unit": b.units[index], "rank": b.rank_of(index),
		"name": b.title if b.rank_of(index) != "" else "", "by": by, "share": PartyScale.death_share("named" if named else "", party_size)})


## A party walked off the map (LeaveObjective), with what it took.
func note_left(b: Warband) -> void:
	chronicle.append({"kind": "left", "faction": b.faction, "who": b.who(), "haul": b.haul, "breaking": b.breaking})


## The raid is over: each part leaves what the campaign should know in the chronicle.
func closing(exit_id: String, outcome: String) -> void:
	for p in _parts:
		p.closing(exit_id, outcome)


# ------------------------------------------------------------------ helpers for objectives

## A way out for a party to hold: the nearest one nobody else holds, never the road you came in by
## (you would walk into them). "" if there is none.
func free_gate(b: Warband) -> String:
	var taken := {}
	for o in bands:
		if o != b and not o.is_gone() and o.gate != "":
			taken[o.gate] = true
	var start_pos := Vector2.INF
	for s in raid.map.get("starts", []):
		if s.id == raid.start_id:
			start_pos = s.pos
	var best := ""
	var best_d := INF
	for e in raid.map.get("exits", []):
		if taken.has(e.id) or e.id == raid.start_id or (start_pos != Vector2.INF and e.pos.distance_to(start_pos) < GATE_CLEAR_OF_START):
			continue
		var dist: float = e.pos.distance_to(b.pos)
		if dist < best_d:
			best_d = dist
			best = e.id
	return best


## Where a party holding a gate stands: a few metres inside it.
func gate_post(exit_id: String) -> Vector2:
	for e in raid.map.get("exits", []):
		if e.id == exit_id:
			return clamp_to_map(e.pos + (hub() - e.pos).normalized() * GATE_INSIDE)
	return hub()


## Which ways out are held this second: by whom, for the exits' lights (RaidState.exit_state).
func _update_held() -> void:
	raid.held_exits = {}
	for b in bands:
		if not b.is_gone() and b.gate != "" and b.objective_kind() == "gate" and b.pos.distance_to(b.post) <= GATE_HOLD_RANGE:
			raid.held_exits[b.gate] = b.faction


func say(text: String, severity: String, faction: String) -> void:
	events.append({"text": Wording.sentence(text), "severity": severity, "faction": faction})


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


func near_player(at: Vector2, radius: float) -> bool:
	for p in players:
		if p.distance_to(at) <= radius:
			return true
	return false


func patrol_points() -> Array:
	return raid.map.anchors.patrol


func post_points() -> Array:
	return raid.map.anchors.posts


func hub() -> Vector2:
	return raid.map.anchors.hub


func nearest_way_out(from: Vector2) -> Vector2:
	var best := from
	var best_d := INF
	for list_name in ["exits", "starts"]:
		for e in raid.map.get(list_name, []):
			var dist := from.distance_to(e.pos)
			if dist < best_d:
				best_d = dist
				best = e.pos
	return best


func clamp_to_map(at: Vector2) -> Vector2:
	var half := float(raid.map.half_size) - 4.0
	return Vector2(clampf(at.x, -half, half), clampf(at.y, -half, half))


func live_bands() -> Array[Warband]:
	var out: Array[Warband] = []
	for b in bands:
		if not b.is_gone():
			out.append(b)
	return out
