extends Node
## Starts a run in which only the Blade school is dealt. Open play_blade.tscn and
## press F6. The game itself is not changed by it.

const _FIRST_FLOOR: String = "res://scenes/floors/forest.tscn"


func _ready() -> void:
	CardDealer.only_school = Schools.School.BLADE
	get_tree().change_scene_to_file.call_deferred(_FIRST_FLOOR)
