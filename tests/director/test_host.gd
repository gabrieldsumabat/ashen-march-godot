extends TestCase


func _director(seed_value := 3) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 1, "start_id": "south_ford", "minutes": 18.0})
	var d := RaidDirector.new(raid, {"host": 1.0, "bandits": 1.0, "order": 0.0, "beasts": 0.0}, Dice.new(seed_value))
	d.populate()
	return d


func when_the_host_sends_men_then_they_are_small_squads_without_levies() -> void:
	var d := _director()
	for i in 30:
		var b := d.make_band("host")
		expect(b.units.size() >= 2 and b.units.size() <= 3, str(b.units))
		expect_false("levy" in b.units, str(b.units))


func when_a_host_squad_meets_a_bandit_party_off_the_map_then_it_wins_more_often_than_not() -> void:
	var wins := 0
	var fights := 200
	for i in fights:
		var d := _director(i)
		var host := d.make_band("host")
		var bandits := d.make_gang_band(d.gangs.list[i % d.gangs.list.size()])
		if d.resolve_fight(host, bandits) == host:
			wins += 1
	expect(wins > fights * 0.55, "the Host won %d of %d" % [wins, fights])


func when_a_host_man_is_armed_then_he_wears_mail_or_plates_and_a_helm() -> void:
	for i in 10:
		var kit := UnitKits.roll("raider", Dice.new(i), UnitKits.faction_kit("host", "raider"))
		expect((kit.body as Item).id in ["mail_hauberk", "brigandine"], (kit.body as Item).id)
		expect(kit.has("head"))


func when_a_squad_holds_a_gate_then_the_way_out_shows_amber_but_stays_open() -> void:
	var d := _director(5)
	var b := d.make_band("host")
	b.strategy = "hold_gate"
	b.set_objective("gate")
	b.pos = d.hub()
	d._add(b)
	for i in 120:
		d.step()
		b.pos = b.pos.move_toward(b.dest, 6.0) if b.has_dest else b.pos
	expect(b.gate != "", "it found a gate")
	expect_eq(str(d.raid.held_exits.get(b.gate, "")), "host")
	var carrier := {"coin": 999, "keys": ["undercroft_key", "postern_key"], "heavy": false}
	var st := d.raid.exit_state(b.gate, carrier)
	if d.raid._exit_by_rule(b.gate, carrier).state != "closed":
		expect_eq(st.state, "conditional")
		expect(str(st.reason).contains("held by the Duke's Host"), str(st.reason))


func when_parties_take_gates_then_none_holds_the_road_you_came_in_by() -> void:
	for s in 20:
		var d := _director(s)
		for i in 6:
			var b := d.make_band("host")
			b.pos = d.hub()
			d._add(b)
			b.gate = d.free_gate(b)
			expect(b.gate != "south_ford", "seed %d" % s)


func when_the_host_loses_men_on_a_map_then_it_weakens_there_and_the_others_rise() -> void:
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	var host := w.strength("dunmere", "host")
	var bandits := w.strength("dunmere", "bandits")
	var r := RaidResult.new()
	r.map_id = "dunmere"
	for i in 8:
		r.chronicle.append({"kind": "death", "faction": "host", "who": "host", "unit": "marauder", "rank": "", "name": "", "by": "gang:2"})
	w.on_raid(r, 0)
	expect(w.strength("dunmere", "host") < host)
	expect(w.strength("dunmere", "bandits") > bandits)


func when_the_days_pass_then_the_host_grows_stronger() -> void:
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	var start := w.strength("dunmere", "host")
	for day in range(2, 20):
		w.advance_day(day, Dice.new(day))
	expect(w.strength("dunmere", "host") > start + 0.1)
