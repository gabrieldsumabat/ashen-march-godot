class_name LootObjective
extends Objective
## Goes from container to container taking only what its band came for (its agenda: FactionDb.WANTS),
## and makes for a way out with it (the user, 2026-12-02, 2026-12-04) once its sacks are four fifths
## full (Warband.fill), once what it carries is worth what it cost its gang (GangBank.cashes_out), or
## once it has been at it STAY_MOST with anything at all. So what is missing from a place tells you
## who has been through it, and a looting band can beat you to the good loot. Until 2026-12-07 it
## went half full or after three minutes, which kept a party within a street or two of its hold (the
## user: "meaningfully carry looted items and fight over a long period rather than just staying near
## their bases").

const KIND := "loot"
const WORK_TIME := 8.0
const TAKE_PER_VISIT := 3
const EXTRACT_AT := 0.8        # this full, it goes
const STAY_MOST := 480.0       # seconds it loots before it goes with whatever it has
const NEAREST_SPREAD := 0.2    # "nearest" is reckoned give or take this share, so two parties do not walk the same round
const HOUSES := ["house", "smithy", "hall", "barn", "mill", "undercroft", "strongroom", "abbey", "inn", "toll", "lodge", "burners", "hermit", "sheepfold",
	"kiln", "farm", "wagons", "church"]   # the places a gang searches (LootTables.PLACES): the houses and the places round the village, the village church with them (the abbey's is kept from it: RaidGangs.may_go), never the woods, the green, the castle or a hold
const TELL_RANGE := 40.0
const NEXT_AFTER_FIND := Vector2(6.0, 15.0)    # seconds before it moves on from a place that had what it wanted
const NEXT_AFTER_NOTHING := Vector2(3.0, 8.0)
const ELSEWHERE := 3.0         # to a gang's party a house of a kind that does not keep what it came for counts as this many times as far
const GIVES_UP := 30.0         # metres from men who turned it back within which it gives every container up (turned_back)

var pace := Warband.WALK       # how it goes from one container to the next (a prowling party's is slower: ProwlObjective)


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	band.looted_for += RaidDirector.STEP
	if done(band):
		band.set_objective(LeaveObjective.KIND)
		if dir.near_player(band.pos, TELL_RANGE):
			dir.say("%s have what they came for and make for a way out." % band.called(), "info", band.faction)
		return
	if not go_on(band, dir):
		band.set_objective(LeaveObjective.KIND if band.haul > 0 or not band.loot.is_empty() else "patrol")


## Goes on with its round: to the container it has chosen, through it, then, after a while, on to
## choose the next. False when there is nothing left it may go through.
func go_on(band: Warband, dir: RaidDirector) -> bool:
	var target := dir.raid.container(band.target_container)
	if target and not _worth_it(target, band, dir):
		band.target_container = ""
		target = null
	if target == null:
		if band.wait > 0.0:
			band.wait -= RaidDirector.STEP
			return true
		target = _pick(band, dir)
		if target == null:
			return false
		band.target_container = target.id
		band.work = 0.0
		band.send(target.pos, pace)
		return true
	if not band.has_dest:   # a fight or a detour took it off its way: it sets out again
		band.send(target.pos, pace)
		return true
	if not band.arrived():
		return true
	if band.work == 0.0 and dir.near_player(band.pos, TELL_RANGE):
		dir.say("%s are going through %s, looking for %s." % [band.called(), target.described(), FactionDb.seeking(band.want)], "info", band.faction)
	band.work += RaidDirector.STEP
	if band.work < WORK_TIME:
		return true
	var kept: Array = dir.raid.map.get("extras", {}).get(target.id, [])
	var taken := take_wanted(target, band, kept)
	band.searched.append(target.id)
	if not target.grid.items().any(func(it: Item) -> bool: return would_take(band, it, kept)):
		dir.bandits.note_picked_clean(band, target.id)
	band.target_container = ""
	band.has_dest = false
	if taken > 0:
		band.haul += 1
		target.rifled = true
	band.wait = dir.dice.range_f(NEXT_AFTER_FIND.x, NEXT_AFTER_FIND.y) if taken > 0 else dir.dice.range_f(NEXT_AFTER_NOTHING.x, NEXT_AFTER_NOTHING.y)
	return true


## Men it will not fight have turned it back, at `threat` (RaidGangs._steer_clear): it gives up
## every container within GIVES_UP of them for this foray, the one it was making for among them,
## and looks elsewhere. Until 2026-12-07 it went round them and back to the same chest for as long
## as they stood there: a party circled the sheepfold beside the mayor's guard for eleven minutes
## and was cut down with nothing.
static func turned_back(band: Warband, threat: Vector2, raid: RaidState) -> void:
	for c: RaidContainer in raid.containers.values():
		if c.pos.distance_to(threat) < GIVES_UP and not c.id in band.searched:
			band.searched.append(c.id)
	if band.target_container in band.searched:
		band.target_container = ""


