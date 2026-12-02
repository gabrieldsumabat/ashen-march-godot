extends TestCase


## A new game past its first step: you have been up and got out.
func _camp() -> Campaign:
	var c := Campaign.new_game(1)
	c.quests.done["m_first_light"] = true
	return c


func _kinds(list: Array) -> Array:
	return list.map(func(e: Dictionary) -> String: return "%s:%s" % [e.kind, e.id])


func when_a_quest_is_ready_then_it_comes_first_in_ready_now() -> void:
	var c := _camp()
	c.larder = 40.0
	c.stash.add(Item.make("timber", 4))
	c.stash.add(Item.make("nails", 4))
	var ready := CampAgenda.ready_now(c)
	expect_false(ready.is_empty())
	expect_eq("%s:%s" % [ready[0].kind, ready[0].id], "claim:m_mouths", "the first thing ready")


func when_a_work_has_all_it_needs_then_it_can_be_built_now() -> void:
	var c := _camp()
	c.stash.add(Item.make("timber", 4))
	c.stash.add(Item.make("nails", 4))
	expect("work:shelves" in _kinds(CampAgenda.ready_now(c)))


func when_the_cart_frame_is_one_nail_short_then_it_is_nearly_ready_and_says_what() -> void:
	var c := _camp()
	c.stash.add(Item.make("timber", 4))
	c.stash.add(Item.make("timber", 4))
	c.stash.add(Item.make("nails", 5))
	var frame: Array = CampAgenda.nearly(c).filter(func(e: Dictionary) -> bool: return e.kind == "cart")
	expect_eq(frame.size(), 1, "one nearly-ready cart frame")
	expect_eq(frame[0].missing, {"nails": 1}, "what the cart frame still lacks")


func when_the_cart_needs_timber_then_timber_is_on_the_list_with_the_cart_named() -> void:
	var timber: Array = CampAgenda.to_bring_back(_camp()).filter(func(e: Dictionary) -> bool: return e.get("item", "") == "timber" and not e.found)
	expect_eq(timber.size(), 1, "timber for the cart is on the list once")
	expect("the cart's frame" in timber[0]["for"], str(timber[0]["for"]))


func when_a_quest_wants_kills_then_it_is_an_errand_up_there() -> void:
	var errands: Array = CampAgenda.to_bring_back(_camp()).filter(func(e: Dictionary) -> bool: return e.has("errand"))
	expect(errands.any(func(e: Dictionary) -> bool: return "Teeth" in e["for"]), str(errands))
