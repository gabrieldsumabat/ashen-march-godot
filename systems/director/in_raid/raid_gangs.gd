class_name RaidGangs
extends RaidPart
## The bandits in a raid (Gangs, GangStyles; the user, 2026-12-06 and 2026-12-07,
## docs/world-redesign.md):
##   - each band keeps its hold (MapDb "holds"): its leader sits in the hold's main house with his
##     guard and fights whoever comes into it; its lieutenant keeps the gate with a few men, and
##     fights whoever comes into the hold. Everyone else of the band goes out into the world. The
##     leader's death breaks the band: no more parties, no more income (and after the raid a new
##     band rises in its place, Gangs)
##   - whoever keeps the Reeve's Hall (HallBosses: Black Tom, until he is killed) sits there with
##     his guard. He is a boss of the quests and no band's man
##   - a band with a grudge against you is savage
## What keeps its parties coming is GangSupply's; how they weigh whom they meet, GangNerve's; where
## they may go, GangGround's. The director's moments reach them through this part, in its order.

const HOUSE_GROUND := 8.0          # metres round the middle of a hold's main house that its leader keeps to: the house and its doorstep
const HALL_STYLE := "deserters"    # how the hall's boss and his guard fight, if FactionDb.BOSSES does not say

var gangs: Gangs = null           # the campaign's gangs; without them (tests, the arena) a fresh set
var hall_boss: String = HallBosses.CANDIDATES[0]   # who keeps the Reeve's Hall this raid (HallBosses.holder); "" for nobody
var supply: GangSupply
var nerve: GangNerve
var ground: GangGround
var _broken := {}                 # gang id -> true once its leader has fallen this raid
var _at_home := {}                # gang id -> the party its leader keeps the hold's house with
var _at_gate := {}                # gang id -> the party its lieutenant keeps the hold's gate with
var replace_after: Vector2:   # until the callers outside are moved
	get:
		return supply.replace_after
	set(value):
		supply.replace_after = value


func _init(director: RaidDirector) -> void:
	super(director)
	supply = GangSupply.new(director)
	nerve = GangNerve.new(director)
	ground = GangGround.new(director)


func begin() -> void:
	if gangs == null:
		gangs = Gangs.fresh(d.dice.fork("gangs"))
	var boss: Dictionary = d.raid.map.get("boss", {})
	if not boss.is_empty():
		_add_hall_band(boss.pos)
	if d.sandbox:
		return
	for g in gangs.list:
		var hold := hold_of(g)
		if hold.is_empty():
			continue
		_keep_the_house(g, hold)
		_keep_the_gate(g, hold)
		supply.fill_hoard(g, hold)
	supply.pay_the_bands()


## Parties of a gang with a grudge against a gang that is here go after it (GangNerve).
func after_moves() -> void:
	nerve.after_moves()


## The holds pay and the parties owed come out (GangSupply).
func step() -> void:
	supply.step()


## One of a gang's men has fallen: if he was the last of his party, his gang gets half its haul. If
## he led it, what he held together goes with him (GangLeaders): a Sergeant's line breaks at once, a
## King of the Ditch's men are no longer sure to stand. If he was the band's leader, the band is
## broken (_band_breaks).
func on_death(b: Warband, index: int, _by_player: bool, _at: Vector2) -> void:
	if index == 0 and b.leader_rank != "" and b.alive_count() > 0:
		_leader_falls(b)
	var g := gang_of(b)
	if index == 0 and g != null and b.leader_rank == LeaderRank.BOSS and b.title == g.boss:
		_band_breaks(g)
	if d.sandbox or b.alive_count() > 0 or b.in_hall or _at_home.get(b.gang_id) == b or _at_gate.get(b.gang_id) == b:
		return
	supply.wiped_out(b)


## A band's leader is dead: it sends no more parties and draws no more income this raid, and every
## man of it still out loses heart and runs (the campaign empties its hold: Gangs.apply).
func _band_breaks(g: Gang) -> void:
	if _broken.has(g.id):
		return
	_broken[g.id] = true
	supply.forget(g.id)
	for o in d.bands:
		if o.gang_id == g.id and not o.is_gone() and not o.breaking:
			o.ground = null
			o.break_off()
	d.say("%s is dead. %s are broken: %s is anyone's now." % [g.boss, Wording.sentence(g.called()), Gangs.hold_name(g.hold)], "good", FactionDb.BANDITS)
	d.record.note(d.raid.elapsed, "bank", "%s is dead: %s are broken" % [g.boss, g.called()])


func _leader_falls(b: Warband) -> void:
	var way := b.leader_way()
	if way.get("rally", false):
		var s := GangStyles.style(b.style)
		b.morale = float(s.morale)
		b.aggression = int(s.aggression)
	if way.get("line_breaks", false) and not b.breaking:
		b.break_off()
		d.say("%s has fallen, and %s break at once." % [b.title, b.called()], "good", b.faction)


## A gang leader who breaks off when hurt (GangLeaders "flees_hurt", the Carrion Lord) is down to that
## share of his health: his party runs with him. The scene tells it (WarbandBridge).
func leader_hurt(b: Warband, health_share: float) -> void:
	var at := float(b.leader_way().get("flees_hurt", 0.0))
	if at <= 0.0 or health_share >= at or b.breaking or b.is_gone():
		return
	b.break_off()
	d.say("%s is hurt and slips away, and %s go with him." % [b.title, b.called()], "info", b.faction)


