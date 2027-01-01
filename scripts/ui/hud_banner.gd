extends Control
## A line of text in the middle of the screen that fades in and out. Used
## for warnings such as a mini-boss arriving.
##
## Attach to a full-screen Control in the HUD, named "Banner". Anything
## can show a line with GameEvents.announced.emit("text").

const _HOLD_TIME: float = 2.6

var _label: Label
var _strip: PanelContainer
var _tween: Tween
var _is_over: bool = false


func _ready() -> void:
	_label = UiKit.label("", 32)
	_strip = UiKit.strip(_label, 0.92)
	_strip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.offset_top = 200.0
	_strip.modulate.a = 0.0
	add_child(_strip)
	GameEvents.announced.connect(_show)
	_connect.call_deferred()


func _connect() -> void:
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.run_ended.connect(_on_run_ended)


## The end screen takes over. No line may show through it.
func _on_run_ended(_outcome: RunDirector.Outcome) -> void:
	_is_over = true
	if _tween != null:
		_tween.kill()
	_strip.modulate.a = 0.0


func _show(text: String) -> void:
	if _is_over:
		return
	_label.text = text
	# Shrinks again after a longer line.
	_strip.reset_size()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_strip, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(_HOLD_TIME)
	_tween.tween_property(_strip, "modulate:a", 0.0, 0.6)
