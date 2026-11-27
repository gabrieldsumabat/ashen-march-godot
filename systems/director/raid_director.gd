class_name RaidDirector
extends RefCounted
## Controls the factions during a raid. Nobody simply stands where they were put: every party
## has an objective from its strategy, and the director gives it its next errand once a second.
##   - parties are rolled from the campaign's faction presence on the map
##   - the Host and the Order answer for their dead: a while after a kill, the nearest of their
##     parties comes hunting from where it happened
##   - looting parties compete with you for the containers
##   - more parties come in by the roads as the clock runs down, and some days a notable
##   - at dusk every party grows bolder
##   - hostile parties that meet far from any player fight it out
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
const LEADER_COMES := Vector2(20.0, 60.0)   # seconds after a gang's loss before its next leader comes in
const GRUDGE_HUNTS := 0.5          # a party of a gang that wants you dead comes looking for you
const FEUD_SEEK := 90.0            # metres a party seeks out a gang it has a grudge against
const LEADER_ESCAPES := 0.45       # a beaten party's boss or lieutenant gets away from an off-map fight
const HOLDING := 1.5               # how much harder men fight to hold their post
const PACK_BREAKS := 2             # wolves dead before the rest of the pack runs
const SMELL := 80.0                # metres a pack smells a fresh body from
const FRESH := 150.0               # seconds a body stays fresh to a wolf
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
var _acc := 0.0
var _next_arrival := 0.0
var _alarm := {}
var _dusk_told := false
var _notable_at := -1.0
var _next_id := 1
var _next_band_no := 1
var _wants := {}                      # bandit band number -> what it came for
var gangs: Gangs = null               # the campaign's bandit gangs (Gangs)
var _named := {}                      # bosses and lieutenants on the map this raid
var _feuds_told := {}
var _church_posts := 0
var church_holder := ""           # who holds the church this raid ("order", "mamluks"); "" the old way (ChurchWar)
var church_decided := false       # its clash is over for this raid: both sides have pulled back
var _assault_at := -1.0           # when the other side comes against the church
var lets_be: Array = []           # the sides that let you be this raid (Standing: friendly or sworn)
var sworn: Array = []             # the sides that come to your side in a fight
var hostile: Array = []           # the sides whose men set on you on sight
var notice: HostNotice = null     # how well the Duke's Host knows you (CampaignDirector); null: not at all
var witness_share := 1.0          # Ghost: those who saw you count for this share of witnesses
var last_known := Vector2.INF     # where the Host last knew you were (its horns and runners)
var _runners: Array[Dictionary] = []   # {"band": id, "at": Vector2, "t": seconds}: word on its way
var gang_step := {}               # gang id -> its next leader to come this raid: "lieutenant", "boss", "spent"
var _leaders_due: Array[Dictionary] = []   # {"gang": id, "rank", "name", "at": raid seconds, "where": Vector2}
var trail: Array[Dictionary] = []      # {"at": Vector2, "t": raid seconds}: where you have been (its hounds follow it)
var bleeding := false                 # you bleed: your trail lasts longer (the raid sets it)
var _trail_t := 0.0
var _hunt_at := -1.0                  # when its hunting party comes in after you
var _captain_at := -1.0               # when its captain comes for you
var eaten := {}                        # bodies the wolves have fed on (FeedObjective)
var _feeding_told := {}
## What happened that the campaign remembers (Gangs, CampaignDirector): who died and at whose
## hand, and which parties got away.
##   {"kind": "death", "faction", "who" (the dead man's band), "unit", "rank" and "name" (a leader),
##     "by" (Warband.who(), or "player", or "")}
##   {"kind": "left", "faction", "who", "haul", "breaking"}
var chronicle: Array[Dictionary] = []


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
## Without the campaign's gangs (tests, the arena) the director makes a fresh set.
func populate() -> void:
	if gangs == null:
		gangs = Gangs.fresh(dice.fork("gangs"))
	var boss: Dictionary = raid.map.get("boss", {})
	if not boss.is_empty():
		_add_hall_band(boss.pos)
	var free_posts := dice.shuffled(post_points())
	var count := 3 + raid.tier + (party_size - 1)
	if raid.event == "muster":
		count += 1
	for i in count:
		var b := _roll_band()
		if b == null:
			continue
		if b.objective_kind() == "guard" and b.post == Vector2.ZERO:
			if free_posts.is_empty():
				b.strategy = "patrol_line" if b.faction != "bandits" else "scavenge"
				b.set_objective(StrategyBook.objective_of(b.strategy))
				b.tactic = StrategyBook.tactic_of(b.strategy)
			else:
				b.post = free_posts.pop_back()
		if b.objective_kind() == "gate":
			b.gate = free_gate(b)
			if b.gate != "":
				b.post = gate_post(b.gate)
		if b.faction == "beasts":
			b.pos = _den()
		else:
			b.pos = b.post if b.objective_kind() in ["guard", "gate"] and b.post != Vector2.ZERO else _spawn_point(b)
		_add(b)
	if church_holder != "":
		_hold_church()
	if notice:
		_watch_ways_out()
		if notice.hunts():
			_hunt_at = raid.duration * dice.range_f(HUNT_AT.x, HUNT_AT.y)
		if notice.captain_comes():
			_captain_at = raid.duration * dice.range_f(CAPTAIN_AT.x, CAPTAIN_AT.y)
	if raid.event == "wolves":
		for i in 2:
			var pack := make_band("beasts")
			if pack:
				pack.pos = _den()
				_add(pack)
	if raid.event == "hunt":
		_send_hunting_party()
	if raid.event == "fever":
		for b in bands:
			b.fever = true
		say("Camp fever is going round their camps: everyone you meet up here is weaker today.", "good", "")


