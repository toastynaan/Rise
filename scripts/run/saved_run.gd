class_name SavedRun
extends RefCounted
## The one run that waits on disk for "Continue Run" in the main menu.
##
##   SavedRun.write(carried, depth, seconds, kills)    on the way to each floor
##   SavedRun.read()     everything about it, or {} when there is none
##   SavedRun.peek()     only what the menu says about it
##   SavedRun.forget()   when a run ends or a new one begins
##
## A run is saved when the player leaves a floor, so it goes on at the start of
## the floor he reached. Ascent does all of this. A saved run from an older
## version of the game, with a move that is gone, is forgotten.

const _VERSION: int = 1
const _FILE: String = "user://run.save"
## Tests never touch the player's own run.
const _TEST_FILE: String = "user://run_of_a_test.save"


static func write(carried: Dictionary, depth: int, seconds: float, kills: int) -> void:
	var file: FileAccess = FileAccess.open(_get_path(), FileAccess.WRITE)
	if file == null:
		push_error("The run could not be saved: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_var({"version": _VERSION, "depth": depth, "seconds": seconds, "kills": kills, "hero": String(Heroes.current.id), "level": carried["level"], "carried": ResourceCodec.pack(carried)})


static func peek() -> Dictionary:
	if not FileAccess.file_exists(_get_path()):
		return {}
	var file: FileAccess = FileAccess.open(_get_path(), FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = file.get_var()
	if not data is Dictionary or (data as Dictionary).get("version", 0) != _VERSION:
		return {}
	return data


static func read() -> Dictionary:
	var data: Dictionary = peek()
	if data.is_empty():
		return {}
	data["carried"] = ResourceCodec.unpack(data["carried"])
	if ResourceCodec.failed:
		forget()
		return {}
	return data


static func forget() -> void:
	if FileAccess.file_exists(_get_path()):
		DirAccess.remove_absolute(_get_path())


static func _get_path() -> String:
	if Heroes.is_test():
		return _TEST_FILE
	return _FILE
