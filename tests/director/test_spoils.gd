extends TestCase

const NOBODY: Array[Vector2] = [Vector2(69, 69)]
const FIELD := Vector2(10, 10)


## A raid with one party of the Host that has just won a fight at FIELD, where two men lie: one in
## mail with a sword, one with only his pockets.
func _won(objective := "patrol") -> Array:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, {"host": 1.0}, Dice.new(21))
	var b := d.make_band("host")
	b.set_objective(objective)
	b.pos = FIELD
	d._add(b)
	var gear := {"weapon": Item.make("arming_sword"), "body": Item.make("mail_hauberk"), "head": Item.make("kettle_helm")}
	var pockets: Array[Item] = [Item.make("bread"), Item.make("bandage")]
	raid.add_body(FIELD + Vector2(1, 0), pockets, "Levy", gear)
	var poor: Array[Item] = [Item.make("rope")]
	raid.add_body(FIELD + Vector2(-2, 1), poor, "Levy", {})
	d.after_fight(b, FIELD, raid.elapsed - 1.0)
	return [d, b, raid]


func _run(d: RaidDirector, seconds: int) -> void:
	for i in seconds:
		d.tick(1.0, NOBODY)
		d.raid.advance(1.0)


func when_a_party_wins_a_fight_then_it_strips_the_dead_before_anything_else() -> void:
	var s := _won()
	var b: Warband = s[1]
	expect_eq(b.objective_kind(), "strip")


func when_the_dead_are_stripped_then_it_goes_piece_by_piece_and_the_best_first() -> void:
	var s := _won()
	var b: Warband = s[1]
	_run(s[0], 2)
	expect(b.loot.size() <= b.alive_count(), "no more than a piece a man so soon: %d" % b.loot.size())
	_run(s[0], 4)
	expect(b.loot.size() > 0, "it has started")
	var first: Item = b.loot[0]
	expect_eq(first.id, "mail_hauberk", "the most valuable piece comes off first")


func when_the_bodies_are_bare_then_it_leaves_with_what_it_took() -> void:
	var s := _won()
	var b: Warband = s[1]
	_run(s[0], 40)
	expect(b.loot.size() >= 3, "%d pieces" % b.loot.size())
	expect(b.objective_kind() == "leave" or b.left, b.objective_kind())


func when_it_can_carry_no_more_then_it_leaves_the_rest_on_the_bodies() -> void:
	var s := _won()
	var b: Warband = s[1]
	var raid: RaidState = s[2]
	var none: Array[Item] = []
	for i in 4:   # more mail than a squad can carry off
		raid.add_body(FIELD + Vector2(i, 2), none, "Raider", {"body": Item.make("mail_hauberk"), "legs": Item.make("mail_chausses")})
	_run(s[0], 90)
	expect(StripObjective.full(b) or b.left, "it filled up")
	var left_behind := 0
	for c: RaidContainer in raid.containers.values():
		if c.kind == "body":
			left_behind += c.grid.items().size() + c.gear.size()
	expect(left_behind > 0, "something stays for you")


func when_a_body_holds_a_quest_piece_then_the_strippers_leave_it() -> void:
	var s := _won()
	var raid: RaidState = s[2]
	var seal: Array[Item] = [Item.make("tom_seal")]
	var id := raid.add_body(FIELD, seal, "Black Tom", {})
	_run(s[0], 60)
	expect_eq(raid.container(id).grid.count("tom_seal"), 1)


func when_the_party_holds_a_post_then_it_goes_back_to_it_after() -> void:
	var s := _won("guard")
	var b: Warband = s[1]
	_run(s[0], 60)
	expect_eq(b.objective_kind(), "guard")
	expect(b.loot.size() > 0)


func when_a_fight_is_settled_far_off_then_the_winner_strips_the_field() -> void:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, {"host": 1.0, "bandits": 1.0}, Dice.new(4))
	var a := d.make_band("host")
	var c := d.make_band("bandits")
	a.pos = Vector2(-40, -40)
	c.pos = Vector2(-45, -40)
	d._add(a)
	d._add(c)
	var winner := d.resolve_fight(a, c)
	expect_eq(winner.objective_kind(), "strip")
	expect_eq(winner.strip_at, (c if winner == a else a).pos)


func when_wolves_win_a_fight_then_they_do_not_strip() -> void:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, {"beasts": 1.0}, Dice.new(4))
	var w := d.make_band("beasts")
	d._add(w)
	var before := w.objective_kind()
	d.after_fight(w, Vector2.ZERO, 0.0)
	expect_eq(w.objective_kind(), before)
