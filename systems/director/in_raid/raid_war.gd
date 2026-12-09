class_name RaidWar
extends RaidPart

signal stances_changed         # how a side stands to you has changed: the scene tells its men (WarbandBridge.take_stances)
## The holy war in a raid (HolyWar): the Order of the White Hart in St Osyth's Abbey and the
## Sultan's men in their camp on the heath, each a base on the map (MapDb "war").
##   - Each side still here keeps its base: a party at its gate and its commander with his guard,
##     who fight nobody off their own ground; and sends one party out on an errand, the Order to
##     forage and the Sultan's men to search, which carries what it takes home.
##   - Neither base is come against until the end. Where the two sides' parties meet they fight;
##     nobody else fights them, nor they anybody else, but the Duke's men once a side has agreed to
##     go up against the castle with you.
##   - How each side stands to you is the war's: open (they let you be), yours (they come to your
##     side) or your enemy (they set on you on sight).
##   - While you carry the casket the side you carry it from sends a party to take it and your own
##     sends one to walk with you.
##   - The casket handed to your side's commander brings the other side's whole strength against
##     that base, once: two parties, then its commander and the guard of its own gate.
##   - A side that has agreed to the castle sets out for it with you, its whole strength.

const COMMANDERS := {FactionDb.THE_ORDER: "preceptor", FactionDb.MAMLUKS: "emir"}
const ERRAND_LEADERS := {FactionDb.THE_ORDER: "order_marshal", FactionDb.MAMLUKS: "emir_captain"}
const ERRANDS := {FactionDb.THE_ORDER: "forage", FactionDb.MAMLUKS: "pickings"}   # FactionDb.WANTS
const BASE_REACH := 6.0        # metres past its zone that a base's men keep to
const ASSAULT_AFTER := 120.0   # seconds from the casket changing hands to the first of them at the gate
const SECOND_WAVE := 60.0      # and from the first wave to their commander's own
const ASSAULT_ROOM := 480.0    # the raid lasts at least this long past the horn
const FIRST_WAVE := 2          # parties in the first wave
const WITH_YOU := 3            # parties that go up against the castle with the commander
const CASKET_FRESH := 6.0      # seconds since you were last seen carrying it that they still come for it
const DEFENDS_WITHIN := 90.0   # how far from where an assault falls a party still counts as defending

var war: HolyWar = null        # the campaign's war; null: neither side is on the map
var assault_on := ""           # the side whose base is come against
var assault_done := false
var _keepers := {}             # side -> the parties that keep its base (gate guard, commander)
var _leaders := {}             # side -> its commander's party
var _attackers: Array[Warband] = []
var _marching: Array[Warband] = []
var _assault_at := -1.0
var _second_at := -1.0
var _casket_at := Vector2.INF
var _casket_seen := -1000.0
var _hunters: Warband = null
var _escort: Warband = null


## A side's base on this map: {"zone", "gate_pos", "post_pos", "way_pos", "man_pos"}, or {}.
func base(side: String) -> Dictionary:
	return d.raid.map.get("war", {}).get(side, {})


## Whether a side is on the map this raid: the war knows of it, it has come, and it has not gone.
func here(side: String) -> bool:
	return war != null and not base(side).is_empty() and float(d.presence.get(side, 0.0)) > 0.0 and not side in war.gone


func setup() -> void:
	if war == null:
		return
	take_stances()
	for side: String in HolyWar.SIDES:
		if not here(side):
			continue
		_keep_the_base(side)
		if war.marching_on_castle() and side == war.casket_with:
			_march_on_the_castle(side)
		else:
			_send_errand(side, _wanted_leader(side))


## How each side stands to you, as the director's other parts read it.
func take_stances() -> void:
	d.lets_be = HolyWar.SIDES.filter(func(s: String) -> bool: return war.deals(s))
	d.sworn = HolyWar.SIDES.filter(func(s: String) -> bool: return war.stance(s) == HolyWar.YOURS)
	d.hostile = HolyWar.SIDES.filter(func(s: String) -> bool: return war.stance(s) == HolyWar.ENEMY)
	stances_changed.emit()


func step() -> void:
	if war == null:
		return
	_follow_the_casket()
	_run_the_assault()


## The ground a side's men keep to: its base, a little past its zone. {} with no base.
func ground(side: String) -> Dictionary:
	var z := zone(side)
	return {} if z.is_empty() else {"pos": z.pos, "radius": float(z.radius) + BASE_REACH}


