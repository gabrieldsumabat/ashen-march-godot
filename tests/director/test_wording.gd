extends TestCase


func when_a_name_starts_with_the_then_mid_sentence_it_is_lower_case() -> void:
	expect_eq(Wording.mid("The Old Road"), "the Old Road")
	expect_eq(Wording.mid("West Camp"), "West Camp")


func when_a_noun_starts_with_a_vowel_then_it_takes_an() -> void:
	expect_eq(Wording.a("iron-bound chest"), "an iron-bound chest")
	expect_eq(Wording.a("sack"), "a sack")


func when_the_log_says_something_then_it_starts_with_a_capital() -> void:
	expect_eq(Wording.sentence("the Hill Bandits lose heart and run."), "The Hill Bandits lose heart and run.")


func when_bandits_come_for_medicine_then_the_log_says_medicine_not_physic() -> void:
	expect_eq(FactionDb.seeking("physic"), "medicine")
	expect_eq(FactionDb.called(FactionDb.BANDITS), "the Hill Bandits")


func when_a_chest_stands_in_a_named_place_then_the_log_says_where() -> void:
	var r := RaidSetup.create({"map_id": "dunmere", "seed": 4, "start_id": "south_ford"})
	expect_eq(r.container("smithy_toolbox").described(), "a tool chest at the Smithy")
	var in_cottage := 0
	for c in r.containers.values():
		if (c as RaidContainer).where == "in a cottage":
			in_cottage += 1
	expect(in_cottage > 0, "the cottages are told apart from the named places")