## Where a pack starts: one of the map's dens in the woods, or anywhere if it has none.
func _den() -> Vector2:
	var dens: Array = raid.map.get("dens", [])
	if dens.is_empty():
		return clamp_to_map(dice.pick(patrol_points()))
	return clamp_to_map(dice.pick(dens).pos + Vector2(dice.range_f(-3, 3), dice.range_f(-3, 3)))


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
		if f in FactionDb.CHURCH_SIDES and (church_holder != "" or f == "mamluks"):
			continue   # they come to the church, and only there (_hold_church, _send_assault)
		if float(presence[f]) > 0.0 and not _templates(f).is_empty():
			factions.append(f)
			weights.append(float(presence[f]))
	var faction: Variant = dice.pick_weighted(factions, weights)
	if faction == null:
		return null
	return make_band(str(faction))


## A party of a faction, from one of its templates for this tier; extra fodder for each extra
## player in the party. Bandits come from the gangs unless a template is asked for.
func make_band(faction: String, template_id := "", assault := false) -> Warband:
	if faction == "bandits" and template_id == "" and gangs and not gangs.list.is_empty():
		return make_gang_band(_pick_gang())
	var templates := _templates(faction)
	if templates.is_empty():
		return null
	var t: Dictionary = {}
	for cand in templates:
		if cand.id == template_id:
			t = cand
	if t.is_empty():
		t = dice.pick_weighted(templates, templates.map(func(x: Dictionary) -> float: return x.weight))
	var b := Warband.new()
	b.faction = faction
	b.template = t.id
	for u in t.units:
		b.units.append(u)
	var extra_unit := _fodder_of(t.units)
	for i in party_size - 1:
		b.units.append(extra_unit)
	for u in b.units:
		b.alive.append(true)
	b.aggression = int(FactionDb.FACTIONS[faction].aggression)
	b.strategy = StrategyBook.choose(faction, b.units, dice)
	b.tactic = StrategyBook.tactic_of(b.strategy)
	b.set_objective(StrategyBook.objective_of(b.strategy))
	if faction == "bandits":
		b.band_no = _next_band_no
		_next_band_no += 1
	b.want = _want_for(b)
	if faction in FactionDb.CHURCH_SIDES and not assault and not _keep_church(b):
		return null
	return b


## Whoever holds the hall (the map's boss post) sits there with his guard: Black Tom while he
## lives, then the boss of whichever gang holds it.
## The Order keeps the church and nothing else: a post by it, a line, and they never run. False if
## the map has no church.
func _keep_church(b: Warband) -> bool:
	var church := {}
	for z in raid.map.get("zones", []):
		if z.id == "church":
			church = z
	if church.is_empty():
		return false
	var a := _church_posts * 2.4
	_church_posts += 1
	b.post = clamp_to_map(church.pos + Vector2(cos(a), sin(a)) * float(church.get("radius", 8.0)) * 0.55)
	var ground := MapDb.layout(raid.map_id)
	if ground:
		b.post = ground.nearest_walkable(b.post)   # never inside the church's walls
	b.strategy = "hold_post"
	b.tactic = "harry" if b.faction == "mamluks" else "line"
	b.set_objective("guard")
	b.morale = 0.0
	return true


func _add_hall_band(at: Vector2) -> void:
	var g := gangs.hall_holder()
	if g == null:
		return
	var b: Warband = null
	if g.boss == Gangs.BLACK_TOM:
		b = _boss_band("black_tom")
	elif _can_build(Gang.BOSS_UNIT):
		b = Warband.new()
		b.faction = "bandits"
		b.boss_id = g.who()
		b.units.append(Gang.BOSS_UNIT)
		for u in g.party_units(dice):
			if _can_build(u):
				b.units.append(u)
		for u in b.units:
			b.alive.append(true)
	if b == null:
		return
	_join_gang(b, g)
	b.title = g.boss
	b.leader_rank = "boss"
	b.in_hall = true
	_named[g.boss] = true
	b.aggression = 3
	b.strategy = "hold_post"
	b.tactic = "line"
	b.set_objective("guard")
	b.post = at
	b.pos = at
	b.want = "silver"
	_add(b)


