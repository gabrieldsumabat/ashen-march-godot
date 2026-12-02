extends TestCase


## A raid on Dunmere; notice: how well the Host knows you (HostNotice level), 0 for not at all.
func _director(seed_value := 3, notice := 0.0) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 1, "start_id": "south_ford", "minutes": 18.0})
	var d := RaidDirector.new(raid, {FactionDb.HOST: 1.0, FactionDb.BANDITS: 1.0, FactionDb.THE_ORDER: 0.0}, Dice.new(seed_value))
	if notice > 0.0:
		d.host.notice = HostNotice.new()
		d.host.notice.level = notice
	d.populate()
	return d


func when_the_host_does_not_know_you_yet_then_it_sends_a_levy_or_two_roaming() -> void:
	var d := _director()
	for i in 30:
		var b := d.make_band(FactionDb.HOST)
		expect(b.units.size() >= 1 and b.units.size() <= 2, str(b.units))
		expect(b.units.all(func(u: String) -> bool: return u == "levy"), str(b.units))
		expect_eq(b.strategy, "patrol_line", "roaming")


func when_you_have_hurt_the_host_then_it_sends_its_squads_but_no_knight_until_it_hunts_you() -> void:
	var armed := _director(3, 20.0)
	var watched := _director(3, 40.0)
	var hunting := _director(3, 60.0)
	var squads := 0
	var knights := {"armed": 0, "watched": 0, "hunted": 0}
	for i in 60:
		var a := armed.make_band(FactionDb.HOST)
		if "raider" in a.units or "halberdier" in a.units:
			squads += 1
		knights.armed += int("knight" in a.units)
		knights.watched += int("knight" in watched.make_band(FactionDb.HOST).units)
		knights.hunted += int("knight" in hunting.make_band(FactionDb.HOST).units)
	expect(squads > 0, "armed, its squads come")
	expect_eq(knights.armed + knights.watched, 0, "no knight before it hunts you")
	expect(knights.hunted > 0, "hunting you, its household knights come")


func when_a_host_squad_meets_a_bandit_party_off_the_map_then_it_wins_more_often_than_not() -> void:
	var wins := 0
	var fights := 200
	for i in fights:
		var d := _director(i, 20.0)   # armed against you: its squads, not its levies
		var host := d.make_band(FactionDb.HOST, "squad")
		var bandits := d.bandits.make_gang_band(d.bandits.gangs.list[i % d.bandits.gangs.list.size()])
		if d.resolve_fight(host, bandits) == host:
			wins += 1
	expect(wins > fights * 0.55, "the Host won %d of %d" % [wins, fights])


func when_the_host_hunts_you_then_its_men_at_arms_wear_mail_and_a_helm() -> void:
	for i in 10:
		var kit := UnitKits.roll("raider", Dice.new(i), UnitKits.faction_kit(FactionDb.HOST, "raider", 3))   # hunting you: its men-at-arms in mail
		expect((kit.body as Item).id in ["mail_hauberk", "brigandine"], (kit.body as Item).id)
		expect(kit.has("head"), "seed %d: no helm" % i)


func when_a_squad_holds_a_gate_then_the_way_out_shows_amber_but_stays_open() -> void:
	var d := _director(5)
	var b := d.make_band(FactionDb.HOST)
	b.strategy = "hold_gate"
	b.set_objective(HoldGateObjective.KIND)
	b.pos = d.hub()
	d.add(b)
	for i in 120:
		d.step()
		b.pos = b.pos.move_toward(b.dest, 6.0) if b.has_dest else b.pos
	expect(b.gate != "", "it found a gate")
	expect_eq(str(d.raid.held_exits.get(b.gate, "")), FactionDb.HOST)
	var carrier := {"coin": 999, "keys": ["undercroft_key", "postern_key"], "heavy": false}
	var st := d.raid.exit_state(b.gate, carrier)
	if d.raid._exit_by_rule(b.gate, carrier).state != "closed":
		expect_eq(st.state, "conditional")
		expect(str(st.reason).contains("held by the Duke's Host"), str(st.reason))


func when_parties_take_gates_then_none_holds_the_road_you_came_in_by() -> void:
	for s in 20:
		var d := _director(s)
		for i in 6:
			var b := d.make_band(FactionDb.HOST)
			b.pos = d.hub()
			d.add(b)
			b.gate = d.free_gate(b)
			expect(b.gate != "south_ford", "seed %d" % s)


## The Host no longer grows by the calendar or bleeds by its losses: it is as strong as it knows you
## to be (HostNotice).
func when_the_days_pass_quietly_then_the_host_grows_no_stronger() -> void:
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	var start := float(w.presence_for_raid("dunmere", 1).host)
	for day in range(2, 20):
		w.advance_day(day, Dice.new(day))
	expect_near(float(w.presence_for_raid("dunmere", 20).host), start, 0.001)
