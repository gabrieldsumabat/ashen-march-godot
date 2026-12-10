class_name Warband
extends RefCounted
## One enemy party on the map (the code calls it a warband so it can't be confused with the
## co-op Party). The director moves it as a whole: pos is its leader, dest where it is going.

const WALK := 1.4
const HURRY := 2.6
const ARRIVE := 3.0
const ALONE_FINDS_EVERY := 8.0   # seconds more a party with no bodies keeps a way found (Route.stagger): it has far to go and nobody sees it
const ALONE_CORNERS := 8         # corners at most it turns in one of the director's steps

var id := 0
var faction := ""
var band_no := -1            # bandits only: two different bands fight each other
var gang_id := -1            # bandits only: the gang it belongs to (Gangs)
var leader_rank := ""        # who leads it: "boss" (a gang's boss, a map boss), "lieutenant", or ""
var gang_name := ""          # bandits only: the gang's name ("the Gallows Lot")
var style := ""              # bandits only: how its gang fights (GangStyles)
var morale := 1.0            # times the chance it breaks when its elite falls
var feud := -1               # a gang it has a grudge against, if that gang is here
var in_hall := false         # it holds the hall (the map's boss post)
var ground: Ground = null   # the ground it keeps to and fights nobody outside (the lord's hall, a band's hold, the castle), or null
var home := Vector2.INF      # where it goes when it leaves: its hold's way in, the castle's ward; INF: a road off the map
var home_name := ""          # that place's name ("Rock Woods"), for the news
var template := ""
var units: Array[String] = []
var alive: Array[bool] = []
var boss_id := ""
var title := ""              # a boss's, lieutenant's or captain's name
var strategy := ""
var tactic := ""
var objective: Objective
var pos := Vector2.ZERO
var dest := Vector2.ZERO
var has_dest := false
var speed := WALK
var aggression := Aggression.WARY
var engaged := false
var breaking := false        # morale gone: making for the nearest way out
var left := false            # walked off the map
var bodily := false          # the 3D scene moves it; otherwise the director does
var route := Route.new()     # its way while the director walks it, round what stands in it (walk_alone)
var want := ""               # what a looting party came for (FactionDb.WANTS)
var haul := 0
var looted_for := 0.0         # seconds it has been at its looting (LootObjective.STAY_MOST)
var prey := -1                # a party it has chosen to fall on (RaidGangs.weigh, FeudObjective), or -1
var shunned := Vector2.INF   # where a threat stood that it went round on its way home (RaidGangs._steer_clear)
var loot: Array[Item] = []
var fell_with := 0.0         # silver's worth of its haul that lies on its dead (fallen_share; GangBank.wiped_out)
var stuck_for := 0.0         # seconds it has made no headway toward where it is going (RaidDirector.STUCK_AFTER)
var headway_from := Vector2.INF   # where it stood when it last made headway
var gave_up := 0             # goals it has given up one after another for want of headway (RaidDirector._watch_headway)
var wait := 0.0
var work := 0.0
var target_container := ""
var searched: Array[String] = []
var hunt_point := Vector2.ZERO
var post := Vector2.ZERO
var saw_you: Array[bool] = []  # by member: he saw you (the Host's witnesses, RaidHost.saw_you)
var strip_at := Vector2.ZERO    # where the fight it won was (StripObjective)
var strip_since := 0.0         # when that fight began: bodies since then are its dead
var strip_field := StripObjective.FIELD
var after_strip := ""          # the post it goes back to after (a guard or a gate), or "" to leave
var search_left := 0.0
var road: Array[Vector2] = []  # the road it walks up and back (RoadPatrolObjective)
var road_at := 0
var road_step := 1
var holds := ""              # the place it holds for the Duke (a zone id), or ""
var cost := 0.0              # what it cost the Duke to send (HostBudget)
var prices: Array[float] = [] # by member: what each man cost his gang (GangBank), 0 for one it did not buy
var fever := false
var detour := Vector2.ZERO      # the point it goes by to get round a party in its way (go_round)
var detour_left := 0.0         # seconds it keeps to that before taking up its errand again


