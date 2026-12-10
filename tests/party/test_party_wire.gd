extends TestCase


func _pl(x := 1.5) -> Dictionary:
	return {"member": 1, "x": x, "y": 0.0, "z": -3.0, "yaw": 0.7, "pitch": 0.0, "vx": 0.0, "vz": 0.0, "crouch": false,
		"guard": false, "held": 0.0, "swing": 0, "phase": 0, "windup": 0.0, "pt": 0.0, "cut": "", "heavy": false, "reach": 2.2, "dead": false}


func _box(grid: Dictionary) -> Dictionary:
	return {"id": "smithy_toolbox", "kind": "toolbox", "x": 3.0, "z": 4.0, "lock": "", "where": "at the Smithy", "place": "smithy",
		"label": "a tool chest", "searched": false, "unlocked": false, "rifled": false, "born": 0.0, "grid": grid, "slots": [], "gear": []}


func when_a_message_is_encoded_and_decoded_then_it_comes_back_the_same() -> void:
	var res := PartyWire.decode(PartyWire.encode("pl", _pl()))
	expect(res.ok)
	expect_eq(res.kind, "pl")
	expect_near(res.payload.z, -3.0, 0.0001)


func when_a_message_has_an_unknown_kind_then_it_is_refused() -> void:
	var res := PartyWire.decode(JSON.stringify({"k": "give_me_gold", "p": {}}))
	expect_false(res.ok)
	expect_eq(res.error, "unknown kind")


func when_a_field_is_missing_then_it_is_refused() -> void:
	expect_false(PartyWire.decode(JSON.stringify({"k": "open", "p": {}})).ok)


func when_a_number_is_out_of_range_then_it_is_clamped() -> void:
	var res := PartyWire.decode(JSON.stringify({"k": "pl", "p": _pl(1e30)}))
	expect(res.ok)
	expect_near(res.payload.x, PartyWire.COORD_LIMIT, 0.001)


func when_an_id_has_strange_characters_then_it_is_refused() -> void:
	expect_false(PartyWire.decode(JSON.stringify({"k": "open", "p": {"container": "../../save", "keys": []}})).ok)


func when_a_clip_name_has_a_slash_then_it_is_kept_but_an_id_may_not() -> void:
	var pose := {"id": 3, "x": 0, "y": 0, "z": 0, "yaw": 0, "clip": "fm/sword_walk", "t": 0.2, "sp": 1.0, "g": false, "hp": 1.0, "parts": [1.0, 1.0, 0.5, 1.0, 1.0, 1.0, 0.0]}
	var res := PartyWire.decode(PartyWire.encode("men", {"poses": [pose]}))
	expect(res.ok)
	expect_eq(res.payload.poses[0].clip, "fm/sword_walk")
	expect_eq(res.payload.poses[0].parts.size(), Body.PARTS.size(), "his body comes over with him")
	expect(PartyWire.decode(PartyWire.encode("voice", {"id": 3, "line": "v_warrior_call"})).ok)
	expect_false(PartyWire.decode(PartyWire.encode("voice", {"id": 3, "line": "a/b"})).ok, "an id with a slash in it is refused")


func when_a_party_comes_then_its_herald_goes_over_with_the_voice_that_calls_it() -> void:
	var res := PartyWire.decode(PartyWire.encode("herald", {"faction": FactionDb.BANDITS, "x": 40.0, "z": -12.5, "voice": 7}))
	expect(res.ok)
	expect_eq(res.payload, {"faction": FactionDb.BANDITS, "x": 40.0, "z": -12.5, "voice": 7}, "the guests hear the party the host hears, where he hears it")
	expect_false(PartyWire.decode(PartyWire.encode("herald", {"faction": FactionDb.BANDITS, "x": 40.0, "z": -12.5})).ok, "none without a voice")


func when_a_partys_men_are_stood_up_then_only_the_men_go_over() -> void:
	var res := PartyWire.decode(PartyWire.encode("band", {"men": []}))
	expect(res.ok, "a party given its bodies is no party come: nothing of where to hear it")
	expect_eq(res.payload, {"men": []})


func when_one_entry_of_a_list_is_bad_then_the_whole_message_is_refused() -> void:
	var good := {"key": "osric", "id": "osric", "name": "Osric", "x": 1.0, "z": 2.0, "by": -1}
	var raid := {"member": 1, "map": "dunmere", "start": "cellar", "seed": 3, "day": 2, "duration": 600.0, "elapsed": 1.0, "turned": [],
		"boxes": [], "captives": [good], "men": [], "fallen": []}
	expect(PartyWire.decode(PartyWire.encode("raid", raid)).ok)
	raid.captives = [good, {"key": "osric"}]
	expect_false(PartyWire.decode(PartyWire.encode("raid", raid)).ok)


func when_a_list_is_too_long_then_it_is_refused() -> void:
	var ids := []
	for i in PartyWire.MAX_LIST + 1:
		ids.append("k%d" % i)
	expect_false(PartyWire.decode(PartyWire.encode("open", {"container": "c1", "keys": ids})).ok)


func when_items_name_something_unknown_then_the_message_is_refused() -> void:
	var bad := JSON.stringify({"k": "look", "p": {"member": 1, "name": "Wat", "rig": "sword", "slots": ["weapon"], "kit": [{"id": "dragon_egg"}]}})
	expect_false(PartyWire.decode(bad).ok)


