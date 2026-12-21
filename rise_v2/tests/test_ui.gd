extends "res://tests/test_harness.gd"
## Tests for the screens that take keys: the status window and the pause
## menu. Keys are sent as real input events, so they pass through the
## engine's own handling of Tab and Esc first.


func _run_tests() -> void:
	section("Status window")
	var window: StatusWindow = arena.get_node("Hud/StatusWindow")
	player.stats.grant_free_points(2)
	await _tap(KEY_TAB)
	check("Tab opens it and pauses the game", window.visible and get_tree().paused)
	# Whatever holds keyboard focus, Tab must still close the window. The
	# engine uses Tab to move focus between controls, which once swallowed
	# the key after a button had been clicked.
	var focused: Button = Button.new()
	window.add_child(focused)
	window.add_child(Button.new())
	focused.grab_focus()
	await _tap(KEY_TAB)
	check("Tab closes it again", not window.visible and not get_tree().paused)

	await _tap(KEY_TAB)
	await _tap(KEY_1)
	check("a number key spends a point", player.stats.points[PlayerStats.Attribute.MIGHT] == 1 and player.stats.free_points == 1,
		"Might %d, %d points left" % [player.stats.points[PlayerStats.Attribute.MIGHT], player.stats.free_points])
	await _tap(KEY_ESCAPE)
	check("Esc closes it without opening the pause menu", not window.visible and not get_tree().paused)

	section("Pause menu")
	var menu: CanvasLayer = arena.get_node("Hud/PauseMenu")
	await _tap(KEY_ESCAPE)
	check("Esc opens it", menu.visible and get_tree().paused)
	await _tap(KEY_TAB)
	check("Tab does not open the status window over it", not window.visible)
	await _tap(KEY_ESCAPE)
	check("Esc closes it", not menu.visible and not get_tree().paused)


## Presses and releases one key, as the keyboard would.
func _tap(key: Key) -> void:
	for is_pressed: bool in [true, false]:
		# A new key event already carries the keyboard's device id, which
		# the engine's own Tab and Esc actions need in order to match.
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await frames(2)
