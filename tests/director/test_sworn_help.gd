extends TestCase

const ORDER := FactionDb.THE_ORDER
const SULTAN := FactionDb.MAMLUKS
const OFF_ANY_BASE := 200.0    # metres out from the Order's base, away from the Sultan's
const INSIDE := 2.0            # metres inside the edge of a base's ground, or outside it


## A raid on Dunmere with both sides of the holy war on it and you sworn to the Order.
func _sworn_to_the_order() -> RaidDirector:
	var war := HolyWar.new()
	war.skip_to(ORDER, WarQuests.KILL_QUEST)
	return _director(war)


func _director(war: HolyWar) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 3, "day": 9, "start_id": "cellar", "minutes": 30.0})
	var d := RaidDirector.new(raid, {FactionDb.HOST: 0.0, FactionDb.BANDITS: 0.0, ORDER: 0.3, SULTAN: 0.3}, Dice.new(3))
	d.war.war = war
	d.populate()
	return d


func _of(d: RaidDirector, side: String, keeps_ground: bool) -> Array[Warband]:
	var out: Array[Warband] = []
	for b in d.live_bands():
		if b.faction == side and b.keeps_ground() == keeps_ground:
			out.append(b)
	return out


## Open country, off both bases' ground.
func _open_country(d: RaidDirector) -> Vector2:
	var ours := d.war.ground(ORDER).pos
	return ours + (ours - d.war.ground(SULTAN).pos).normalized() * OFF_ANY_BASE


## A place on the Order's ground, `inside` metres in from its edge (out past it, if less than 0).
func _by_the_edge(d: RaidDirector, inside: float) -> Vector2:
	var ground := d.war.ground(ORDER)
	return ground.pos + (ground.pos - d.war.ground(SULTAN).pos).normalized() * (ground.radius - inside)


func _you_fight(d: RaidDirector, foes: Warband, at: Vector2) -> void:
	foes.pos = at
	d.report_engaged(foes.id, true)


func _who_comes(d: RaidDirector, brawling := func(_b: Warband) -> bool: return false) -> Array:
	return SwornHelp.who_comes(d.bands, d.sworn, brawling, d.could_fight)


## The Order's party out on its errand and the Sultan's, both in open country, the Sultan's `apart`
## metres off and fighting you.
func _met_in_open_country(d: RaidDirector, apart: float) -> Array[Warband]:
	var friends: Warband = _of(d, ORDER, false)[0]
	var foes: Warband = _of(d, SULTAN, false)[0]
	friends.pos = _open_country(d)
	_you_fight(d, foes, friends.pos + Vector2(apart, 0))
	return [friends, foes]


func when_you_fight_near_a_party_of_your_side_then_it_comes_to_your_side() -> void:
	var d := _sworn_to_the_order()
	var met := _met_in_open_country(d, SwornHelp.WITHIN - 1.0)
	expect_eq(_who_comes(d), [met])


func when_your_fight_is_too_far_off_then_nobody_comes() -> void:
	var d := _sworn_to_the_order()
	_met_in_open_country(d, SwornHelp.WITHIN + 1.0)
	expect(_who_comes(d).is_empty())


func when_you_have_sworn_to_neither_side_then_nobody_comes() -> void:
	var d := _director(HolyWar.new())
	_met_in_open_country(d, SwornHelp.WITHIN - 1.0)
	expect(_who_comes(d).is_empty())


func when_the_party_of_your_side_is_in_a_fight_of_its_own_then_it_does_not_come() -> void:
	var d := _sworn_to_the_order()
	var met := _met_in_open_country(d, SwornHelp.WITHIN - 1.0)
	d.report_engaged(met[0].id, true)
	expect(_who_comes(d).is_empty())


func when_your_foe_is_fighting_another_party_then_it_is_no_fight_of_yours_to_come_to() -> void:
	var d := _sworn_to_the_order()
	var met := _met_in_open_country(d, SwornHelp.WITHIN - 1.0)
	expect(_who_comes(d, func(b: Warband) -> bool: return b == met[1]).is_empty())


func when_you_fight_just_off_your_sides_base_then_its_keepers_stay_on_their_ground() -> void:
	var d := _sworn_to_the_order()
	_of(d, ORDER, false)[0].pos = _open_country(d)
	for keeper in _of(d, ORDER, true):
		keeper.pos = _by_the_edge(d, INSIDE)
	_you_fight(d, _of(d, SULTAN, false)[0], _by_the_edge(d, -INSIDE))
	expect(_who_comes(d).is_empty(), "they fight nobody off their own ground, sworn to you or not")


func when_your_fight_comes_onto_your_sides_base_then_its_keepers_come_to_your_side() -> void:
	var d := _sworn_to_the_order()
	_of(d, ORDER, false)[0].pos = _open_country(d)
	var foes: Warband = _of(d, SULTAN, false)[0]
	_you_fight(d, foes, _by_the_edge(d, INSIDE))
	var keepers := _of(d, ORDER, true)
	for keeper in keepers:
		keeper.pos = _by_the_edge(d, INSIDE * 2.0)
	expect_eq(_who_comes(d), keepers.map(func(keeper: Warband) -> Array: return [keeper, foes]))
