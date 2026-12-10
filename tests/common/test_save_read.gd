extends TestCase


func when_a_key_holds_the_wrong_type_then_the_reader_gives_the_default() -> void:
	var d := {"a": 5, "b": "text", "c": [1], "d": {"x": 1}, "e": null}
	for key in d:
		if key != "d":
			expect_eq(SaveRead.dict_at(d, key), {}, "dict_at %s" % key)
		if key != "c":
			expect_eq(SaveRead.array_at(d, key), [], "array_at %s" % key)
	expect_eq(SaveRead.dict_at(d, "missing"), {}, "dict_at a missing key")
	expect_eq(SaveRead.whole_at(d, "b", 7), 7, "whole_at a string")
	expect_eq(SaveRead.whole_at(d, "c", 7), 7, "whole_at an array")
	expect_eq(SaveRead.number_at(d, "d", 0.5), 0.5, "number_at a dictionary")
	expect_eq(SaveRead.number_at(d, "e", 0.5), 0.5, "number_at null")


func when_a_key_holds_the_right_type_then_the_reader_gives_it_back() -> void:
	var d := {"n": 5, "f": 2.5, "dict": {"x": 1}, "list": [1]}
	expect_eq(SaveRead.dict_at(d, "dict"), {"x": 1}, "dict_at")
	expect_eq(SaveRead.array_at(d, "list"), [1], "array_at")
	expect_eq(SaveRead.whole_at(d, "f"), 2, "whole_at a float")
	expect_eq(SaveRead.number_at(d, "n"), 5.0, "number_at an int")


func when_a_flag_is_not_a_bool_then_it_reads_false() -> void:
	var d := {"yes": true, "no": false, "n": 1, "s": "true"}
	expect(SaveRead.flag_at(d, "yes"), "a true flag")
	for key in ["no", "n", "s", "missing"]:
		expect_false(SaveRead.flag_at(d, key), "flag %s" % key)


func when_a_value_is_an_int_or_a_float_then_it_is_a_number_and_nothing_else_is() -> void:
	expect(SaveRead.is_number(3))
	expect(SaveRead.is_number(2.5))
	expect_false(SaveRead.is_number("3"), "a word is not")
	expect_false(SaveRead.is_number(null))
	expect_false(SaveRead.is_number(true), "nor a flag")
