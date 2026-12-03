class_name PartyRoller
extends DirectorAide
## Rolls the parties from the campaign's faction presence: the ones on the map when you arrive and
## the ones that come in later.

const SPAWN_APART := 20.0     # hostile parties don't start on top of each other
const SPAWN_TRIES := 8             # tries at a patrol anchor clear of hostile parties
const SPAWN_SPREAD := 6.0         # metres either way from the anchor
const PARTIES_AT_FIRST := 3       # on the map when you arrive, before the raid's tier adds to it
const EXTRA_ON_MUSTER := 1        # the day's muster brings one more

var _next_band_no := 1
var _wants := {}                      # bandit band number -> what it came for


## The parties already on the map when you arrive (the user, 2026-12-02): the bandit lord in his hall
## (RaidGangs.begin); the Duke's Host holding the village by its budget, out of the lord's sight
## (RaidHost.open); and a party of one of the gangs at each way in, come to loot
## (RaidGangs.send_in_by_the_ways). Where the gangs have no part (tests of one faction, a map without
## them), the rest are rolled from the factions' presence as before.
func populate() -> void:
	for p in d.parts:
		p.begin()
	if d.host.musters():
		d.host.open()
	var free_posts := d.dice.shuffled(d.post_points().filter(func(p: Vector2) -> bool: return d.bandits.clear_of_lord(p)))
	var count := PARTIES_AT_FIRST + d.raid.tier   # a bigger party meets bigger parties, not more of them (PartyScale)
	if d.raid.event == "muster":
		count += EXTRA_ON_MUSTER
	var gangs_at_the_ways := float(d.presence.get(FactionDb.BANDITS, 0.0)) > 0.0 and d.bandits.has_gangs()
	for i in (0 if gangs_at_the_ways else count):
		var b := roll_band()
		if b == null:
			continue
		if b.objective_kind() == GuardObjective.KIND and b.post == Vector2.ZERO:
			if free_posts.is_empty():
				var strategy := StrategyBook.PATROL_LINE if b.faction != FactionDb.BANDITS else StrategyBook.SCAVENGE
				b.adopt(strategy)
			else:
				b.post = free_posts.pop_back()
		if b.objective_kind() == HoldGateObjective.KIND:
			b.gate = d.free_gate(b)
			if b.gate != "":
				b.post = d.gate_post(b.gate)
		b.pos = b.post if b.objective_kind() in [GuardObjective.KIND, HoldGateObjective.KIND] and b.post != Vector2.ZERO else _spawn_point(b)
		d.add(b)
	if gangs_at_the_ways:
		var kept_from: Array[Vector2] = []
		for b in d.bands:
			kept_from.append(b.pos)
		d.bandits.send_in_by_the_ways(d.raid.start_id, kept_from)
	for p in d.parts:
		p.setup()
	if d.raid.event == "fever":
		for b in d.bands:
			b.fever = true
		d.say("Camp fever is going round their camps: everyone you meet up here is weaker today.", "good", "")


## arriving: a party coming in by a road (never the Order, who keep their church).
func roll_band(arriving := false) -> Warband:
	var factions := []
	var weights := []
	for f in d.presence:
		if f == FactionDb.HOST and d.host.musters():
			continue   # the Host sends its own, by its budget (RaidHost)
		if arriving and f == FactionDb.THE_ORDER:
			continue
		if f in FactionDb.CHURCH_SIDES and not FactionDb.church_war:
			continue
		if f in FactionDb.CHURCH_SIDES and (d.church.holder != "" or f == FactionDb.MAMLUKS):
			continue   # they come to the church, and only there (RaidChurch)
		if float(d.presence[f]) > 0.0 and not _templates(f).is_empty():
			factions.append(f)
			weights.append(float(d.presence[f]))
	var faction: Variant = d.dice.pick_weighted(factions, weights)
	if faction == null:
		return null
	return make_band(str(faction))


## A party of a faction, from one of its templates for this tier (it grows for a co-op party as it is
## added). Bandits come from the gangs unless a template is asked for. A church side keeps the church
## (RaidChurch.keep) unless it comes against it (assault).
func make_band(faction: String, template_id := "", assault := false) -> Warband:
	if faction == FactionDb.BANDITS and template_id == "" and d.bandits.has_gangs():
		return d.bandits.make_band()
	var templates := _templates(faction)
	if templates.is_empty():
		return null
	var t: Dictionary = {}
	for cand in templates:
		if cand.id == template_id:
			t = cand
	if t.is_empty():
		t = d.dice.pick_weighted(templates, templates.map(func(x: Dictionary) -> float: return x.weight))
	var b := Warband.of(faction, t.units)
	b.template = t.id
	b.aggression = int(FactionDb.FACTIONS[faction].aggression)
	var strategy := StrategyBook.choose(faction, b.units, d.dice)
	b.adopt(strategy)
	if faction == FactionDb.BANDITS:
		b.band_no = new_band_no()
	b.want = _want_for(b)
	if faction in FactionDb.CHURCH_SIDES and not assault and not d.church.keep(b):
		return null
	return b


## The next bandit band number.
func new_band_no() -> int:
	var no := _next_band_no
	_next_band_no += 1
	return no


## A patrol anchor clear of any hostile party, if one can be found in a few tries.
func _spawn_point(b: Warband) -> Vector2:
	var p := Vector2.ZERO
	for attempt in SPAWN_TRIES:
		p = d.clamp_to_map(d.dice.pick(d.patrol_points()) + Vector2(d.dice.range_f(-SPAWN_SPREAD, SPAWN_SPREAD), d.dice.range_f(-SPAWN_SPREAD, SPAWN_SPREAD)))
		var clear := d.bandits.clear_of_lord(p) or b.faction != FactionDb.HOST
		for o in d.bands:
			if FactionDb.are_hostile(b.faction, o.faction, b.band_no, o.band_no) and o.pos.distance_to(p) < SPAWN_APART:
				clear = false
		if clear:
			return p
	return p


func _templates(faction: String) -> Array:
	var out := []
	for t in FactionDb.FACTIONS.get(faction, {}).get("templates", []):
		if d.raid.tier < int(t.tiers[0]) or d.raid.tier > int(t.tiers[1]):
			continue
		if t.units.all(func(u: String) -> bool: return d.can_build(u)):
			out.append(t)
	return out


## Every bandit band comes for one thing; parties of the same band share it.
func _want_for(b: Warband) -> String:
	var wants: Array = FactionDb.FACTIONS[b.faction].wants
	if wants.is_empty():
		return ""
	if b.band_no >= 0:
		if not _wants.has(b.band_no):
			_wants[b.band_no] = d.dice.pick(wants)
		return _wants[b.band_no]
	return str(d.dice.pick(wants))
