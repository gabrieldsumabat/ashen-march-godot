extends TestCase


func when_a_raid_is_launched_then_its_director_knows_what_the_campaign_knows() -> void:
	var c := Campaign.new_game(3)
	c.standing.deed(FactionDb.THE_ORDER, 40)
	c.world.notice.level = 40.0
	var l := RaidLaunch.begin(c, "dunmere", "south_ford", 11)
	expect(l.director.bandits.gangs == c.world.gangs, "the campaign's gangs")
	expect(l.director.host.notice == c.world.notice, "the Host's notice of you")
	expect(FactionDb.THE_ORDER in l.director.lets_be, "the Order lets you be")
	expect_false(FactionDb.MAMLUKS in l.director.lets_be)
	expect_false(l.director.bands.is_empty(), "populated")
	expect_eq(l.raid.start_id, "south_ford")


func when_ghost_is_taken_then_witnesses_count_for_half() -> void:
	var c := Campaign.new_game(3)
	c.progress.level = 30
	for id in ["soft_step", "soft_step", "soft_step", "light_fingers", "light_fingers", "light_fingers", "low_profile", "low_profile", "fleet", "fleet", "ghost"]:
		c.progress.take(id)
	expect(c.progress.mods().ghost, "Ghost taken")
	expect_near(RaidLaunch.begin(c, "dunmere", "south_ford", 11).director.host.witness_share, 0.5, 0.001)


func when_the_church_is_not_fought_over_then_the_casket_is_not_there() -> void:
	var c := Campaign.new_game(3)
	var quiet := RaidLaunch.begin(c, "dunmere", "south_ford", 11)
	expect(quiet.raid.spent.has("gilded_casket"), "nobody fights over Dunmere's church on day 1")
	var fought := RaidLaunch.begin(c, "dunmere", "south_ford", 11, {"church_holder": FactionDb.THE_ORDER})
	expect_false(fought.raid.spent.has("gilded_casket"), "it lies in the church while they fight for it")
	expect_eq(fought.director.church.holder, FactionDb.THE_ORDER)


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
	expect_eq(a.raid.road_open, b.raid.road_open)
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