## One of the Order killed by you: the brothers at the church close ranks and fight on sight.
func _close_ranks() -> void:
	var told := false
	for o in bands:
		if o.faction == "order" and not o.is_gone() and o.aggression < 2:
			o.aggression = 2
			if not told:
				told = true
				say("A bell at the church: the brothers of the White Hart close ranks.", "threat", "order")


## A boss from FactionDb.BOSSES with his guard, or null if his body can't be built.
func _boss_band(boss_id: String) -> Warband:
	var def: Dictionary = FactionDb.BOSSES.get(boss_id, {})
	if def.is_empty() or not _can_build(def.unit):
		return null
	var b := Warband.new()
	b.faction = def.faction
	b.boss_id = boss_id
	b.units.append(def.unit)
	for u in def.guard:
		if _can_build(u):
			b.units.append(u)
	for u in b.units:
		b.alive.append(true)
	return b


func _pick_gang() -> Gang:
	var list := gangs.list
	return dice.pick_weighted(list, list.map(func(g: Gang) -> float: return 1.0 + g.renown))


## A party of a gang: men from its roster (more and better as it grows), its style's way of
## fighting and what it comes for; now and then led by its boss or a lieutenant; bold, and some
## of its parties out looking for you, if it holds a grudge against you.
func make_gang_band(g: Gang) -> Warband:
	var s := GangStyles.style(g.style)
	var b := Warband.new()
	b.faction = "bandits"
	for u in g.scout_units(dice):
		if _can_build(u):
			b.units.append(u)
	if b.units.is_empty():
		return null
	var extra := _fodder_of(b.units)
	for i in party_size - 1:
		b.units.append(extra)
	for u in b.units:
		b.alive.append(true)
	_join_gang(b, g)
	b.aggression = int(s.aggression)
	var strategies: Array = s.strategies
	b.strategy = str(dice.pick_weighted(strategies.map(func(x: Array) -> String: return x[0]), strategies.map(func(x: Array) -> float: return float(x[1]))))
	if g.has_grudge("player") and dice.chance(GRUDGE_HUNTS):
		b.strategy = "manhunt"
		b.hunt_point = players[0] if not players.is_empty() else hub()
	b.tactic = StrategyBook.tactic_of(b.strategy)
	b.set_objective(StrategyBook.objective_of(b.strategy))
	b.want = str(dice.pick(s.wants))
	if g.has_grudge("player"):
		b.aggression = 3
	return b


func _join_gang(b: Warband, g: Gang) -> void:
	b.gang_id = g.id
	b.band_no = g.id
	b.gang_name = g.called()
	b.style = g.style
	b.morale = float(GangStyles.style(g.style).morale)



func _send_hunting_party() -> void:
	var b := make_band("host")
	if b == null:
		return
	b.strategy = "manhunt"
	b.tactic = "flank"
	b.set_objective("hunt")
	var far := patrol_points()
	b.pos = far[0]
	b.hunt_point = far[far.size() - 1]
	_add(b)
	say("A hunting party of the Duke's Host is sweeping the village from end to end.", "threat", "host")


func _add(b: Warband) -> void:
	b.id = _next_id
	_next_id += 1
	bands.append(b)


func _templates(faction: String) -> Array:
	var out := []
	for t in FactionDb.FACTIONS.get(faction, {}).get("templates", []):
		var from_tier := 1 if faction == "host" and notice and notice.at_least("armed") else int(t.tiers[0])   # it sends its heavier parties against you
		if raid.tier < from_tier or raid.tier > int(t.tiers[1]):
			continue
		if t.units.all(func(u: String) -> bool: return _can_build(u)):
			out.append(t)
	return out


func _can_build(unit: String) -> bool:
	return spawnable.is_empty() or unit in spawnable


func _fodder_of(units: Array) -> String:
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
	_run_church()
	_run_gang_leaders()
	_run_runners()
	_run_hunters()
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
	_run_feuds()
	_run_feeding()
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
	var way := _quiet_way_in()
	if way.is_empty():
		return
	b.pos = way.pos
	if b.objective_kind() == "guard":
		b.strategy = "patrol_line"
		b.tactic = "line"
		b.set_objective("patrol")
	b.aggression = maxi(b.aggression, 2 if b.faction != "bandits" else 1)
	_add(b)
	new_bands.append(b)
	if announcement == "":
		var g := gangs.gang(b.gang_id) if gangs and b.gang_id >= 0 else null
		if g and g.has_grudge("player"):
			announcement = "Voices near %s: %s are up here, and they are looking for you." % [Wording.mid(way.name), b.called()]
		elif b.objective_kind() == "loot":
			announcement = "Voices near %s: %s have come up, looking for %s." % [Wording.mid(way.name), b.called(), FactionDb.seeking(b.want)]
		else:
			announcement = "A horn near %s: more of %s are coming in." % [Wording.mid(way.name), b.called()]
	say(announcement, "threat", b.faction)