## A party of a faction, every man of it alive.
static func of(faction_id: String, unit_ids: Array) -> Warband:
	var b := Warband.new()
	b.faction = faction_id
	for u in unit_ids:
		b.add_man(str(u))
	return b


## A named man of FactionDb.BOSSES with his guard, those of them who can be given a body (can_build:
## unit id -> bool); null if he cannot be.
static func of_boss(boss: String, can_build: Callable) -> Warband:
	var def: Dictionary = FactionDb.BOSSES.get(boss, {})
	if def.is_empty() or not can_build.call(def.unit):
		return null
	var b := Warband.of(def.faction, [def.unit] + (def.guard as Array).filter(func(u: String) -> bool: return can_build.call(u)))
	b.boss_id = boss
	b.title = str(def.name)
	b.leader_rank = LeaderRank.BOSS
	return b


## A man joins it, alive, unseen by you, and at no cost to a gang (GangBank sets what it paid).
func add_man(unit: String) -> void:
	units.append(unit)
	alive.append(true)
	saw_you.append(false)
	prices.append(0.0)


## Takes up a strategy: the objective and tactic StrategyBook names for it, or the tactic given when
## this party deliberately fights another way.
func adopt(strategy_id: String, tactic_override := "") -> void:
	strategy = strategy_id
	tactic = tactic_override if tactic_override != "" else StrategyBook.tactic_of(strategy_id)
	set_objective(StrategyBook.objective_of(strategy_id))


## It holds a post: it takes up a strategy (adopt), stands there, and keeps to that ground (null:
## to none).
func take_post(at: Vector2, kept: Ground, strategy_id: String, tactic_override := "") -> void:
	adopt(strategy_id, tactic_override)
	post = at
	pos = at
	ground = kept


func set_objective(kind: String) -> void:
	objective = Objective.make(kind)
	if kind != FeudObjective.KIND:
		prey = -1
	has_dest = false
	work = 0.0


func objective_kind() -> String:
	return objective.kind if objective else ""


func send(to: Vector2, pace: float) -> void:
	dest = to
	has_dest = true
	speed = pace


## The director walks a party with no bodies for step seconds toward where it is going: along the
## walk grid if there is one (round houses and walls, as its men would go), else straight. now: the
## raid clock, seconds. may_find: asked before a way is found over the grid (the director lets only
## so many be found in one of its steps); none given, it always may.
func walk_alone(nav: NavGrid, step: float, now: float, may_find := Callable()) -> void:
	if nav == null:
		pos = pos.move_toward(dest, speed * step)
		return
	route.stagger = ALONE_FINDS_EVERY
	var left := speed * step
	for i in ALONE_CORNERS:
		var to := route.next(nav, pos, dest, now, may_find)
		var far := pos.distance_to(to)
		if far < 0.001:
			return
		pos = pos.move_toward(to, left)
		left -= far
		if left <= 0.0:
			return


func arrived() -> bool:
	return has_dest and pos.distance_to(dest) <= ARRIVE


func alive_count() -> int:
	return alive.count(true)


func alive_units() -> Array[String]:
	var out: Array[String] = []
	for i in units.size():
		if alive[i]:
			out.append(units[i])
	return out


func is_gone() -> bool:
	return left or alive_count() == 0


func keeps_ground() -> bool:
	return ground != null


func strength() -> float:
	return FactionDb.strength_of(alive_units())


func has_elite() -> bool:
	for u in alive_units():
		if FactionDb.is_elite(u):
			return true
	return false


## Its men's parts in a fight; a titled leader (a boss, a lieutenant, a captain) is the captain of a line.
func roles() -> Array[String]:
	return StrategyBook.roles_for(tactic, units, alive, captain())


## A party's leader who stays behind its line: a named leader, or the Order's first man (a knight
## or a sergeant), whose brothers always fight as a line before him. -1 for none.
func captain() -> int:
	if not units.is_empty() and FactionDb.leads(units[0]):
		return -1   # a bandit lieutenant or boss has a part of his own (StrategyBook.roles_in_order)
	return 0 if (title != "" or faction == FactionDb.THE_ORDER) and units.size() > 1 and not alive.is_empty() and alive[0] else -1


