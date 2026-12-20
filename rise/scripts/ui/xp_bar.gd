class_name XpBar
extends ProgressBar
## HUD bar that shows XP progress toward the next level.
##
## Attach to a ProgressBar and set `level_label`. It follows the player's
## Experience node, found through PlayerParts.

@export var level_label: Label

var _experience: Experience


func _ready() -> void:
	_experience = PlayerParts.find_experience(get_tree())
	if _experience == null:
		return

	_experience.xp_changed.connect(_on_xp_changed)
	_on_xp_changed(_experience.get_xp(), _experience.get_xp_needed())


func _on_xp_changed(current: int, needed: int) -> void:
	max_value = needed
	value = current
	level_label.text = "Level %d" % _experience.get_level()