func _arrive_notable() -> void:
	var options := FactionDb.NOTABLES.filter(func(n: Dictionary) -> bool:
		return float(presence.get(n.faction, 0.0)) > 0.0 and _can_build(n.unit))
	var n: Dictionary = dice.pick(options) if not options.is_empty() else {}
	if n.is_empty():
		return
	var b := Warband.new()
	b.faction = n.faction
	b.title = n.name
	b.hp_mult = float(n.get("hp_mult", 1.0))
	b.boss_id = ""
	b.units.append(n.unit)
	for u in n.with:
		b.units.append(u)
	for u in b.units:
		b.alive.append(true)
	b.aggression = 3
	b.strategy = "manhunt"
	b.tactic = "flank"
	b.set_objective("hunt")
	b.hunt_point = players[0] if not players.is_empty() else hub()
	b.band_no = _next_band_no if b.faction == "bandits" else -1
	_next_band_no += 1
	_arrive(b, n.say)


func _quiet_way_in() -> Dictionary:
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


## Parties of a gang with a grudge against a gang that is here go after it, and say so once.
func _run_feuds() -> void:
	if raid.elapsed < INFIGHT_AFTER or gangs == null:
		return
	for b in bands:
		if b.is_gone() or b.engaged or b.breaking or b.gang_id < 0 or b.objective_kind() in ["leave", "feud"] or _holds_hall(b):
			continue
		var rival := nearest_rival(b)
		if rival == null:
			continue
		b.set_objective("feud")
		var key := "%d:%d" % [b.gang_id, rival.gang_id]
		if not _feuds_told.has(key):
			_feuds_told[key] = true
			say("%s have caught wind of %s: there is bad blood between them." % [b.called(), rival.called()], "info", "")


## Prowling packs that smell a fresh body go to feed on it (FeedObjective).
func _run_feeding() -> void:
	for b in bands:
		if b.is_gone() or b.faction != "beasts" or b.engaged or b.breaking or b.objective_kind() != "prowl":
			continue
		var body := _fresh_body(b.pos)
		if body == null:
			continue
		b.feeding = body.id
		b.hunt_point = body.pos
		b.aggression = 1
		b.set_objective("feed")
		if near_player(body.pos, 60.0) and not _feeding_told.has(b.id):
			_feeding_told[b.id] = true
			say("%s have found the dead, and are feeding." % b.called(), "info", b.faction)


## The nearest body that fell lately and the wolves have not had, within SMELL (never a wolf's).
func _fresh_body(at: Vector2) -> RaidContainer:
	var best: RaidContainer = null
	for c: RaidContainer in raid.containers.values():
		if c.kind != "body" or eaten.has(c.id) or raid.elapsed - c.born > FRESH or c.label.begins_with(FactionDb.unit_name("wolf")):
			continue
		if c.pos.distance_to(at) <= SMELL and (best == null or c.pos.distance_to(at) < best.pos.distance_to(at)):
			best = c
	return best


## The nearest party of a gang this party's gang holds a grudge against, within FEUD_SEEK.
func nearest_rival(b: Warband) -> Warband:
	var g := gangs.gang(b.gang_id) if gangs and b.gang_id >= 0 else null
	if g == null or g.grudges.is_empty():
		return null
	var best: Warband = null
	for o in bands:
		if o.is_gone() or o == b or not g.has_grudge(o.who()):
			continue
		if o.pos.distance_to(b.pos) <= FEUD_SEEK and (best == null or o.pos.distance_to(b.pos) < best.pos.distance_to(b.pos)):
			best = o
	return best


## The party that holds the hall (a gang's boss at the map's boss post).
func _holds_hall(b: Warband) -> bool:
	return b.in_hall


## Two parties whose gangs have a grudge between them, either way.
func feuding(a: Warband, b: Warband) -> bool:
	if gangs == null:
		return false
	var ga := gangs.gang(a.gang_id) if a.gang_id >= 0 else null
	var gb := gangs.gang(b.gang_id) if b.gang_id >= 0 else null
	return (ga != null and ga.has_grudge(b.who())) or (gb != null and gb.has_grudge(a.who()))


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
			if not may_fall_out(a, b):
				continue
			var feud := feuding(a, b)
			if not feud and (_holds_hall(a) or _holds_hall(b)):
				continue   # nobody storms the hall but a gang with a grudge against whoever holds it
			if a.pos.distance_to(b.pos) > INFIGHT_RANGE * (2.5 if feud else 1.0) or near_player(b.pos, FAR_FROM_PLAYERS):
				continue
			if dice.chance(INFIGHT_CHANCE * (2.0 if feud else 1.0)):
				resolve_fight(a, b)


