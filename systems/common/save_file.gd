class_name SaveFile
extends RefCounted
## A save on disk that survives the game dying mid-write: the new text goes to a .tmp file first and
## only then replaces the save, which is kept as a .bak until the next write.

const TEMP := ".tmp"
const BACKUP := ".bak"


static func write(path: String, text: String) -> bool:
	var f := FileAccess.open(path + TEMP, FileAccess.WRITE)
	if f == null:
		return false
	var stored := f.store_string(text)
	f.close()
	if not stored:
		DirAccess.remove_absolute(path + TEMP)
		return false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path + BACKUP)
		DirAccess.rename_absolute(path, path + BACKUP)
	return DirAccess.rename_absolute(path + TEMP, path) == OK


## The dictionary the save holds, or the backup's if the save is missing or does not parse; null if
## neither does.
static func read(path: String) -> Variant:
	for candidate in [path, path + BACKUP]:
		if FileAccess.file_exists(candidate):
			var json := JSON.new()
			if json.parse(FileAccess.get_file_as_string(candidate)) == OK and json.data is Dictionary:
				return json.data
	return null
