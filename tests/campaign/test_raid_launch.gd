extends TestCase


func when_a_raid_is_launched_then_its_director_knows_what_the_campaign_knows() -> void:
	var c := Campaign.new_game(3)
	c.war.skip_to(FactionDb.THE_ORDER, WarQuests.KILL_QUEST)
	c.world.notice.level = 40.0
	var l := RaidLaunch.begin(c, "dunmere", "south_ford", 11)
	expect(l.director.bandits.gangs == c.world.gangs, "the campaign's gangs")
	expect(l.director.host.notice == c.world.notice, "the Host's notice of you")
	expect(l.director.war.war == c.war, "the holy war")
	expect(FactionDb.THE_ORDER in l.director.lets_be, "the Order lets you be")
	expect_false(FactionDb.MAMLUKS in l.director.lets_be)
	expect(FactionDb.MAMLUKS in l.director.hostile, "and the Sultan's men are your enemies")
	expect_false(l.director.bands.is_empty(), "populated")
	expect_eq(l.raid.start_id, "south_ford")


func when_ghost_is_taken_then_witnesses_count_for_half() -> void:
	var c := Campaign.new_game(3)
	c.progress.level = 30
	for id in ["soft_step", "soft_step", "soft_step", "light_fingers", "light_fingers", "light_fingers", "low_profile", "low_profile", "fleet", "fleet", "ghost"]:
		c.progress.take(id)
	expect(c.progress.mods().ghost, "Ghost taken")
	expect_near(RaidLaunch.begin(c, "dunmere", "south_ford", 11).director.host.witness_share, 0.5, 0.001)


func when_the_casket_quest_is_in_hand_then_the_casket_lies_where_it_was_hidden_and_nowhere_before() -> void:
	var c := Campaign.new_game(3)
	var before := RaidLaunch.begin(c, "dunmere", "cellar", 11)
	for box: RaidContainer in before.raid.containers.values():
		expect_eq(box.grid.count(WarQuests.CASKET), 0, box.id)
	c.war.skip_to(FactionDb.THE_ORDER, WarQuests.CASKET_QUEST)
	var sought := RaidLaunch.begin(c, "dunmere", "cellar", 11)
	var hide := WarPlaces.hiding_container(sought.raid, c.war.hiding_place)
	expect_eq(hide.grid.count(WarQuests.CASKET), 1, "in %s" % hide.id)
	expect(hide.pos.distance_to(MapDb.zone_in(sought.raid.map, c.war.hiding_place).pos) <= float(MapDb.zone_in(sought.raid.map, c.war.hiding_place).radius))
	c.stash.add(Item.make(WarQuests.CASKET))
	var kept := RaidLaunch.begin(c, "dunmere", "cellar", 11)
	expect_eq(WarPlaces.hiding_container(kept.raid, c.war.hiding_place).grid.count(WarQuests.CASKET), 0, "it lies in the cellar: there is not another")


func when_the_casket_may_be_hidden_in_a_place_then_that_place_has_somewhere_to_hide_it() -> void:
	var raid := RaidLaunch.begin(Campaign.new_game(3), "dunmere", "cellar", 11).raid
	for place: String in HolyWar.HIDING_PLACES:
		var hide := WarPlaces.hiding_container(raid, place)
		expect(hide != null, place)
		if hide:
			expect_eq(hide.lock_key, "", "%s: no key should stand between you and it" % place)


func when_a_quest_sends_you_for_a_thing_then_it_lies_in_its_place_until_it_is_handed_in() -> void:
	var c := Campaign.new_game(3)
	c.war.skip_to(FactionDb.MAMLUKS, 2)
	var l := RaidLaunch.begin(c, "dunmere", "cellar", 11)
	expect_eq(l.raid.container("abbey_cellarer_chest").grid.count("abbey_keys"), 1)
	expect_eq(l.raid.container("sultan_lines_coffer").grid.count("emir_standard"), 0, "nobody has asked for the standard")
	expect(WarPlaces.lay(l.raid, c.war, c.owned).is_empty(), "it is not laid twice")
	c.war.hand_in(FactionDb.MAMLUKS)
	c.war.take(FactionDb.MAMLUKS)
	var next := RaidLaunch.begin(c, "dunmere", "cellar", 12)
	expect_eq(next.raid.container("abbey_cellarer_chest").grid.count("abbey_keys"), 0)
	expect_eq(next.raid.container("sacristy_chest").grid.count("sacristans_book"), 1)
	expect_eq(next.raid.container("sacristy_chest").lock_key, "sacristy_key")


func when_options_are_given_then_the_raid_follows_them() -> void:
	var c := Campaign.new_game(3)
	var l := RaidLaunch.begin(c, "dunmere", "mill_road", 11, {"minutes": 3.0, "party": 2, "units": ["levy", "raider"]})
	expect_near(l.raid.duration, 180.0, 0.01)
	expect_eq(l.director.party_size, 2)
	for b in l.director.bands:
		for u in b.units:
			expect(u in ["levy", "raider"], "only what can be built: " + u)


func when_the_same_seed_is_launched_twice_then_the_raid_is_the_same() -> void:
	var a := RaidLaunch.begin(Campaign.new_game(3), "dunmere", "south_ford", 21)
	var b := RaidLaunch.begin(Campaign.new_game(3), "dunmere", "south_ford", 21)
	expect_eq(a.raid.containers.keys(), b.raid.containers.keys())
	expect_eq(a.director.bands.size(), b.director.bands.size())


func when_maps_are_asked_for_then_only_built_ones_can_be_raided() -> void:
	var built := MapDb.built()
	expect("dunmere" in built)
	expect_false("abbey" in built, "not built in 3D yet")


func when_you_go_up_with_no_weapon_then_you_carry_the_cellar_s_rough_hatchet() -> void:
	var c := Campaign.new_game(3)
	c.loadout.unequip("weapon")
	RaidLaunch.begin(c, "dunmere", "south_ford", 11)
	expect_eq(c.loadout.item_in("weapon").id, "rough_hatchet")
	expect_eq(c.loadout.weapon_rig(), "axe", "a real axe in your hand")


func when_you_go_up_armed_then_your_own_weapon_stays_in_your_hand() -> void:
	var c := Campaign.new_game(3)
	var sword := c.loadout.item_in("weapon")
	RaidLaunch.begin(c, "dunmere", "south_ford", 11)
	expect(c.loadout.item_in("weapon") == sword)
