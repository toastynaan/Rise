class_name PlayerHealthBar
extends ProgressBar
## HUD bar that shows the player's health.
##
## Attach to a ProgressBar. It follows the player's Health node, found
## through PlayerParts.

func _ready() -> void:
	var health: HealthComponent = PlayerParts.find_health(get_tree())
	if health == null:
		return

	health.health_changed.connect(_on_health_changed)
	_on_health_changed(health.get_current_health(), health.max_health)


func _on_health_changed(current: float, maximum: float) -> void:
	max_value = maximum
	value = current
