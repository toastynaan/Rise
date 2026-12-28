class_name LandingWait
extends Node
## Holds a question back until the player stands on the ground, so that cards
## never stop a slide or a jump. It waits for `longest_card_wait` at most, see
## MovementFeel.
##
## Made by LevelUpFlow, as its child. `await finish()` returns at once if the
## player is on their feet. The dead are asked nothing: for them it never
## returns.

## Only while the game is not paused, so the pause menu does not use the wait up.
signal _ticked

@onready var _player: PlayerController = $"../.." as PlayerController


func finish() -> void:
	var ticks: int = roundi(MovementFeel.get_feel().longest_card_wait * Engine.physics_ticks_per_second)
	while _player.health.is_dead() or (ticks > 0 and _is_moving()):
		await _ticked
		ticks -= 1


func _physics_process(_delta: float) -> void:
	_ticked.emit()


func _is_moving() -> bool:
	return _player.slide.is_sliding or not _player.is_on_floor()
