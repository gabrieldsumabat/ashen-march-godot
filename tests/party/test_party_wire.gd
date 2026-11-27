extends TestCase


func when_a_message_is_encoded_and_decoded_then_it_comes_back_the_same() -> void:
	var res := PartyWire.decode(PartyWire.encode("pos", {"x": 1.5, "y": 0.0, "z": -3.0, "yaw": 0.7}))
	expect(res.ok)
	expect_eq(res.kind, "pos")
	expect_near(res.payload.z, -3.0, 0.0001)


func when_a_message_has_an_unknown_kind_then_it_is_refused() -> void:
	var res := PartyWire.decode(JSON.stringify({"k": "give_me_gold", "p": {}}))
	expect_false(res.ok)
	expect_eq(res.error, "unknown kind")


func when_a_field_is_missing_then_it_is_refused() -> void:
	expect_false(PartyWire.decode(JSON.stringify({"k": "open", "p": {}})).ok)


func when_a_number_is_out_of_range_then_it_is_clamped() -> void:
	var res := PartyWire.decode(JSON.stringify({"k": "pos", "p": {"x": 1e30, "y": 0, "z": 0, "yaw": 0}}))
	expect(res.ok)
	expect_near(res.payload.x, PartyWire.COORD_LIMIT, 0.001)


func when_an_id_has_strange_characters_then_it_is_refused() -> void:
	expect_false(PartyWire.decode(JSON.stringify({"k": "open", "p": {"container": "../../save"}})).ok)


func when_items_name_something_unknown_then_the_message_is_refused() -> void:
	var bad := JSON.stringify({"k": "put", "p": {"container": "c2_sack", "items": [{"id": "dragon_egg"}]}})
	expect_false(PartyWire.decode(bad).ok)


func when_items_are_real_then_they_arrive_clean() -> void:
	var good := JSON.stringify({"k": "put", "p": {"container": "c2_sack", "items": [{"id": "bandage", "n": 99}]}})
	var res := PartyWire.decode(good)
	expect(res.ok)
	expect_eq(res.payload.items[0].n, 3, "stack count clamped to the stack size")


func when_the_text_is_not_json_then_it_is_refused() -> void:
	expect_false(PartyWire.decode("{{{nope").ok)


func when_a_message_is_huge_then_it_is_refused() -> void:
	expect_false(PartyWire.decode("x".repeat(PartyWire.MAX_TEXT + 1)).ok)


func when_every_kind_is_listed_then_each_field_has_a_known_type() -> void:
	for kind in PartyWire.KINDS:
		for field in PartyWire.KINDS[kind]:
			expect_has(["name", "id", "int", "float", "items"], PartyWire.KINDS[kind][field], "%s.%s" % [kind, field])


func when_a_hello_comes_from_another_version_then_it_is_refused() -> void:
	expect(PartyWire.decode(PartyWire.encode("hello", {"protocol": PartyWire.PROTOCOL, "name": "Wat"})).ok)
	var other := PartyWire.decode(PartyWire.encode("hello", {"protocol": PartyWire.PROTOCOL + 1, "name": "Wat"}))
	expect_false(other.ok)
	expect(str(other.error).contains("version"), str(other.error))
