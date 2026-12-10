extends SceneTree
## Proves a change to the director changed nothing. So many raids on Dunmere are run by the
## director alone, a seed each: someone walks the map, men are struck down, fights are won and
## noises heard as the scene would report them, the holy war is moved on, and everything the
## director did is printed (who was there, what it told, who stood where each minute, its log and
## its chronicle). The same code prints the same lines, so run it on the old code and on the new
## and diff the two.
##   godot --headless --path . -s res://tools/director_digest.gd -- [--seeds=12] [--minutes=30]

const MAP := "dunmere"
const START := "cellar"
const WALKS_A_LEG_IN := 45       # seconds the walker takes from one patrol point to the next
const DEATH_ODDS := 0.05         # a second: a man of some party is struck down
const BY_YOU := 0.4              # of those, by the walker
const FIGHT_ODDS := 0.03         # a second: a party comes to blows, or out of them
const WON_ODDS := 0.01           # a second: a party has won a fight where it stands
const NOISE_ODDS := 0.03
const WAR_STAGES := [-1, 0, 1, 3, 5]   # how far along a side's quests the campaign is, by seed (-1: not begun)
const CASKET_HANDED_AT := 240    # seconds in, on the raids that have the casket quest in hand

var _hand: Dice


func _initialize() -> void:
	var minutes := Args.number("--minutes", 30.0)
	for seed_value in range(1, Args.whole("--seeds", 12) + 1):
		_a_raid(seed_value, minutes)
	quit()


func _a_raid(seed_value: int, minutes: float) -> void:
	var camp := Campaign.new_game(seed_value)
	var side: String = HolyWar.SIDES[seed_value % HolyWar.SIDES.size()]
	var stage: int = WAR_STAGES[seed_value % WAR_STAGES.size()]
	if stage >= 0:
		for s: String in FactionDb.CHURCH_SIDES:
			camp.world.influence[MAP][s] = CampaignDirector.CHURCH_SIDE_COMES   # the holy war has come to the map
		camp.war.skip_to(side, stage)
	camp.world.notice.level = float(seed_value % 4) * 25.0
	var launch := RaidLaunch.begin(camp, MAP, START, seed_value * 7, {"minutes": minutes, "party": 1 + seed_value % 2})
	var d := launch.director
	var raid := launch.raid
	_hand = Dice.new(seed_value).fork("digest")
	print("RAID %d  %s at stage %d" % [seed_value, side, stage])
	_stand(d)
	var round: Array = d.patrol_points()
	for second in int(raid.time_left()):
		var leg := second / WALKS_A_LEG_IN
		var you: Vector2 = (round[leg % round.size()] as Vector2).lerp(round[(leg + 1) % round.size()], float(second % WALKS_A_LEG_IN) / WALKS_A_LEG_IN)
		d.tick(1.0, [you])
		raid.advance(1.0)
		_report(d, you, second)
		if stage == WarQuests.CASKET_QUEST:
			if second < CASKET_HANDED_AT:
				d.war.casket_carried(you)
			elif second == CASKET_HANDED_AT:
				d.war.casket_handed(side)
		elif stage >= 0 and second == CASKET_HANDED_AT:
			d.war.quest_taken(side)
		for e in d.drain_events():
			print("TOLD %d %s [%s %s]" % [second, e.text, e.severity, e.faction])
		for b in d.drain_new_bands():
			print("NEW %d %s" % [second, _shape(d, b)])
		if second % 60 == 59:
			_stand(d)
	d.closing(START, RaidOutcome.EXTRACTED)
	for e in d.record.events:
		print("LOG %s %s %s %s %s" % [e.t, e.kind, e.text, e.band, e.at])
	for c in d.chronicle.entries:
		print("CHRONICLE %s" % _entry(c))
	if d.chronicle.witnesses > 0:
		print("CHRONICLE %s" % str({"kind": "witnesses", "faction": FactionDb.HOST, "n": d.chronicle.witnesses}))
	for g: Gang in camp.world.gangs.list:
		print("GANG %s %s %.2f" % [g.name, g.style, g.bank])


