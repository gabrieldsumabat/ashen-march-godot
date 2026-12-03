class_name BridgeAlarms
extends RefCounted
## How a party finds out about you and spreads the word: a man who is sure of you turns his whole
## party on you by its mood (a bold or savage one fights, a wary one warns you off, a timid one gives
## ground; a gang's party first weighs the odds and its loot, and may go round you instead), a wary or timid party that has had enough sets on you, a shout brings men of the same
## side to look, a Host party blows its horn, the church's holders see you lift the casket, and a man
## who sees one of his own lying dead goes to the body and searches round it.

const KIN_HEAR := 24.0        # a shout brings men of the same side this near to look
const CASKET_SEEN := 40.0     # metres off the church's holders see you take the casket
const KIN_LOOK_AT := 0.8      # seconds the shout holds a man's attention on the place
const HORN_HEIGHT := 1.7
const HORN_DB := 6.0
const HORN_STAGGER_WAIT := 0.4
const SHOUT_DB := 4.0
const YOU_BUSY_WITHIN := 25.0  # metres: another party fighting this near where a party sees you has you busy

var bridge: WarbandBridge
var _provoked := {}           # band id -> true once a wary or timid party has been given cause
var _casket_taken := false
var _horns: Array[Dictionary] = []   # {"who": Raider, "band", "at", "t"}: a horn about to be blown
var _horn_after := {}              # band id -> raid seconds before it may blow again
var _fallen_first := {}           # band id -> true once a man of that party of the Host has fallen
var _fallen: Array[Dictionary] = []   # {"at": Vector3, "faction", "t": raid seconds, "seen": {Raider: true}}: the dead their side may find


func _init(owner_bridge: WarbandBridge) -> void:
	bridge = owner_bridge


func on_noticed(who: Raider, band_id: int) -> void:
	var director := bridge.director
	var b := director.band(band_id)
	if b == null or b.engaged:
		return
	if b.faction in director.lets_be and not _provoked.get(b.id, false):
		return   # a side that lets you be watches you, and no more, unless you strike it
	var you := bridge.nearest_player(who.global_position)
	if you and not _provoked.get(b.id, false):
		var at := Vector2(you.global_position.x, you.global_position.z)
		if not director.bandits.meets(b, at, BanditNerve.players_strength(bridge.live_players().size()), _you_busy(b, at)):
			return   # a gang's party that does not like the odds goes round you, or off with its loot
	director.report_engaged(band_id, true)
	var stance := b.stance(_provoked.get(b.id, false), director.hostile)
	if b.faction == "host":
		director.host.saw_you(b)
		call_for_help(b)
	who.voice(("roar" if who.boss_voice else "alert") if stance == 0 else "taunt", SHOUT_DB)
	var roles := b.roles()
	var list: Array = bridge.bodies.get(band_id, [])
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead:
			r.role = roles[i]
			r.standoff = stance
			r.crowd = b.engage_range()
			r.warn_t = 0.0
			r.attackers = StrategyBook.attackers(b.tactic, b.aggression)
			r.engage()
	match stance:
		0:
			director.say("%s have seen you: they %s." % [b.called(), StrategyBook.says(b.tactic)], "threat", b.faction)
			director.speak(Wording.sentence(b.called()), bridge.dice.pick(Wording.SIGHTED), b.faction)
		1:
			director.say("%s square up to you and do not move." % b.called(), "info", b.faction)
			director.speak(Wording.sentence(b.called()), bridge.dice.pick(Wording.WARNINGS), b.faction)
		2:
			director.say("%s back off with their hands wide." % b.called(), "info", b.faction)
			director.speak(Wording.sentence(b.called()), bridge.dice.pick(Wording.PLEAS), b.faction)
	_alert_kin(b, who)


## Whether you are busy with another party near where this one sees you: the crows' chance.
func _you_busy(b: Warband, at: Vector2) -> bool:
	for o in bridge.director.bands:
		if o != b and o.engaged and not o.is_gone() and o.pos.distance_to(at) <= YOU_BUSY_WITHIN:
			return true
	return false


## A wary or timid party has had enough of you: every man of it sets on you.
func on_provoked(who: Raider, band_id: int) -> void:
	var b := bridge.director.band(band_id)
	if b == null or _provoked.get(band_id, false):
		return
	who.voice("alert", SHOUT_DB)
	_set_on(b)
	bridge.director.say("%s have had enough of you." % b.called(), "threat", b.faction)


## Every man of a party sets on you, whatever his side thinks of you, and it is not forgotten.
func _set_on(b: Warband) -> void:
	_provoked[b.id] = true
	for r in bridge.members(b):
		r.friendly = false
		r.standoff = 0
		r.engage()


## The shout carries: men of the same side near by who are not fighting come to look.
func _alert_kin(b: Warband, who: Raider) -> void:
	for other: Warband in bridge.director.bands:
		if other == b or other.engaged or other.faction != b.faction or other.band_no != b.band_no:
			continue
		for r in bridge.members(other):
			if r.global_position.distance_to(who.global_position) < KIN_HEAR:
				r.come_to_look(who.target.global_position if who.target and is_instance_valid(who.target) else bridge.nearest_player(who.global_position).global_position, KIN_LOOK_AT, "huh")


