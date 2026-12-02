extends TestCase

const DIR := "user://tests/"
const PATH := DIR + "save_file_test.json"


func _clean() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for suffix in ["", SaveFile.TEMP, SaveFile.BACKUP]:
		DirAccess.remove_absolute(PATH + suffix)


func when_a_save_is_written_twice_then_the_second_is_read_and_the_first_is_the_backup() -> void:
	_clean()
	expect(SaveFile.write(PATH, '{"day": 1}'), "first write")
	expect(SaveFile.write(PATH, '{"day": 2}'), "second write")
	expect_eq(int(SaveFile.read(PATH).day), 2, "the newest save is read")
	expect_eq(FileAccess.get_file_as_string(PATH + SaveFile.BACKUP), '{"day": 1}', "the backup holds the one before")
	expect_false(FileAccess.file_exists(PATH + SaveFile.TEMP), "no temporary file is left")
	_clean()


func when_the_save_is_corrupt_then_the_backup_is_read() -> void:
	_clean()
	SaveFile.write(PATH, '{"day": 1}')
	SaveFile.write(PATH, '{"day": 2}')
	FileAccess.open(PATH, FileAccess.WRITE).store_string('{"day": 3, "jou')
	expect_eq(int(SaveFile.read(PATH).day), 1, "the corrupt save falls back to the backup")
	_clean()


func when_the_save_is_missing_then_the_backup_is_read() -> void:
	_clean()
	SaveFile.write(PATH, '{"day": 1}')
	SaveFile.write(PATH, '{"day": 2}')
	DirAccess.remove_absolute(PATH)
	expect_eq(int(SaveFile.read(PATH).day), 1, "a crash between the two renames loses nothing")
	_clean()


func when_a_write_dies_before_the_replace_then_the_old_save_is_untouched() -> void:
	_clean()
	SaveFile.write(PATH, '{"day": 1}')
	FileAccess.open(PATH + SaveFile.TEMP, FileAccess.WRITE).store_string('{"day": 2, "jou')
	expect_eq(int(SaveFile.read(PATH).day), 1, "a half-written temporary file is never read")
	_clean()


func when_there_is_no_save_then_nothing_is_read() -> void:
	_clean()
	expect(SaveFile.read(PATH) == null, "no file, no save")
	FileAccess.open(PATH, FileAccess.WRITE).store_string("[1, 2]")
	expect(SaveFile.read(PATH) == null, "a save that is not a dictionary is no save")
	_clean()