## Two parties fight it out away from the players: the stronger usually wins and is bloodied,
## and takes what the loser carried. A beaten party's boss or lieutenant usually gets away; men holding a
## post fight harder for it.
## A fight is over and this party won it: before anything else it strips the dead of both sides
## where they fell (StripObjective), then leaves the map with what it carries, or goes back to the
## post it holds. at: where the dead lie; since: when the fight began; spread: how far apart the two
## sides fought (the field it strips). Beasts feed instead.
func after_fight(winner: Warband, at: Vector2, since: float, spread := 0.0, foe_faction := "") -> void:
	if winner == null or winner.is_gone() or winner.breaking or winner.faction == "beasts":
		return
	winner.strip_at = at
	winner.strip_since = since
	winner.strip_field = maxf(StripObjective.FIELD, spread * 0.5 + 10.0)
	winner.after_strip = winner.objective_kind() if _holds_post(winner) else ""
	winner.has_dest = false
	winner.set_objective("strip")
	if winner.faction in FactionDb.CHURCH_SIDES and foe_faction in FactionDb.CHURCH_SIDES and foe_faction != winner.faction:
		_settle_church(winner)


func _holds_post(b: Warband) -> bool:
	return b.objective_kind() in ["guard", "gate"]

## Men holding a post (a hall, a gate) fight harder for it.
func _holding(b: Warband) -> float:
	return HOLDING if b.objective_kind() in ["guard", "gate"] else 1.0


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


## A member died. A player's kill brings an alarm for factions that answer for their dead, and
## the fall of an elite may break the fodder's nerve. killer_band: the band whose man struck him
## down, if it was not a player (-1 if nobody knows).
func report_death(band_id: int, index: int, by_player: bool, at: Vector2, killer_band := -1) -> void:
	var b := band(band_id)
	if b == null or not b.kill(index):
		return
	var killer := band(killer_band)
	_note_death(b, index, "player" if by_player else (killer.who() if killer else ""))
	if b.gang_id >= 0:
		_gang_loss(b, index, at)
	if b.rank_of(index) == "captain":
		say("%s is down." % b.title if not by_player else "%s is dead at your hand. The Host will hear of it." % b.title, "good", "host")
	var was_elite := FactionDb.is_elite(b.units[index])
	if by_player and FactionDb.FACTIONS[b.faction].answers_alarm and _alarm.is_empty():
		_alarm = {"at": at, "faction": b.faction, "t": dice.range_f(ALARM_DELAY[0], ALARM_DELAY[1])}
	if by_player and b.faction == "order":
		_close_ranks()
	if b.alive_count() == 0:
		return
	if b.faction == "beasts" and (b.units.size() - b.alive_count() >= PACK_BREAKS or (index == 0 and b.title != "")):
		b.breaking = true   # wolves: two of the pack dead, or the old wolf who led it, and the rest run
		b.engaged = false
		say("%s break off and slink away into the trees." % b.called(), "good", b.faction)
		return
	if was_elite and not b.has_elite() and b.aggression < 3:
		if dice.chance(float(StrategyBook.TACTICS[b.tactic].break_chance) * b.morale):
			b.breaking = true
			b.engaged = false
			say("%s lose heart and run." % b.called(), "good", b.faction)
			return
	b.aggression = maxi(b.aggression, 2)


func _note_death(b: Warband, index: int, by: String) -> void:
	chronicle.append({"kind": "death", "faction": b.faction, "who": b.who(), "unit": b.units[index], "rank": b.rank_of(index),
		"name": b.title if b.rank_of(index) != "" else "", "by": by})


## A party walked off the map (LeaveObjective), with what it took.
func note_left(b: Warband) -> void:
	chronicle.append({"kind": "left", "faction": b.faction, "who": b.who(), "haul": b.haul, "breaking": b.breaking})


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
		var d: float = e.pos.distance_to(b.pos)
		if d < best_d:
			best_d = d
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
			var d := from.distance_to(e.pos)
			if d < best_d:
				best_d = d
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


# ------------------------------------------------------------------ the church
# Where the Order of the White Hart and the Sultan's men both are (ChurchWar), one of them holds the
# church when you come, and a party of the other comes against it partway through. Once one side's
# party is beaten, both pull back off the map, the winners stripping what they can carry first; the
# church stands empty for the rest of the raid.

const ASSAULT_AT := Vector2(0.12, 0.4)   # how far into the raid the other side comes (share of it)