func has_gangs() -> bool:
	return gangs != null and not gangs.list.is_empty()


func gang_of(b: Warband) -> Gang:
	return gangs.gang(b.gang_id) if gangs and b.gang_id >= 0 else null


## A band's hold on this map ({"id", "name", "income", "pos", "gate", "house", "radius"}), or {}.
func hold_of(g: Gang) -> Dictionary:
	return MapDb.hold_in(d.raid.map, g.hold) if g != null else {}


## Whether a band's leader has fallen this raid.
func is_broken(gang_id: int) -> bool:
	return _broken.has(gang_id)


## The party a band's leader keeps the hold's house with, or null.
func leader_at_home(g: Gang) -> Warband:
	return _at_home.get(g.id)


## The band's leader and his guard, inside the main house of the hold (the user, 2026-12-07): they
## fight whoever comes into the house, and nobody outside it.
func _keep_the_house(g: Gang, hold: Dictionary) -> void:
	if not d.can_build(Gang.BOSS_UNIT):
		return
	var b := Warband.of(FactionDb.BANDITS, [Gang.BOSS_UNIT] + g.party_units(d.dice).filter(func(u: String) -> bool: return d.can_build(u)))
	join(b, g, g.style)
	b.boss_id = g.who()
	b.title = g.boss
	b.leader_rank = LeaderRank.BOSS
	var house: Vector2 = hold.get("house", hold.pos)
	_keeps(b, hold, house, Ground.new(house, HOUSE_GROUND), "hold_place")
	_at_home[g.id] = b


## The band's lieutenant and a few of its men (its cheapest party) at the gate of the hold: they
## fight whoever comes into the hold, and nobody outside it. A band with no lieutenant left has its
## men keep the gate without one.
func _keep_the_gate(g: Gang, hold: Dictionary) -> void:
	var led := not g.lieutenants.is_empty() and d.can_build(Gang.LIEUTENANT_UNIT)
	var men: Array = (GangBank.parties(g.style)[0] as Array).filter(func(u: String) -> bool: return d.can_build(u))
	var units: Array = ([Gang.LIEUTENANT_UNIT] if led else []) + men
	if units.is_empty():
		return
	var b := Warband.of(FactionDb.BANDITS, units)
	join(b, g, g.style)
	if led:
		b.title = g.lieutenants[0]
		b.leader_rank = LeaderRank.LIEUTENANT
	_keeps(b, hold, hold.gate, Ground.of_hold(d.raid.map, hold), StrategyBook.HOLD_POST)
	_at_gate[g.id] = b


## A party of a band stays at a post in its hold and keeps to the ground about it.
func _keeps(b: Warband, hold: Dictionary, post: Vector2, kept: Ground, strategy: String) -> void:
	b.aggression = Aggression.SAVAGE
	b.take_post(post, kept, strategy)
	b.home = hold.gate
	b.home_name = str(hold.name)
	b.want = "anything"
	d.add(b)


## Whoever keeps the hall sits there with his guard (hall_boss: Black Tom until he is killed, then
## the next of HallBosses, or nobody). He is a boss of the quests: no band's man, with no bank, no
## parties and no hold.
func _add_hall_band(at: Vector2) -> void:
	var b := Warband.of_boss(hall_boss, d.can_build)
	if b == null:
		return
	b.style = str(FactionDb.BOSSES[hall_boss].get("style", HALL_STYLE))
	b.morale = float(GangStyles.style(b.style).morale)
	b.gang_name = "%s's men" % b.title
	b.band_no = 0
	b.in_hall = true
	b.aggression = Aggression.SAVAGE
	b.take_post(at, ground.hall_ground(), StrategyBook.HOLD_POST)
	b.want = "silver"
	d.add(b)


## A party is its band's: kind, the kind of party it is (GangStyles).
static func join(b: Warband, g: Gang, kind: String) -> void:
	b.gang_id = g.id
	b.band_no = g.id
	b.gang_name = g.called()
	b.style = kind
	b.morale = float(GangStyles.style(kind).morale)


## A gang that wants your blood: how its parties are announced when they come in.
func hunts_you(b: Warband) -> bool:
	var g := gang_of(b)
	return g != null and g.has_grudge("player")


## The raid is over: every party of the gangs still out gets away with what it carries, as if it had
## left by a road (the user, 2026-12-04). Settled once, whichever comes first: the raid log's last
## writing or the chronicle.
func closing(_exit_id: String, _outcome: String) -> void:
	settle_the_rest()


func settle_the_rest() -> void:
	for b in d.bands:
		if b.gang_id < 0 or b.in_hall or b.is_gone() or b.keeps_ground():
			continue
		b.left = true
		d.record.note(d.raid.elapsed, "left", "%s are still out when the raid ends and get away with %s" % [RaidLog.name_of(b), "%d men" % b.alive_count()], b.id, b.pos)
		d.note_left(b)


func meets(b: Warband, at: Vector2, theirs: int, foe_busy: bool) -> bool:   # until the callers outside are moved
	return nerve.meets(b, at, theirs, foe_busy)


func weigh(b: Warband, other: Warband, dist: float) -> bool:   # until the callers outside are moved
	return nerve.weigh(b, other, dist)


func feuding(a: Warband, b: Warband) -> bool:   # until the callers outside are moved
	return nerve.feuding(a, b)


func hall_allows(a: Warband, b: Warband) -> bool:   # until the callers outside are moved
	return ground.hall_allows(a, b)
