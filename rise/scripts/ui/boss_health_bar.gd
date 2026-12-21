class_name BossHealthBar
extends ProgressBar
## HUD bar that shows the boss's health during the boss fight.
##
## Attach to a ProgressBar on the HUD and set `name_label`. It follows the
## scene's RunManager: it appears when the boss fight starts and hides when
## the run ends. In a scene with no RunManager it stays hidden.

@export var name_label: Label


func _ready() -> void:
	_set_shown(false)
	var run_manager: RunManager = RunManager.find_in(get_tree())
	if run_manager == null:
		return

	name_label.text = run_manager.boss_name
	var health: HealthComponent = run_manager.boss.get_health()
	health.health_changed.connect(_on_health_changed)
	_on_health_changed(health.get_current_health(), health.max_health)
	run_manager.boss_fight_started.connect(_set_shown.bind(true))
	run_manager.run_ended.connect(_on_run_ended)


func _on_health_changed(current: float, maximum: float) -> void:
	max_value = maximum
	value = current


func _on_run_ended(_victory: bool) -> void:
	_set_shown(false)


func _set_shown(shown: bool) -> void:
	visible = shown
	name_label.visible = shown