## What the scene would tell the director this second.
func _report(d: RaidDirector, you: Vector2, second: int) -> void:
	var live := d.live_bands()
	if live.is_empty():
		return
	if _hand.chance(DEATH_ODDS):
		var b: Warband = _hand.pick(live)
		var up := range(b.units.size()).filter(func(i: int) -> bool: return b.alive[i])
		var killer: Warband = _hand.pick(live)
		var by_you := _hand.chance(BY_YOU)
		d.report_death(b.id, _hand.pick(up), by_you, b.pos, -1 if by_you or killer == b else killer.id)
	if _hand.chance(FIGHT_ODDS):
		var b: Warband = _hand.pick(live)
		d.report_engaged(b.id, not b.engaged)
	if _hand.chance(WON_ODDS):
		var b: Warband = _hand.pick(live)
		var foe: Warband = _hand.pick(live)
		d.after_fight(b, b.pos, float(second) - 20.0, 6.0, foe.faction if foe != b else "")
	if _hand.chance(NOISE_ODDS):
		var b: Warband = _hand.pick(live)
		d.hear(b.pos, "fight" if _hand.chance(0.6) else "light", b.faction)
	if second % 7 == 0:
		d.hear(you, "light")


func _stand(d: RaidDirector) -> void:
	for b in d.bands:
		print("  " + _shape(d, b))


func _shape(d: RaidDirector, b: Warband) -> String:
	return " ".join([
		"#%d %s gang %d/%d" % [b.id, b.faction, b.gang_id, b.band_no],
		"[%s] up %s" % [",".join(b.units), "".join(b.alive.map(func(a: bool) -> String: return "1" if a else "0"))],
		"%s/%s/%s agg %d" % [b.strategy, b.tactic, b.objective_kind(), b.aggression],
		"at %s to %s" % [_at(b.pos), _at(b.dest) if b.has_dest else "-"],
		"post %s home %s" % [_at(b.post), _at(b.home)],
		"ground %s kept %s" % [_ground(b.ground), _ground(d.ground_kept(b))],
		"%s%s%s%s%s" % ["E" if b.engaged else "", "B" if b.breaking else "", "L" if b.left else "", "H" if b.in_hall else "", "F" if b.fever else ""],
		"'%s' %s boss '%s' want '%s' holds '%s'" % [b.title, b.leader_rank, b.boss_id, b.want, b.holds],
		"haul %d loot %d cost %.1f prices %s feud %d prey %d" % [b.haul, b.loot.size(), b.cost, b.prices.filter(func(p: float) -> bool: return p > 0.0), b.feud, b.prey],
		"wait %.1f work %.1f search %.1f into '%s' searched %d" % [b.wait, _work(b), b.search_left, b.target_container, b.searched.size()],
	])


## What its errand has done at the task in hand (a looting, a prowling party's at its houses, a
## stripping, forming up), 0 for any other: as Warband.work held it.
static func _work(b: Warband) -> float:
	var errand: Object = b.objective
	if errand is ProwlObjective:
		errand = errand.get("_houses")
	var done: Variant = errand.get("work") if errand else null
	return float(done) if done != null else 0.0


static func _ground(g: Ground) -> String:
	return "-" if g == null else "%s r%.1f" % [_at(g.pos), g.radius]


static func _at(p: Vector2) -> String:
	return "-" if p == Vector2.INF else "(%.2f, %.2f)" % [p.x, p.y]


static func _entry(c: RefCounted) -> String:
	if c is RaidDeath:
		return "death %s %s %s '%s' '%s' by %s share %.2f" % [c.faction, c.who, c.unit, c.rank, c.name, c.by, c.share]
	return "left %s %s haul %d %s" % [c.faction, c.who, c.haul, "broken" if c.breaking else ""]