## The holders at the church when you arrive: one party, two on a harder map.
func _hold_church() -> void:
	if church_pos() == Vector2.INF:
		church_holder = ""
		return
	for i in (2 if raid.tier >= 2 else 1):
		var b := make_band(church_holder)
		if b:
			b.pos = b.post
			_add(b)
	_assault_at = raid.duration * dice.range_f(ASSAULT_AT.x, ASSAULT_AT.y)


func _run_church() -> void:
	if church_holder == "" or church_decided or _assault_at < 0.0 or raid.elapsed < _assault_at:
		return
	_assault_at = -1.0
	_send_assault()


## The other side comes in by a road and makes for the church.
func _send_assault() -> void:
	var side := rival(church_holder)
	var b := make_band(side, "", true)
	var way := _quiet_way_in()
	if b == null or way.is_empty():
		return
	b.strategy = "assault"
	b.tactic = "harry" if side == "mamluks" else "line"
	b.set_objective("assault")
	b.aggression = maxi(b.aggression, 1)
	b.pos = way.pos
	_add(b)
	new_bands.append(b)
	if side == "mamluks":
		say("Yellow banners near %s: the Sultan's men are coming for the church." % Wording.mid(way.name), "threat", side)
	else:
		say("White surcoats near %s: the Order of the White Hart is coming to take back its church." % Wording.mid(way.name), "threat", side)


static func rival(side: String) -> String:
	return "mamluks" if side == "order" else "order"


## The middle of the map's church, or Vector2.INF if it has none.
func church_pos() -> Vector2:
	for z in raid.map.get("zones", []):
		if z.id == "church":
			return z.pos
	return Vector2.INF


## The nearest party of the other side still holding the church, or null.
func church_defender(attacker: Warband) -> Warband:
	var best: Warband = null
	for b in bands:
		if b.is_gone() or b.breaking or b.faction != rival(attacker.faction) or b.objective_kind() != "guard":
			continue
		if best == null or b.pos.distance_to(attacker.pos) < best.pos.distance_to(attacker.pos):
			best = b
	return best


## They came to an empty church: nothing to fight; they look it over and go, their errand there done.
func church_empty(b: Warband) -> void:
	church_decided = true
	b.set_objective("leave")


## Whether two hostile parties that meet come to blows: a party going against the church fights only
## the church's holders on its way (it is not to be drawn off by everyone it passes).
func may_fall_out(a: Warband, b: Warband) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var x: Warband = pair[0]
		var y: Warband = pair[1]
		if x.objective_kind() == "assault" and y.faction != rival(x.faction):
			return false
	return true

## One side's party is beaten at the church: both pull back, their objective there done (the winners
## strip what they can carry first). The power between them moves (ChurchWar, from the chronicle).
func _settle_church(winner: Warband) -> void:
	if church_decided:
		return
	church_decided = true
	chronicle.append({"kind": "clash", "winner": winner.faction})
	for b in bands:
		if b.is_gone() or not (b.faction in FactionDb.CHURCH_SIDES):
			continue
		if b == winner:
			b.after_strip = ""
		elif b.faction == winner.faction:
			if not b.engaged:
				b.set_objective("leave")
		else:
			b.breaking = true
	say("%s have beaten %s at the church. Both sides are pulling back." % [Wording.sentence(FactionDb.called(winner.faction)), FactionDb.called(rival(winner.faction))], "info", "")


# ------------------------------------------------------------------ the Host knows you
# HostNotice decides how hard it comes: watched, it holds ways out against you; it shares what it
# learns of you by horns and runners; at the end of the raid, those of it who saw you and lived are
# counted as witnesses, and a way out it held that you left by as a break-through.

const HORN_REACH := 70.0          # metres a horn carries to the Host's other parties
const RUNNER_AFTER := 40.0        # seconds before a runner takes word to all of them


## Watched: Host squads hold ways out against you, never all of them (the road you came in by and one
## more stay open).
func _watch_ways_out() -> void:
	var most := maxi(0, raid.map.get("exits", []).size() - 2)
	var held := bands.filter(func(b: Warband) -> bool: return b.gate != "").size()
	for i in mini(notice.gates_held(), most - held):
		var b := make_band("host")
		if b == null:
			continue
		b.strategy = "hold_gate"
		b.tactic = "line"
		b.set_objective("gate")
		b.gate = free_gate(b)
		if b.gate == "":
			return
		b.post = gate_post(b.gate)
		b.pos = b.post
		_add(b)


## A party of the Host has seen you: its men are witnesses unless they die.
func saw_you(b: Warband) -> void:
	if b.saw_you.size() != b.units.size():
		b.saw_you.resize(b.units.size())
		b.saw_you.fill(false)
	for i in b.units.size():
		if b.alive[i]:
			b.saw_you[i] = true


