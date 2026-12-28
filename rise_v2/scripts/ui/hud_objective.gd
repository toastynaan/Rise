extends Control
## The goal, at the top middle. It shows when it changes and then fades, so
## the screen stays clear. The map keeps pointing at the way down. While the
## floor collapses it stays.
##
## Attach to a full-screen Control in the HUD, named "Objective". It reads the
## RunDirector. In a level without one it shows nothing.

const _HOLD_TIME: float = 7.0

var _run: RunDirector
var _label: Label
var _strip: PanelContainer
var _tween: Tween


func _ready() -> void:
	_label = UiKit.label("", 22)
	_strip = UiKit.strip(_label)
	_strip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.offset_top = 26.0
	_strip.modulate.a = 0.0
	add_child(_strip)
	_connect.call_deferred()


func _process(_delta: float) -> void:
	if _run == null:
		return
	if _run.phase == RunDirector.Phase.ENDED:
		_strip.visible = false
	elif _run.get_objective_text() != _label.text:
		_show(_run.get_objective_text())


func _show(text: String) -> void:
	_label.text = text
	_strip.reset_size()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_strip, "modulate:a", 1.0, 0.4)
	if _run.phase == RunDirector.Phase.BREACH:
		_label.add_theme_color_override("font_color", UiKit.INK)
		(_strip.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiKit.DANGER
		return
	_tween.tween_interval(_HOLD_TIME)
	_tween.tween_property(_strip, "modulate:a", 0.0, 1.2)


func _connect() -> void:
	_run = RunDirector.find(self)
