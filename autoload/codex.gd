extends Node
## Remembers which classes the player has ever earned, across runs.
## Registered as the autoload "Codex".
##
## The status window lists every class. One that has never been earned is
## shown as "???". The list is kept in a small file in the user's data
## folder.

const _PATH: String = "user://codex.cfg"
const _SECTION: String = "classes"

## Tests turn this off so they never write to the player's real file.
var save_enabled: bool = true
## The practice yard turns this on. Classes tried there do not count as found.
var is_practice: bool = false

var _discovered: Dictionary = {}


func _ready() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(_PATH) != OK:
		return
	for id in file.get_value(_SECTION, "discovered", []):
		_discovered[StringName(id)] = true


func is_discovered(id: StringName) -> bool:
	return _discovered.has(id)


func discover(id: StringName) -> void:
	if is_practice or _discovered.has(id):
		return
	_discovered[id] = true
	if not save_enabled:
		return
	var names: Array[String] = []
	for known in _discovered.keys():
		names.append(String(known))
	var file: ConfigFile = ConfigFile.new()
	file.set_value(_SECTION, "discovered", names)
	file.save(_PATH)