## A horn from a man of the Host who saw you (or found one of its dead): every party of it in earshot
## that is not fighting hurries to where you were, and a runner takes word to the rest later.
func horn(band_id: int, at: Vector2) -> void:
	var from := band(band_id)
	if from == null:
		return
	last_known = at
	for o in bands:
		if o != from and o.faction == "host" and not o.is_gone() and o.pos.distance_to(from.pos) <= HORN_REACH:
			_send_after_you(o, at)
	_runners.append({"band": band_id, "at": at, "t": RUNNER_AFTER})
	if near_player(from.pos, HORN_REACH * 1.5):
		say("A horn, short and angry: the Host knows you are here.", "threat", "host")


func _run_runners() -> void:
	for r: Dictionary in _runners.duplicate():
		r.t = float(r.t) - STEP
		if float(r.t) > 0.0:
			continue
		_runners.erase(r)
		var from := band(int(r.band))
		if from == null or from.alive_count() == 0:
			continue   # nobody left to carry word
		for o in bands:
			if o.faction == "host" and not o.is_gone():
				_send_after_you(o, r.at)
		say("A rider goes off at a gallop toward the Host's camp. Word of you is out.", "threat", "host")


## Sends a party of the Host to where you were, unless it is fighting or holds a post it must not leave.
func _send_after_you(o: Warband, at: Vector2) -> void:
	if o.engaged or o.breaking or o.objective_kind() in ["gate", "strip"] or o.in_hall:
		return
	if o.objective_kind() in ["track"]:
		o.hunt_point = at
		return
	o.set_objective("hunt")
	o.hunt_point = at
	o.aggression = maxi(o.aggression, 3)


## The raid is over: those of the Host who saw you and live, and whether you broke through a way out it
## held, go into the chronicle (HostNotice reads them).
func closing(exit_id: String, outcome: String) -> void:
	var n := 0
	for b in bands:
		if b.faction != "host":
			continue
		for i in mini(b.saw_you.size(), b.alive.size()):
			if b.saw_you[i] and b.alive[i]:
				n += 1
	n = roundi(n * witness_share)
	if n > 0:
		chronicle.append({"kind": "witnesses", "faction": "host", "n": n})
	if outcome == "extracted" and str(raid.held_exits.get(exit_id, "")) == "host":
		chronicle.append({"kind": "broke_through", "exit": exit_id})


# ------------------------------------------------------------------ hunted
# Hunted (and once you have broken through a way out it held), the Host sends a hunting party in after
# you partway through each raid, stronger every time you get away from it; at the last stage, a named
# captain with his party too. Both track you (TrackObjective): to the last place it knew you were,
# then by its hounds along your trail.

const HUNT_AT := Vector2(0.15, 0.35)
const CAPTAIN_AT := Vector2(0.3, 0.55)
const TRAIL_EVERY := 2.0
const TRAIL_FOR := 60.0            # seconds your trail stays fresh, twice that while you bleed


func _run_hunters() -> void:
	_lay_trail()
	if _hunt_at >= 0.0 and raid.elapsed >= _hunt_at:
		_hunt_at = -1.0
		_send_hunters(notice.hunt_units(), "", 1.0)
		say("Hounds giving tongue on the road: a hunting party of the Host has your scent.", "threat", "host")
	if _captain_at >= 0.0 and raid.elapsed >= _captain_at:
		_captain_at = -1.0
		var c := notice.current_captain(dice)
		var b := _send_hunters(notice.captain_units(), str(c.name), notice.captain_hp_mult())
		if b:
			say("A banner on the road: %s has come for you, with %d men." % [c.name, b.units.size() - 1], "threat", "host")


## A party of the Host come in by a road to track you. title: a captain's name ("" for none).
func _send_hunters(units: Array[String], title: String, hp_mult: float) -> Warband:
	var way := _quiet_way_in()
	if way.is_empty():
		return null
	var b := Warband.new()
	b.faction = "host"
	for u in units:
		if _can_build(u):
			b.units.append(u)
			b.alive.append(true)
	if b.units.is_empty():
		return null
	b.strategy = "manhunt"
	b.tactic = "flank"
	b.set_objective("track")
	b.aggression = 3
	b.morale = 0.0
	b.pos = way.pos
	b.hunt_point = last_known if last_known != Vector2.INF else Vector2.ZERO
	if title != "":
		b.title = title
		b.leader_rank = "captain"
		b.hp_mult = hp_mult
		b.tactic = "line"
	b.want = "silver"
	_add(b)
	new_bands.append(b)
	if not chronicle.any(func(e: Dictionary) -> bool: return e.kind == "hunted"):
		chronicle.append({"kind": "hunted"})
	return b