func when_items_are_real_then_they_arrive_clean() -> void:
	var good := JSON.stringify({"k": "look", "p": {"member": 1, "name": "Wat", "rig": "sword", "slots": ["pack"], "kit": [{"id": "bandage", "n": 99}]}})
	var res := PartyWire.decode(good)
	expect(res.ok)
	expect_eq(res.payload.kit[0].n, 3, "stack count clamped to the stack size")


func when_a_container_is_sent_then_its_grid_comes_back_whole() -> void:
	var g := ItemGrid.new(4, 3)
	g.add(Item.make("bandage", 2))
	g.add(Item.make("arming_sword"))
	var res := PartyWire.decode(PartyWire.encode("box", _box(g.to_dict())))
	expect(res.ok)
	var back := ItemGrid.new(4, 3)
	back.load_from(res.payload.grid)
	expect_eq(back.count("bandage"), 2)
	expect_eq(back.count("arming_sword"), 1)


func when_a_grid_holds_something_unknown_then_the_container_is_refused() -> void:
	var grid := {"w": 4, "h": 3, "only": "", "entries": [{"item": {"id": "dragon_egg"}, "x": 0, "y": 0}]}
	expect_false(PartyWire.decode(PartyWire.encode("box", _box(grid))).ok)


func when_gear_goes_out_and_back_then_each_slot_keeps_its_item() -> void:
	var out := PartyWire.gear_out({"weapon": Item.make("arming_sword"), "head": Item.make("coif")})
	var back := PartyWire.gear_in(out.slots, out.kit)
	expect_eq((back.weapon as Item).id, "arming_sword")
	expect_eq((back.head as Item).id, "coif")


func when_text_has_control_characters_then_they_are_dropped() -> void:
	var res := PartyWire.decode(PartyWire.encode("say", {"who": "The Rooks", "line": "A horn\u0007 sounds", "faction": "host"}))
	expect(res.ok)
	expect_eq(res.payload.line, "A horn sounds")


func when_the_text_is_not_json_then_it_is_refused() -> void:
	expect_false(PartyWire.decode("{{{nope").ok)


func when_a_message_is_huge_then_it_is_refused() -> void:
	expect_false(PartyWire.decode("x".repeat(PartyWire.MAX_TEXT + 1)).ok)


func when_every_kind_is_listed_then_each_field_has_a_known_type() -> void:
	for kind in PartyWire.KINDS:
		_known_types(PartyWire.KINDS[kind], kind)


func _known_types(schema: Variant, where: String) -> void:
	if schema is Dictionary:
		for field in schema:
			_known_types(schema[field], where + "." + field)
	elif schema is Array:
		expect_eq((schema as Array).size(), 1, where + " lists one type")
		_known_types(schema[0], where + "[]")
	else:
		expect_has(PartyWire.WORDS, schema, where)


func when_a_hello_comes_from_another_version_then_it_is_refused() -> void:
	expect(PartyWire.decode(PartyWire.encode("hello", {"protocol": PartyWire.PROTOCOL, "name": "Wat"})).ok)
	var other := PartyWire.decode(PartyWire.encode("hello", {"protocol": PartyWire.PROTOCOL + 1, "name": "Wat"}))
	expect_false(other.ok)
	expect(str(other.error).contains("version"), str(other.error))


func when_a_fallen_body_is_sent_then_every_bone_comes_back() -> void:
	var pose := []
	for i in 12 + 12 * 7:
		pose.append(float(i) * 0.01)
	var res := PartyWire.decode(PartyWire.encode("corpse", {"id": 33, "pose": pose, "still": true}))
	expect(res.ok)
	expect_eq(res.payload.pose.size(), pose.size())
	expect_near(res.payload.pose[50], 0.5, 0.0001)


func when_a_man_has_no_body_then_his_pose_still_goes_over() -> void:
	var pose := {"id": 3, "x": 0, "y": 0, "z": 0, "yaw": 0, "clip": "", "t": 0.0, "sp": 1.0, "g": false, "hp": 1.0, "parts": []}
	expect(PartyWire.decode(PartyWire.encode("men", {"poses": [pose]})).ok)


func when_a_blow_goes_over_the_wire_then_the_part_it_crossed_goes_with_it() -> void:
	var p := {"man": 3, "zone": "arm", "dmg": 20.0, "heavy": false, "crushing": false, "unblockable": false, "kind": "cut", "stagger": 0.6, "pen": 0.0, "part": "left_arm", "cleave": true, "mix": [0.7, 0.0, 0.3], "crush": false, "drain": 0.0, "shield_wear": 2.0}
	var res := PartyWire.decode(PartyWire.encode("hit", p))
	expect(res.ok)
	expect_eq(res.payload.part, "left_arm")
	expect(res.payload.cleave, "and whether it is going on through him")


func when_a_host_says_a_raid_is_coming_then_the_message_carries_its_map() -> void:
	var d := PartyWire.decode(PartyWire.encode("loading", {"map": "dunmere"}))
	expect(d.ok, str(d.get("error", "")))
	expect_eq(d.payload.map, "dunmere")


func when_a_guest_says_it_has_built_the_raid_or_the_host_that_it_begins_then_the_message_needs_no_fields() -> void:
	for kind: String in ["loaded", "go"]:
		var d := PartyWire.decode(PartyWire.encode(kind, {}))
		expect(d.ok, "%s: %s" % [kind, str(d.get("error", ""))])
		expect_eq(d.kind, kind)