## The zone of the map a side's base is, or {}.
func zone(side: String) -> Dictionary:
	return MapDb.zone_in(d.raid.map, str(base(side).get("zone", "")))


## Whether two hostile parties that meet come to blows. The two sides fight each other; nobody
## else fights them (FactionDb.will_quarrel) but the Duke's men, once a side has agreed to go up
## against the castle with you.
func may_fall_out(a: Warband, b: Warband) -> bool:
	if FactionDb.will_quarrel(a.faction, b.faction):
		return true
	for pair: Array in [[a, b], [b, a]]:
		if pair[0].faction in HolyWar.SIDES and pair[1].faction == FactionDb.HOST:
			return war != null and war.at_war_with_duke(pair[0].faction)
	return false


## How a side fights: the Sultan's men harry, the Order holds a line.
static func tactic_of(side: String) -> String:
	return StrategyBook.HARRY if side == FactionDb.MAMLUKS else StrategyBook.LINE


# ------------------------------------------------------------------ keeping a base

## The gate's guard and the commander with his own: they fight whoever comes onto their ground as
## an enemy, and nobody off it.
func _keep_the_base(side: String) -> void:
	var at: Dictionary = base(side)
	_keepers[side] = [] as Array[Warband]
	var gate := d.make_band(side)
	if gate:
		_posted(gate, side, at.gate_pos)
	var leader := _led_party(side, COMMANDERS[side], war.fallen)
	if leader:
		_posted(leader, side, at.post_pos)
		_leaders[side] = leader


func _posted(b: Warband, side: String, post: Vector2) -> void:
	b.adopt(StrategyBook.HOLD_POST, tactic_of(side))
	b.morale = 0.0
	_sets_out_from(b, side)
	b.post = post
	b.pos = post
	b.ground = ground(side)
	d.add(b)
	(_keepers[side] as Array).append(b)


## A party of a side stands at the way out of its base, which is where it comes home to.
func _sets_out_from(b: Warband, side: String) -> void:
	b.home = base(side).way_pos
	b.home_name = str(zone(side).get("name", ""))
	b.pos = b.home


## A party gives up its own ground and comes against a place, to the last man.
func _comes_against(b: Warband, home: Vector2) -> void:
	b.ground = {}
	b.home = home
	b.morale = 0.0
	b.aggression = Aggression.SAVAGE
	b.adopt(StrategyBook.ASSAULT, tactic_of(b.faction))


## A party under one of a side's named men (FactionDb.BOSSES), or the side's plain party if he
## has fallen for good. null if nobody of it can be given a body.
func _led_party(side: String, boss: String, fallen: Array) -> Warband:
	var def: Dictionary = FactionDb.BOSSES.get(boss, {})
	if def.is_empty() or boss in fallen or not d.can_build(def.unit):
		return d.make_band(side)
	var b := Warband.of(side, [def.unit] + (def.guard as Array).filter(func(u: String) -> bool: return d.can_build(u)))
	b.aggression = int(FactionDb.FACTIONS[side].aggression)
	b.adopt(StrategyBook.HOLD_POST, tactic_of(side))
	b.boss_id = boss
	b.title = str(def.name)
	b.leader_rank = LeaderRank.BOSS
	return b


# ------------------------------------------------------------------ errands

## The named man who leads a side's errand party, while the other side's quest for him is in your
## hand and he has not yet fallen for it: "" otherwise.
func _wanted_leader(side: String) -> String:
	var other := HolyWar.rival(side)
	if not war.has_taken(other):
		return ""
	for o: Dictionary in war.quest(other).objectives:
		if o.kind == "kill_boss" and str(o.boss) == ERRAND_LEADERS[side] and not ("boss:" + str(o.boss)) in war.deeds[other]:
			return str(o.boss)
	return ""


## A side's party sets out from its base on its errand, and carries what it takes home.
func _send_errand(side: String, led_by := "") -> Warband:
	var b := d.make_band(side) if led_by == "" else _led_party(side, led_by, [])
	if b == null:
		return null
	b.adopt(StrategyBook.SCAVENGE, tactic_of(side))
	b.morale = 0.0
	b.want = ERRANDS[side]
	_sets_out_from(b, side)
	d.add(b)
	return b


## You took a quest from a side's man, in the raid: the other side may have become your enemy, and
## a man the quest wants dead sets out from his base.
func quest_taken(side: String) -> void:
	take_stances()
	var other := HolyWar.rival(side)
	var leader := _wanted_leader(other)
	if leader != "" and here(other):
		var b := _send_errand(other, leader)
		if b:
			d.new_bands.append(b)
			d.say("%s is out from %s with his men." % [b.title, Wording.mid(b.home_name)], "info", other)


