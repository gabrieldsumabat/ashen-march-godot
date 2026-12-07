extends TestCase


func when_a_part_is_named_for_its_swing_then_the_swing_is_read_from_the_name() -> void:
	expect_near(DoorSwing.opens_by_name("door0_m95"), deg_to_rad(-95.0), 0.001)
	expect_near(DoorSwing.opens_by_name("gate1_p100"), deg_to_rad(100.0), 0.001)
	expect_eq(DoorSwing.opens_by_name("cottage_planks"), 0.0)
	expect_eq(DoorSwing.opens_by_name("burnt_stone_house"), 0.0)


func when_a_shut_door_is_used_then_it_swings_open_and_stops_there() -> void:
	var door := DoorSwing.new(deg_to_rad(-95.0))
	door.use()
	expect(door.step(0.1) < 0.0, "it has started to open")
	expect(door.moving())
	for moment in 30:
		door.step(0.1)
	expect_near(door.turn, deg_to_rad(-95.0), 0.001)
	expect_false(door.moving())


func when_an_open_door_is_used_then_it_swings_shut() -> void:
	var door := DoorSwing.new(deg_to_rad(100.0))
	door.stand(true)
	expect_near(door.turn, deg_to_rad(100.0), 0.001)
	door.use()
	for moment in 30:
		door.step(0.1)
	expect_near(door.turn, 0.0, 0.001)


func when_a_door_is_used_on_its_way_then_it_turns_back_from_where_it_is() -> void:
	var door := DoorSwing.new(deg_to_rad(-95.0))
	door.use()
	door.step(0.2)
	var part_way := door.turn
	door.use()
	expect(door.step(0.05) > part_way, "it is coming back")


func when_a_shut_door_is_thrown_open_then_it_swings_the_way_it_is_pushed() -> void:
	var door := DoorSwing.new(deg_to_rad(-95.0))
	door.use(1.0)
	expect_near(door.opens, deg_to_rad(95.0), 0.001, "pushed to the left, though hung to open right")
	door.use()
	door.use(-1.0)
	expect_near(door.opens, deg_to_rad(-95.0), 0.001)


func when_an_open_door_is_shut_then_it_keeps_the_side_it_opened_to() -> void:
	var door := DoorSwing.new(deg_to_rad(-95.0))
	door.use(1.0)
	door.use(-1.0)
	expect_false(door.open)
	expect_near(door.opens, deg_to_rad(95.0), 0.001)
