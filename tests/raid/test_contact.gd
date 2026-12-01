extends TestCase


func when_a_sword_is_stopped_by_a_sword_then_it_rings() -> void:
	expect(Contact.rings("sword", "sword", false))
	expect(Contact.rings("mace", "estoc", false))


func when_a_blow_lands_on_a_shield_then_it_knocks() -> void:
	expect(not Contact.rings("sword", "sword", true), "a shield is boards, whatever is behind it")


func when_a_blow_is_stopped_by_a_haft_then_it_knocks() -> void:
	for hafted: String in ["axe", "spear", "halberd", "staff", "bill", "poleaxe"]:
		expect(not Contact.rings("sword", hafted, false), "a sword on the haft of %s" % hafted)


func when_a_cudgel_strikes_a_sword_then_it_knocks() -> void:
	expect(not Contact.rings("cudgel", "sword", false))
	expect(not Contact.rings("staff", "sword", false))


func when_a_blow_glances_off_harness_then_it_rings_unless_the_weapon_is_wood() -> void:
	expect(Contact.rings_on_harness("sword"))
	expect(not Contact.rings_on_harness("cudgel"))


func when_a_weapon_is_not_known_then_it_is_taken_for_steel() -> void:
	expect(Contact.rings("", "", false))
