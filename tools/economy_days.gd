extends SceneTree
## Where the bands' banks and the Duke's budget go by themselves: so many days of raids on
## Dunmere with nobody there (the director alone, with no bodies, so nothing is fought and nobody
## dies), a line a day. The measure to hold a change to the bandits' or the Duke's economy against.
##   godot --headless --path . -s res://tools/economy_days.gd -- [--days=10] [--seed=5]

const NOBODY: Array[Vector2] = [Vector2(500, 500)]


func _initialize() -> void:
	var days := Args.whole("--days", 10)
	var gangs := Gangs.fresh(Dice.new(Args.whole("--seed", 5)))
	print("START " + ", ".join(gangs.list.map(func(g: Gang) -> String: return "%s (%s) %.0f" % [g.name, g.style, g.bank])))
	for day in range(1, days + 1):
		print(_a_day(gangs, day))
		gangs.advance_day(Dice.new(day + 100))
	quit()


## One raid of a day, run to its end, and what it did: each band's bank before and after, the
## parties it sent, and what the Duke could field and had standing when it closed.
func _a_day(gangs: Gangs, day: int) -> String:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": day * 7, "day": day, "start_id": "cellar"})
	var d := RaidDirector.new(raid, MapDb.get_map("dunmere").presence, Dice.new(day * 7))
	d.bandits.gangs = gangs
	var before := {}
	for g in gangs.list:
		before[g.id] = g.bank
	d.populate()
	for second in int(raid.time_left()):
		d.tick(1.0, NOBODY)
		raid.advance(1.0)
	d.closing("cellar", RaidOutcome.EXTRACTED)
	var sent := {}
	var host_out := 0
	for b in d.bands:
		if b.gang_id >= 0 and not b.keeps_ground() and not b.in_hall:
			sent[b.gang_id] = int(sent.get(b.gang_id, 0)) + 1
		if b.faction == FactionDb.HOST and not b.keeps_ground():
			host_out += 1
	var line := "DAY %2d" % day
	for g in gangs.list:
		line += " | %s %.0f -> %.0f (%d parties)" % [g.name, float(before[g.id]), g.bank, int(sent.get(g.id, 0))]
	line += " | the Duke may field %.0f, has %.0f standing, sent %d parties in all" % [d.host.budget.most, d.host.standing(), host_out]
	gangs.apply(d.chronicle, Dice.new(day))
	return line
