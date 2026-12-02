extends TestCase


func _line(lines: Array[Dictionary], what: String) -> Dictionary:
	for line in lines:
		if line.what == what:
			return line
	return {}


func when_you_would_go_up_with_nothing_then_every_lack_is_named() -> void:
	var lines := ReadyCheck.of(Loadout.new(), Body.new())
	expect_eq(_line(lines, "Weapon").state, ReadyCheck.WARN, "the hatchet is something")
	expect_eq(_line(lines, "Harness").state, ReadyCheck.BAD)
	expect_eq(_line(lines, "Dressings").state, ReadyCheck.BAD)
	expect_eq(_line(lines, "Food and drink").state, ReadyCheck.WARN)
	expect_eq(_line(lines, "Room").state, ReadyCheck.WARN)
	expect_eq(_line(lines, "Your body").state, ReadyCheck.GOOD)
	expect_eq(ReadyCheck.worst(lines), ReadyCheck.BAD)


func when_a_weapon_is_in_hand_then_the_line_names_it() -> void:
	var loadout := Loadout.new()
	var sword := _any("weapon")
	loadout.equip(sword, "weapon")
	var line := _line(ReadyCheck.of(loadout, null), "Weapon")
	expect_eq(line.state, ReadyCheck.GOOD)
	expect(str(line.says).begins_with(sword.display_name()), str(line.says))


func when_some_of_the_harness_is_missing_then_the_bare_parts_are_named() -> void:
	var loadout := Loadout.new()
	loadout.equip(_any("body"), "body")
	var line := _line(ReadyCheck.of(loadout, null), "Harness")
	expect_eq(line.state, ReadyCheck.WARN)
	expect(str(line.says).contains("head") and str(line.says).contains("legs") and not str(line.says).contains("body"), str(line.says))


func when_a_part_of_you_is_hurt_then_the_body_line_names_it() -> void:
	var body := Body.new()
	body.hp["left_arm"] = body.max_hp["left_arm"] * 0.5
	var line := _line(ReadyCheck.of(Loadout.new(), body), "Your body")
	expect_eq(line.state, ReadyCheck.WARN)
	expect(str(line.says).contains("left arm"), str(line.says))


func when_you_are_bleeding_then_the_body_line_says_to_get_tended_first() -> void:
	var body := Body.new()
	body.light["chest"] = 1
	expect_eq(_line(ReadyCheck.of(Loadout.new(), body), "Your body").state, ReadyCheck.BAD)


func when_no_body_is_given_then_there_is_no_line_for_it() -> void:
	expect(_line(ReadyCheck.of(Loadout.new(), null), "Your body").is_empty())


func when_every_line_is_good_then_the_whole_check_is() -> void:
	var good: Array[Dictionary] = [{"what": "a", "state": ReadyCheck.GOOD, "says": ""}]
	expect_eq(ReadyCheck.worst(good), ReadyCheck.GOOD)
	good.append({"what": "b", "state": ReadyCheck.WARN, "says": ""})
	expect_eq(ReadyCheck.worst(good), ReadyCheck.WARN)


## Some item of a category, whatever the data calls it.
func _any(category: String) -> Item:
	for id: String in ItemDb.ITEMS:
		if ItemDb.category(id) == category:
			return Item.make(id)
	return null