## Where you have been, every few seconds, kept while it is fresh (longer while you bleed).
func _lay_trail() -> void:
	_trail_t -= STEP
	if _trail_t <= 0.0 and not players.is_empty():
		_trail_t = TRAIL_EVERY
		trail.append({"at": players[0], "t": raid.elapsed})
	var keep := TRAIL_FOR * (2.0 if bleeding else 1.0)
	trail = trail.filter(func(p: Dictionary) -> bool: return raid.elapsed - float(p.t) <= keep)


## The freshest point of your trail within reach of a place, or Vector2.INF if it crosses none.
func fresh_trail_near(at: Vector2, reach: float) -> Vector2:
	var best := Vector2.INF
	var best_t := -INF
	for p: Dictionary in trail:
		if (p.at as Vector2).distance_to(at) <= reach and float(p.t) > best_t:
			best_t = float(p.t)
			best = p.at
	return best


# ------------------------------------------------------------------ a gang answers its losses
# A gang sends scouts first: small parties of its common men, no named leader. When a party of its
# scouts is wiped out (whoever did it), its lieutenant comes in by a road with his men to see to it;
# when he falls, the next lieutenant, and when the last has fallen, the boss himself with his best
# men. Once the boss is down or gone, the gang sends no one else this raid. The gang that holds the
# Reeve's Hall keeps its boss in the hall from the start, so it stops at its lieutenants.

## One of a gang's men has fallen: if it ends a party of scouts, or it is its leader, the next leader
## of the gang is sent for.
func _gang_loss(b: Warband, index: int, at: Vector2) -> void:
	var g := gangs.gang(b.gang_id) if gangs else null
	if g == null:
		return
	var rank := b.rank_of(index)
	if rank == "boss":
		gang_step[g.id] = "spent"
		return
	if rank == "lieutenant" or (b.leader_rank == "" and b.alive_count() == 0):
		_send_for_next(g, at)


func _send_for_next(g: Gang, at: Vector2) -> void:
	if str(gang_step.get(g.id, "")) == "spent" or _leaders_due.any(func(d: Dictionary) -> bool: return int(d.gang) == g.id):
		return
	for l in g.lieutenants:
		if not _named.has(l):
			_named[l] = true
			gang_step[g.id] = "lieutenant"
			_leaders_due.append({"gang": g.id, "rank": "lieutenant", "name": l, "at": raid.elapsed + dice.range_f(LEADER_COMES.x, LEADER_COMES.y), "where": at})
			return
	if g.holds_hall or _named.has(g.boss) or not _can_build(Gang.BOSS_UNIT):
		gang_step[g.id] = "spent"
		return
	_named[g.boss] = true
	gang_step[g.id] = "boss"
	_leaders_due.append({"gang": g.id, "rank": "boss", "name": g.boss, "at": raid.elapsed + dice.range_f(LEADER_COMES.x, LEADER_COMES.y), "where": at})


func _run_gang_leaders() -> void:
	for d: Dictionary in _leaders_due.duplicate():
		if raid.elapsed < float(d.at):
			continue
		_leaders_due.erase(d)
		var g := gangs.gang(int(d.gang)) if gangs else null
		if g == null:
			continue
		var b := _leader_band(g, str(d.rank), str(d.name))
		if b == null:
			continue
		b.hunt_point = d.where   # they come to see what became of their men
		var way := _quiet_way_in()
		if way.is_empty():
			continue
		b.pos = way.pos
		_add(b)
		new_bands.append(b)
		var from := Wording.mid(str(way.name))
		if d.rank == "boss":
			say("%s has lost his lieutenants. He comes in himself from %s, with his best men." % [g.boss, from], "threat", "bandits")
		else:
			say("%s have lost men. %s comes in from %s with his own." % [Wording.sentence(g.called()), d.name, from], "threat", "bandits")


## A gang's lieutenant or boss with his party, come to see to its losses: more men than its scouts,
## and better (Gang.party_units); the boss leads his best.
func _leader_band(g: Gang, rank: String, name: String) -> Warband:
	var b := Warband.new()
	b.faction = "bandits"
	for u in g.party_units(dice):
		if _can_build(u):
			b.units.append(u)
	if rank == "boss":
		b.units.push_front(Gang.BOSS_UNIT)
		b.units.append(str(GangStyles.style(g.style).elite))
	if b.units.is_empty():
		return null
	for u in b.units:
		b.alive.append(true)
	_join_gang(b, g)
	b.title = name
	b.leader_rank = rank
	if rank == "boss":
		b.boss_id = g.who()
	b.aggression = maxi(2, int(GangStyles.style(g.style).aggression))
	b.strategy = "manhunt"
	b.tactic = "line"
	b.set_objective("hunt")
	b.want = str(dice.pick(GangStyles.style(g.style).wants))
	if g.has_grudge("player"):
		b.aggression = 3
	return b
