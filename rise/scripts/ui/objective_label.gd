class_name ObjectiveLabel
extends Label
## HUD text that tells the player what to do next.
##
## Attach to a Label on the HUD. It follows the scene's RunManager. In a
## scene with no RunManager, such as the graybox arena, it stays hidden.

func _ready() -> void:
	var run_manager: RunManager = RunManager.find_in(get_tree())
	if run_manager == null:
		hide()
		return

	run_manager.objective_changed.connect(_on_objective_changed)
	_on_objective_changed(run_manager.get_objective())


func _on_objective_changed(objective: String) -> void:
	text = objective
