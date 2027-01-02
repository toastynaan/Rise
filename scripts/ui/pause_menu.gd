extends CanvasLayer
## The pause menu: resume, restart the run, tune the picture, go to the practice
## yard, the training arena or the main menu, or quit.
##
## Attach to a CanvasLayer in the HUD, named "PauseMenu". Opened and
## closed with the "pause" action (Esc). It does not open while another
## screen has the game paused.

var _is_open: bool = false
## The dark sheet and the buttons. They go away while the picture is tuned.
var _main: Control = Control.new()
var _picture: PicturePanel = PicturePanel.new()


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if _picture.visible:
		_picture.close()
	elif _is_open:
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


func _build() -> void:
	_main.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_main)
	_main.add_child(UiKit.shade())
	var column: VBoxContainer = UiKit.centered_column()
	_main.add_child(column)
	_picture.visible = false
	_picture.closed.connect(_main.show)
	add_child(_picture)

	var title: Label = UiKit.label("PAUSED", 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(UiOrnament.new())
	_add_button(column, "Resume", _close)
	_add_button(column, "Restart run", GamePause.restart_level)
	_add_button(column, "Picture: pixels and grain", _open_picture)
	_add_button(column, "Practice yard: try out moves", Ascent.open_practice)
	_add_button(column, "Training arena", Ascent.open_training)
	_add_floors(column)
	_add_button(column, "Main menu", Ascent.open_menu)
	_add_button(column, "Quit", get_tree().quit)


func _open_picture() -> void:
	_main.hide()
	_picture.open()


func _add_button(column: VBoxContainer, text: String, action: Callable) -> void:
	var button: Button = UiKit.button(text)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	column.add_child(button)


## Straight to any floor with a ready-made build, for looking at the worlds.
func _add_floors(column: VBoxContainer) -> void:
	column.add_child(UiKit.label("Look at a floor, with a ready-made build", 18, UiKit.MUTED))
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for floor_number in range(1, Ascent.get_floor_count() + 1):
		var button: Button = UiKit.button(str(floor_number))
		button.pressed.connect(_travel.bind(floor_number))
		row.add_child(button)


func _travel(floor_number: int) -> void:
	_close()
	Ascent.travel(floor_number)