## Cells of loot its living men carry off between them (FactionDb "carry").
func carry_cells() -> int:
	var n := 0
	for u in alive_units():
		n += FactionDb.carry_of(u)
	return n


## How full its sacks are, 0 to 1 (more than full counts as full).
func fill() -> float:
	return clampf(float(_cells(loot)) / maxf(1.0, float(carry_cells())), 0.0, 1.0)


## What the man who has just fallen carried of its haul, taken out of it for his body: his share of
## its cells by what his kind carries (FactionDb "carry") among him and those still standing, as
## nearly as whole items come to it, and all that is left if he was the last. So every man of a
## laden party has some of it on him, and no one body has to hold the lot.
func fallen_share(index: int) -> Array[Item]:
	var his := float(FactionDb.carry_of(units[index]))
	var most := float(_cells(loot)) * (1.0 if alive_count() == 0 else his / (his + float(carry_cells())))
	var share: Array[Item] = []
	var cells := 0
	for it: Item in loot.duplicate():
		var size := it.width() * it.height()
		if alive_count() > 0 and float(cells + size) > ceilf(most):
			continue
		share.append(it)
		cells += size
		fell_with += it.value()
		loot.erase(it)
	return share


static func _cells(items: Array[Item]) -> int:
	var cells := 0
	for it in items:
		cells += it.width() * it.height()
	return cells


## It goes round a party (or you) at `threat` on its way, by a point off to the side, for a while,
## before it takes up its errand again (RaidDirector.step).
func go_round(threat: Vector2, way: Vector2, pace: float) -> void:
	detour = Detour.round(pos, threat, way)
	detour_left = Detour.TIME
	send(detour, pace)


func is_going_round() -> bool:
	return detour_left > 0.0


## It has stood stuck on its way too long: it gives up that goal. A place it meant to search counts as
## searched, so its errand picks another.
func give_up_goal() -> void:
	if target_container != "":
		searched.append(target_container)
		target_container = ""
	detour_left = 0.0
	has_dest = false
	wait = 0.0
	stuck_for = 0.0
	headway_from = Vector2.INF


func engage_range() -> float:
	return StrategyBook.engage_range(tactic, aggression)


## How it meets you once it has seen you: 0 it fights; 1 it warns you off (wary); 2 it gives ground
## (timid). Given cause (provoked), or of a side that sets on you on sight (hostile_sides), it fights.
func stance(provoked: bool, hostile_sides: Array) -> int:
	if provoked or aggression >= Aggression.BOLD or faction in hostile_sides:
		return 0
	return 1 if aggression == Aggression.WARY else 2


## How messages name the party: "Black Tom's men", its gang ("the Gallows Lot"), or its faction.
func display_name() -> String:
	return Wording.sentence(called())


## The party as named in the middle of a sentence: "Black Tom's men", "the Gallows Lot", "the
## Duke's Host".
func called() -> String:
	if title != "":
		return "%s's %s" % [title, "men"]
	return gang_name if gang_name != "" else FactionDb.called(faction)


## Who it is, for the chronicle of who killed whom: "player" is never a band; a gang's band is
## "gang:<id>", anyone else its faction.
func who() -> String:
	return "gang:%d" % gang_id if gang_id >= 0 else faction


## The rank of a member, for the chronicle: the leader (index 0) of a led party is its rank.
func rank_of(index: int) -> String:
	return leader_rank if index == 0 else ""


## It loses heart and runs, out of whatever fight it was in.
func break_off() -> void:
	breaking = true
	engaged = false


## Returns true if the member was alive.
func kill(index: int) -> bool:
	if index < 0 or index >= alive.size() or not alive[index]:
		return false
	alive[index] = false
	return true


## Its leader's way of fighting, if it is led by a gang's boss or lieutenant (GangLeaders); {} for
## any other party, and for whoever keeps the Reeve's Hall, who is a boss of his own (HallBosses).
func leader_way() -> Dictionary:
	if style == "" or FactionDb.BOSSES.has(boss_id):
		return {}
	return GangLeaders.way_of(style, leader_rank)
