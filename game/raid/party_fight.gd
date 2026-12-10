class_name PartyFight
extends RefCounted
## One party's men in a fight, given their foes and their parts afresh twice a second, the same
## wherever they fight (Brawls and BridgeFights in a raid, the arena's watch):
##   - each man's foe by his way (FoeChoice): the Order's halberdier teams up on a foe a fellow is on,
##     the halqa pair up on a foe or one drawn off from his own; the rest go by their party's way
##   - a party of the Duke's Host keeps close about its leader, in no line
##   - a party with a knight (FactionDb "centre") keeps near him (Raider.anchor) and does not wander
##     off, but each man fights his own foe (the user, 2026-12-02: they do not guard him by sharing his)
##   - a royal mamluk goes straight at the strongest of the foe and duels him, and the halqa leave that
##     one to him (the user, 2026-12-02: he fights from the start, he does not hang back)

const FOE_RANGE := 25.0         # metres within which a man looks for his foe
const STRUCK_LATELY := 2.5      # seconds a blow that came at a man keeps its striker first in his mind
const IN_REACH_SLACK := 0.4     # metres past his reach a foe still counts as one he can strike
const FORMATION_RANGE := 6.0    # metres from his knight (or his party's middle) a foe is within his formation's range


## Each man's foe among `foes` (the living men of the parties his own is fighting), chosen by his way.
## A man on a player stays on him (Brawls sees to that). look_within: metres he looks for a foe (the
## arena's watch: anywhere). True if any of them has a foe in reach.
static func choose_foes(mine: Array[Raider], foes: Array[Raider], tactic: String, look_within := FOE_RANGE) -> bool:
	var anchor := anchor_of(mine)
	var duel_target: Fighter = null
	for r in mine:
		if r.dueling and _alive(r.target):
			duel_target = r.target
	var any := false
	for r in mine:
		if r.dead or (r.target and r.target.is_player_side() and _alive(r.target)):
			continue
		if r.dueling and _alive(r.target) and foes.has(r.target):
			any = true
			continue   # a royal mamluk sees his duel through (unless his man has run)
		var intent := FoeChoice.intent_for(r.kind, tactic)
		if intent == FoeChoice.DUEL and not r.dueling:
			intent = FoeChoice.SPREAD   # a royal mamluk waiting his moment keeps an eye on the nearest
		var near: Array[Raider] = []
		for o in foes:
			if intent == FoeChoice.DUEL or o.global_position.distance_to(r.global_position) <= look_within:
				near.append(o)
		if near.is_empty():
			continue
		any = true
		var weighed: Array[FoeCandidate] = []
		weighed.assign(near.map(func(o: Raider) -> FoeCandidate: return candidate(r, o, mine, foes, anchor, duel_target)))
		var k := FoeChoice.choose(weighed, intent)
		if near[k] != r.target:
			r.retarget(near[k])
			r.engage()
	return any


## What FoeChoice weighs of the foe `o` for the man `r`.
static func candidate(r: Raider, o: Raider, mine: Array[Raider], foes: Array[Raider], anchor: Raider, duel_target: Fighter) -> FoeCandidate:
	var centre := anchor.global_position if anchor and not anchor.dead else _middle(mine)
	var to_r := r.global_position - o.global_position
	to_r.y = 0.0
	var marks := 0
	for m in mine:
		if m != r and not m.dead and m.target == o:
			marks += 1
	var isolated := true
	for f in foes:
		if f != o and not f.dead and f.global_position.distance_to(o.global_position) < FoeChoice.ISOLATED:
			isolated = false
	var c := FoeCandidate.new()
	c.dist = to_r.length()
	c.at_me = o.target == r
	c.marks = marks
	c.current = r.target == o
	c.back_to_me = to_r.length() > 0.01 and o.facing().dot(to_r.normalized()) < FoeChoice.BEHIND_COS
	c.isolated = isolated
	c.duel_target = o == duel_target and not r.dueling
	c.strength = strength(o)
	c.struck_me = r.last_attacker == o and Fighter.now() - r.last_attacked_at < STRUCK_LATELY
	c.in_reach = to_r.length() <= float(r.T.get("reach", BlowReach.BODY)) + IN_REACH_SLACK
	c.in_formation = o.global_position.distance_to(centre) <= FORMATION_RANGE
	c.reeling = o.stagger_t > 0.0
	c.finisher = r.leader_way.finisher
	return c


## How much of a fighter a man is, for a royal mamluk choosing whom to duel: his rank by the share of
## his health left.
static func strength(f: Fighter) -> float:
	var rank := float(f.get("combat_rank")) if f is Raider else float(BanditNerve.PLAYER_RANK)
	return rank * clampf(f.health / maxf(1.0, f.max_health), 0.0, 1.0)


## The man his party keeps near: an Order party's knight; a party of the Duke's Host keeps a rough
## formation about its leader, the best man of it standing (the user, 2026-12-03: not a line, and not
## spread wide). Null for any other.
static func anchor_of(mine: Array[Raider]) -> Raider:
	for r in mine:
		if not r.dead and FactionDb.trait_of(r.kind, "centre", false) and r.kind.begins_with("order_"):
			return r
	var best: Raider = null
	for r in mine:
		if not r.dead and r.kind.begins_with("host_") and (best == null or FactionDb.strength(r.kind) > FactionDb.strength(best.kind)):
			best = r
	return best


## After the parts are dealt: the party keeps near its knight, and a royal mamluk goes at the
## strongest of the foe and duels him.
static func shape(mine: Array[Raider]) -> void:
	var anchor := anchor_of(mine)
	for r in mine:
		r.anchor = anchor if r != anchor else null
	for r in mine:
		if r.dead or FactionDb.trait_of(r.kind, "fights", "") != FoeChoice.DUEL:
			continue
		if not r.dueling or not _alive(r.target):
			r.dueling = true
			_choose_whom_to_duel(r)
		r.role = CombatRole.PRESS


## The foe his men are on: every living man they have as their target.
static func foes_of(mine: Array[Raider]) -> Array[Fighter]:
	var out: Array[Fighter] = []
	for m in mine:
		if not m.dead and _alive(m.target) and not out.has(m.target):
			out.append(m.target)
	return out


## A royal mamluk duels the strongest foe no other royal mamluk of his is already duelling, so two
## royals each take a man of their own; with every foe taken, the strongest.
static func _choose_whom_to_duel(royal: Raider) -> void:
	var party := _fellows(royal)
	var taken := party.filter(func(f: Raider) -> bool: return f.dueling and _alive(f.target)).map(func(f: Raider) -> Fighter: return f.target)
	party.append(royal)
	var best: Fighter = null
	var best_free: Fighter = null
	for f in foes_of(party):
		if best == null or strength(f) > strength(best):
			best = f
		if not taken.has(f) and (best_free == null or strength(f) > strength(best_free)):
			best_free = f
	var pick := best_free if best_free else best
	if pick:
		royal.retarget(pick)
		royal.engage()


static func _fellows(r: Raider) -> Array[Raider]:
	var out: Array[Raider] = []
	for f in r.get_tree().get_nodes_in_group("fighters"):
		if f is Raider and f != r and (f as Raider).team == r.team and not (f as Raider).dead:
			out.append(f)
	return out



## The middle of a party's standing men.
static func _middle(mine: Array[Raider]) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for m in mine:
		if not m.dead:
			sum += m.global_position
			n += 1
	return sum / n if n > 0 else Vector3.ZERO

static func _alive(f: Variant) -> bool:
	return f != null and is_instance_valid(f) and not (f as Fighter).dead
