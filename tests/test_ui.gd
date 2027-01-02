extends "res://tests/test_harness.gd"
## Tests for the HUD and for the screens that take keys: the status window
## and the pause menu. Keys are sent as real input events, so they pass through the
## engine's own handling of Tab and Esc first.


func _run_tests() -> void:
	await _test_hud()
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


func _test_hud() -> void:
	section("HUD")
	var vitals: Control = arena.get_node("Hud/Vitals")
	health.set_ratio(0.5)
	await frames(2)
	check("the health bar follows health", is_equal_approx(vitals._health_bar.value, health.get_ratio()), "%.2f" % vitals._health_bar.value)
	health.set_ratio(0.1)
	var highest: float = 0.0
	for n in 60:
		await frames(1)
		highest = maxf(highest, vitals._health_bar.alarm)
	check("near death it beats in the danger colour", highest > 0.9, "%.2f" % highest)
	health.set_ratio(1.0)
	await frames(2)
	check("and stops when he is healed", vitals._health_bar.alarm == 0.0)
	var body: RisenBody = player.get_node("VisualRoot/Body")
	var eyes: MeshInstance3D = vitals._portrait._view.find_child("Eyes", true, false)
	check("the portrait wears his eyes", eyes.material_override != null
		and eyes.material_override == (body.skeleton.get_node("Eyes") as MeshInstance3D).material_override)
	var map: HudMap = arena.get_node("Hud/Map")
	var ahead: Vector3 = player.global_position + Vector3.FORWARD.rotated(Vector3.UP, map.get_yaw()) * 10.0
	var offset: Vector2 = map.get_offset_of(ahead)
	check("what is ahead is up on the map", map.visible and offset.y < -5.0 and absf(offset.x) < 0.1, str(offset))
	var on_ground: Vector2 = map._ground.transform * Vector2(ahead.x, ahead.z) - Vector2.ONE * HudMap.RADIUS
	check("the ground and the marks agree", on_ground.distance_to(offset) < 1.0, str(on_ground))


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
