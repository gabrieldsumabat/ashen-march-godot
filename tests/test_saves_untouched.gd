extends TestCase


func when_the_tests_run_then_nothing_they_do_can_write_the_real_save() -> void:
	expect_false(Game.saving, "the runner turns saving off before any test")
	var before := FileAccess.get_modified_time(Game.SAVE_PATH) if FileAccess.file_exists(Game.SAVE_PATH) else 0
	Game.save()
	var after := FileAccess.get_modified_time(Game.SAVE_PATH) if FileAccess.file_exists(Game.SAVE_PATH) else 0
	expect_eq(after, before)