# ------------------------------------------------------------------ the casket

## A player carries the casket, here. The scene says so for as long as it is so.
func casket_carried(at: Vector2) -> void:
	_casket_at = at
	_casket_seen = d.raid.elapsed


func _follow_the_casket() -> void:
	if war.side == "" or assault_on != "":
		return
	var carried := d.raid.elapsed - _casket_seen <= CASKET_FRESH
	if carried and _hunters == null and here(HolyWar.rival(war.side)):
		_hunters = _sent_after_it(HolyWar.rival(war.side))
		if _hunters:
			d.say("%s have word of the casket. A party of theirs is coming for it." % Wording.sentence(HolyWar.name_of(_hunters.faction)), "threat", _hunters.faction)
	if carried and _escort == null and here(war.side):
		_escort = _sent_after_it(war.side)
		if _escort:
			d.say("%s have sent a party to walk with you." % Wording.sentence(HolyWar.name_of(war.side)), "good", war.side)
	for b: Warband in [_hunters, _escort]:
		if b == null or b.is_gone() or b.objective_kind() != ShadowObjective.KIND:
			continue
		if carried:
			b.hunt_point = _casket_at
		else:
			b.set_objective(LeaveObjective.KIND)   # it is in a commander's hands, or gone to ground


## A party of a side sets out from its base for whoever carries the casket.
func _sent_after_it(side: String) -> Warband:
	var b := d.make_band(side)
	if b == null:
		return null
	b.adopt(StrategyBook.SHADOW, tactic_of(side))
	b.morale = 0.0
	b.aggression = Aggression.SAVAGE
	b.hunt_point = _casket_at
	_sets_out_from(b, side)
	d.add(b)
	d.new_bands.append(b)
	return b


# ------------------------------------------------------------------ the final assault

## The casket is in a side's commander's hands: the other side comes for it with all it has.
func casket_handed(side: String) -> void:
	if assault_on != "" or assault_done:
		return
	assault_on = side
	_assault_at = d.raid.elapsed + ASSAULT_AFTER
	d.raid.duration = maxf(d.raid.duration, d.raid.elapsed + ASSAULT_ROOM)
	var other := HolyWar.rival(side)
	if not here(other):
		_end_the_assault(true)
		return
	d.say("A horn from %s. %s know where the casket is, and they are coming for it with every man they have." % [
		"the heath" if other == FactionDb.MAMLUKS else "the abbey", Wording.sentence(HolyWar.name_of(other))], "threat", other)


func _run_the_assault() -> void:
	if assault_on == "" or assault_done:
		return
	var other := HolyWar.rival(assault_on)
	if _assault_at >= 0.0 and d.raid.elapsed >= _assault_at:
		_assault_at = -1.0
		_second_at = d.raid.elapsed + SECOND_WAVE
		for b in d.live_bands():   # whoever of theirs is already abroad turns for the base
			if b.faction == other and b.ground.is_empty():
				_falls_on(b)
		for i in FIRST_WAVE:
			_falls_on(_fresh(other))
		d.say("%s are over the heath and coming on." % Wording.sentence(HolyWar.name_of(other)), "threat", other)
	if _second_at >= 0.0 and d.raid.elapsed >= _second_at:
		_second_at = -1.0
		for b: Warband in _keepers.get(other, []):
			if not b.is_gone():
				_falls_on(b)
		if _leaders.has(other) and not (_leaders[other] as Warband).is_gone():
			d.say("%s himself has taken the field." % (_leaders[other] as Warband).title, "threat", other)
	if _assault_at < 0.0 and _second_at < 0.0:
		if _attackers.all(func(b: Warband) -> bool: return b.is_gone() or b.breaking):
			_end_the_assault(true)
		elif _defenders().is_empty():
			_end_the_assault(false)


## A fresh party of a side at the way out of its base, come onto the map.
func _fresh(side: String) -> Warband:
	var b := d.make_band(side)
	if b == null:
		return null
	b.home = Vector2.INF
	b.pos = base(side).way_pos
	d.add(b)
	d.new_bands.append(b)
	return b


func _falls_on(b: Warband) -> void:
	if b == null or b in _attackers:
		return
	_comes_against(b, Vector2.INF)
	_attackers.append(b)


## The parties of the side come against that still stand.
func _defenders() -> Array[Warband]:
	var out: Array[Warband] = []
	for b in d.live_bands():
		if b.faction == assault_on and not b.breaking:
			out.append(b)
	return out