## You lifted the casket: whoever holds the church and is there to see it sets on you, friendly or
## not, and will never forget it (Standing.lifted_under_guard, from the chronicle). Once only.
func casket_lifted(at: Vector2) -> void:
	if _casket_taken:
		return
	_casket_taken = true
	var director := bridge.director
	var holder := director.church.holder
	if holder == "":
		return
	var seen := false
	for b: Warband in director.bands:
		if b.is_gone() or b.faction != holder or b.pos.distance_to(at) > CASKET_SEEN:
			continue
		seen = true
		_set_on(b)
	if seen:
		director.chronicle.append({"kind": "casket", "from": holder})
		director.say("%s saw you take the casket. They are coming for it." % Wording.sentence(FactionDb.called(holder)), "threat", holder)


## The first of a party of the Host down: whoever of it still stands blows the horn in a while.
func note_death(b: Warband, band_id: int, at: Vector2, where: Vector3) -> void:
	if b.faction == "host" and not _fallen_first.has(band_id):
		_fallen_first[band_id] = true
		_raise_horn(null, band_id, at, RaidHost.HORN_AFTER_FALL)
	_fallen.append({"at": where, "faction": b.faction, "t": bridge.raid.elapsed, "seen": {}})


## A party of the Host will blow its horn in a while (wait, seconds; Throat adds to it): who, or
## whoever of his party still stands then (none: silenced before they could); a staggered man blows
## it when he finds his feet. One horn a party at a time (RaidHost.HORN_AGAIN). at: where they would
## tell the rest you were.
func _raise_horn(who: Raider, band_id: int, at: Vector2, wait: float) -> void:
	var raid := bridge.raid
	if raid.elapsed < float(_horn_after.get(band_id, -1.0)):
		return
	_horn_after[band_id] = raid.elapsed + wait + RaidHost.HORN_AGAIN
	_horns.append({"who": who, "band": band_id, "at": at, "t": wait + float(bridge.player.mods.get("horn_delay", 0.0))})


func blow_horns(dt: float) -> void:
	for h: Dictionary in _horns.duplicate():
		h.t = float(h.t) - dt
		if float(h.t) > 0.0:
			continue
		var r := _horn_blower(h)
		if r == null:
			_horns.erase(h)   # silenced before they could blow it
			continue
		if r.stagger_t > 0.0:
			h.t = HORN_STAGGER_WAIT
			continue
		_horns.erase(h)
		var at: Vector2 = r.target.map_pos() if r.sees_target and is_instance_valid(r.target) else h.at
		Sounds.at(bridge.scene, "horn", r.global_position + Vector3.UP * HORN_HEIGHT, HORN_DB, RaidScene.HERALD_REACH)   # heard across the village (Fx knows only the sounds of a fight)
		bridge.director.host.horn(int(h.band), at)


## Who blows a raised horn: the man who raised it, or whoever of his party still stands.
func _horn_blower(h: Dictionary) -> Raider:
	var who: Variant = h.who
	if WarbandBridge.is_up(who):
		return who as Raider
	var b := bridge.director.band(int(h.band))
	if b == null:
		return null
	for r in bridge.members(b):
		if WarbandBridge.is_up(r):
			return r
	return null


## A man who sees one of his own lying dead near by (Senses.body_alarms) shouts, goes to the body
## and searches round it; each man finds each body once.
func find_the_fallen() -> void:
	var raid := bridge.raid
	_fallen = _fallen.filter(func(f: Dictionary) -> bool: return raid.elapsed - float(f.t) <= Senses.BODY_FRESH)
	for fallen: Dictionary in _fallen:
		var at: Vector3 = fallen.at
		for b: Warband in bridge.director.bands:
			if b.faction != fallen.faction or b.engaged:
				continue
			for r: Raider in bridge.members(b):
				if r.engaged or r.looking or fallen.seen.has(r):
					continue
				if not Senses.body_alarms(r.global_position.distance_to(at), raid.elapsed - float(fallen.t)):
					continue
				var to := at - r.global_position
				var face := r.facing()
				if not Senses.in_view("idle", Vector2(face.x, face.z), Vector2(to.x, to.z), false) or not r.sees_point(at):
					continue
				fallen.seen[r] = true
				r.last_seen = at   # he searches round the body
				r.come_to_look(at, Senses.BODY_ALARM, "call", Senses.BODY_SEARCH)
				if b.faction == "host":   # no sooner than the dead man's own party would have
					var wait := maxf(bridge.dice.range_f(RaidHost.HORN_DELAY.x, RaidHost.HORN_DELAY.y), float(fallen.t) + RaidHost.HORN_AFTER_FALL - raid.elapsed)
					_raise_horn(r, b.id, Vector2(at.x, at.z), wait)


## A party of the Host set upon, by you or by another party: whoever of it still stands blows its horn
## in a moment (RaidHost.horn: the nearest party walking a road comes).
func call_for_help(b: Warband) -> void:
	if b.faction == FactionDb.HOST:
		_raise_horn(null, b.id, b.pos, bridge.dice.range_f(RaidHost.HORN_DELAY.x, RaidHost.HORN_DELAY.y))
