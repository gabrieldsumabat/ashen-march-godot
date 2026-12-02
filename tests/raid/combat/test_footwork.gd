extends TestCase


func when_a_man_picks_his_footwork_then_each_intention_comes_about_as_often_as_its_share() -> void:
	var dice := Dice.new(5)
	var counts := {}
	var n := 4000
	for i in n:
		var f := Footwork.pick(dice)
		counts[f.intent] = int(counts.get(f.intent, 0)) + 1
	expect_near(float(counts.hold) / n, 0.2, 0.03)
	expect_near(float(counts.drift) / n, 0.4, 0.03)
	expect_near(float(counts["in"]) / n, 0.18, 0.03)
	expect_near(float(counts.out) / n, 0.12, 0.03)
	expect_near(float(counts.rush) / n, 0.1, 0.03)


func when_he_holds_then_he_keeps_his_pace_and_only_a_drift_turns_him_about() -> void:
	var dice := Dice.new(9)
	for i in 500:
		var f := Footwork.pick(dice)
		if f.intent == "hold":
			expect_eq(float(f.pace), -1.0, "holding keeps his pace")
		else:
			expect(float(f.pace) > 0.0, f.intent)
		if f.turn:
			expect_eq(f.intent, "drift")
		expect(float(f.beat) > 0.0 and float(f.beat) <= 1.6, "%s held for %s s" % [f.intent, f.beat])


func when_he_rushes_then_he_is_quicker_than_when_he_stalks() -> void:
	var slowest_rush := INF
	var fastest_stalk := 0.0
	var dice := Dice.new(2)
	for i in 1000:
		var f := Footwork.pick(dice)
		if f.intent == "rush":
			slowest_rush = minf(slowest_rush, float(f.pace))
		elif f.intent == "drift" and float(f.beat) > 0.8:
			fastest_stalk = maxf(fastest_stalk, float(f.pace))
	expect(slowest_rush > fastest_stalk, "%f > %f" % [slowest_rush, fastest_stalk])