## held: the base stood. Either way it is fought once (HolyWar.assault_over).
func _end_the_assault(held: bool) -> void:
	assault_done = true
	war.assault_over()
	var other := HolyWar.rival(assault_on)
	if held:
		d.say("%s are broken. What is left of them is going back the way it came, and it will not stop at its own lines." % Wording.sentence(HolyWar.name_of(other)), "good", assault_on)
	else:
		d.say("%s have the casket. They are going, and nothing here will stop them." % Wording.sentence(HolyWar.name_of(other)), "threat", other)
	for b in _attackers:
		if not b.is_gone():
			b.set_objective(LeaveObjective.KIND)


# ------------------------------------------------------------------ the castle

## You said yes in the raid: they set out now.
func march_now(side: String) -> void:
	var before := d.bands.size()
	_march_on_the_castle(side)
	for i in range(before, d.bands.size()):
		d.new_bands.append(d.bands[i])


## The side that owes you goes up against the Duke's castle, its commander and all: from here on
## the Duke's men and it are enemies (may_fall_out).
func _march_on_the_castle(side: String) -> void:
	var from: Vector2 = base(side).way_pos
	var going: Array[Warband] = []
	for b: Warband in _keepers.get(side, []):
		going.append(b)
	for i in WITH_YOU:
		var b := d.make_band(side)
		if b:
			b.pos = from
			d.add(b)
			going.append(b)
	for b in going:
		_comes_against(b, from)
		_marching.append(b)
	d.say("%s are setting out for the castle. Go with them." % Wording.sentence(HolyWar.name_of(side)), "good", side)


# ------------------------------------------------------------------ for the assault errand (AssaultObjective)

## Where a party that comes against a place is making for: the castle for those marching on it,
## the commander's post of the base come against for the rest. Vector2.INF if it has no such aim.
func aim(b: Warband) -> Vector2:
	if b in _marching:
		return MapDb.zone_in(d.raid.map, str(d.raid.map.get("castle", {}).get("zone", ""))).get("pos", Vector2.INF)
	return base(assault_on).get("post_pos", Vector2.INF)


## What that place is called, for the news.
func aim_name(b: Warband) -> String:
	if b in _marching:
		return "the castle"
	return "the abbey" if assault_on == FactionDb.THE_ORDER else "the camp"


## The nearest party that stands in its way there, or null.
func defender(attacker: Warband) -> Warband:
	var foe := FactionDb.HOST if attacker in _marching else assault_on
	var at := aim(attacker)
	var best: Warband = null
	for b in d.live_bands():
		if b.faction != foe or b.breaking or b.pos.distance_to(at) > DEFENDS_WITHIN:
			continue
		if best == null or b.pos.distance_to(attacker.pos) < best.pos.distance_to(attacker.pos):
			best = b
	return best


## Nobody stands there any longer: those who came for the castle take what they can carry and go
## home; those who came for the casket have it (_run_the_assault ends it).
func empty(b: Warband) -> void:
	if b in _marching:
		_marching.erase(b)
		if _marching.is_empty():
			d.say("The castle's wards are quiet. Take what you came for.", "good", b.faction)
		b.want = "pickings"
		b.adopt(StrategyBook.SCAVENGE, tactic_of(b.faction))


# ------------------------------------------------------------------ deaths

## A man fell. One that fell to you counts for the quest in your hand (HolyWar.killed); a side
## you had not chosen against turns on you for it; the Order closes ranks; a commander who falls
## takes the heart out of an assault.
func on_death(b: Warband, index: int, by_player: bool, _at: Vector2) -> void:
	if war == null or not b.faction in HolyWar.SIDES:
		return
	var boss := b.boss_id if index == 0 else ""
	if boss in COMMANDERS.values():
		war.fell(boss)
		if b in _attackers:
			for o in _attackers:
				if not o.is_gone():
					o.breaking = true
			d.say("%s is down. His men are falling back." % b.title, "good", assault_on)
	if not by_player:
		return
	war.killed(b.faction, boss)
	if war.stance(b.faction) == HolyWar.OPEN:
		war.struck(b.faction)
		take_stances()
		d.say("%s will not forget that. They are your enemies now." % Wording.sentence(HolyWar.name_of(b.faction)), "threat", b.faction)
	if b.faction == FactionDb.THE_ORDER:
		for o in d.bands:
			if o.faction == FactionDb.THE_ORDER and not o.is_gone() and o.aggression < Aggression.BOLD:
				o.aggression = Aggression.BOLD