## Moves up to TAKE_PER_VISIT wanted items from the container into the band's loot.
static func take_wanted(c: RaidContainer, band: Warband, kept: Array = []) -> int:
	var n := 0
	for it in c.grid.items():
		if n >= TAKE_PER_VISIT:
			break
		if would_take(band, it, kept):
			c.grid.remove(it)
			band.loot.append(it)
			n += 1
	return n


## Whether a party takes an item: what it came for (FactionDb.item_wanted). A gang leaves what a
## quest is about for you: anything marked so (ItemDb "quest": the colours, the casket, the ledger,
## the map), and what the map put there for one (kept: MapDb "extras", Osric's tongs).
static func would_take(band: Warband, it: Item, kept: Array = []) -> bool:
	if band.faction == FactionDb.BANDITS and (bool(it.def().get("quest", false)) or it.id in kept):
		return false
	return FactionDb.item_wanted(band.want, it)


func _worth_it(c: RaidContainer, band: Warband, dir: RaidDirector) -> bool:
	return not c.is_locked() and c.claimed_by == -1 and not c.id in band.searched and its_to_take(c, band) and not dir.bandits.picked_clean(band, c.id)


## Whether a party may take from it: not the dead of a side it would not fall out with
## (FactionDb.will_quarrel), so the gangs leave the Order's and the Sultan's dead to each other.
static func its_to_take(c: RaidContainer, band: Warband) -> bool:
	return c.side == "" or FactionDb.will_quarrel(band.faction, c.side)


## Where to go next. A gang's party goes through the houses (HOUSES: indoors, never the woods), the
## nearest first, one after the next, taking what it came for wherever it turns up (the user,
## 2026-12-04: no beeline across the village to the place its goods are surest to be); a house of
## a kind that does not keep what it came for (FactionDb.places_for: a party after iron wants the
## smithy, the kiln and the burners' huts, not every cottage) counts as ELSEWHERE times as far, so
## it goes by the places that keep its goods and still through a cottage on its way. It passes
## over what a party of its own gang has left nothing in (RaidGangs.picked_clean), so each party a
## band sends looks further from its hold than the last. Anyone else makes for the
## nearest container not yet searched in the kind of place its goods are surest to be (iron at the
## smithy, then the camps), then the next kind; once those are done, anywhere that still holds what
## it came for.
func _pick(band: Warband, dir: RaidDirector) -> RaidContainer:
	if band.faction == FactionDb.BANDITS:
		var keep_it := FactionDb.places_for(band.want)
		return _nearest(band, dir, _a_house, func(c: RaidContainer) -> float: return 1.0 if c.place in keep_it else ELSEWHERE)
	for place: String in FactionDb.places_for(band.want):
		var there := _nearest(band, dir, func(c: RaidContainer) -> bool: return c.place == place)
		if there:
			return there
	if FactionDb.WANTS.get(band.want, {}).get("only", false):
		return null   # an errand to one place only (the Order's to its church): done there, it goes
	return _nearest(band, dir, func(c: RaidContainer) -> bool: return _has_wanted(c, band))


static func _a_house(c: RaidContainer) -> bool:
	return c.kind != "body" and c.place in HOUSES


## The nearest container that fits and that it may go to; as_far: how many times as far one counts.
func _nearest(band: Warband, dir: RaidDirector, fits: Callable, as_far := Callable()) -> RaidContainer:
	var best: RaidContainer = null
	var best_d := INF
	for c: RaidContainer in dir.raid.containers.values():
		if not _worth_it(c, band, dir) or not fits.call(c) or not dir.bandits.may_go(band, c.pos) or (band.faction == FactionDb.BANDITS and dir.bandits.shies_from(band, c.pos)):
			continue
		var d := band.pos.distance_to(c.pos) * dir.dice.range_f(1.0 - NEAREST_SPREAD, 1.0 + NEAREST_SPREAD) * (float(as_far.call(c)) if as_far.is_valid() else 1.0)
		if d < best_d:
			best_d = d
			best = c
	return best


func _has_wanted(c: RaidContainer, band: Warband) -> bool:
	for it in c.grid.items():
		if FactionDb.item_wanted(band.want, it):
			return true
	return false


## Whether it has looted enough to go: its sacks near full, a haul worth what it cost its gang, or
## long enough at it with something to show.
static func done(band: Warband) -> bool:
	if band.fill() > EXTRACT_AT or GangBank.cashes_out(band):
		return true
	return band.looted_for >= STAY_MOST and not band.loot.is_empty()
