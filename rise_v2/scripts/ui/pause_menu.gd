extends CanvasLayer
## The pause menu: resume, restart the run, or quit.
##
## Attach to a CanvasLayer in the HUD, named "PauseMenu". Opened and
## closed with the "pause" action (Esc). It does not open while another
## screen has the game paused.

var _is_open: bool = false


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if _is_open:
		_close()
	elif not get_tree().paused:
		_is_open = true
		visible = true
		GamePause.push()
	get_viewport().set_input_as_handled()


func _close() -> void:
	_is_open = false
	visible = false
	GamePause.pop()


func _restart() -> void:
	GamePause.reset()
	get_tree().reload_current_scene()


func _build() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.02, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	add_child(column)

	var title: Label = UiKit.label("PAUSED", 46, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_add_button(column, "Resume", _close)
	_add_button(column, "Restart run", _restart)
	_add_button(column, "Quit", get_tree().quit)


func _add_button(column: VBoxContainer, text: String, action: Callable) -> void:
	var button: Button = UiKit.button(text)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	column.add_child(button)
