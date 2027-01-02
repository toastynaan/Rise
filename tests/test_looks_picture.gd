extends "res://tests/test_harness.gd"
## Takes pictures of the pause menu and of its picture settings at a few values. Not a
## test. It runs in the back, like every film:
##   TEST=looks_picture tests/run_gallery.sh out=/some/dir

const _PLACE: Vector3 = Vector3(-2.0, 0.0, 33.0)
## Name of the picture to pixel size and grain.
const _LOOKS: Dictionary[String, Vector2] = {
	"normal": Vector2(2.0, 1.0),
	"clean": Vector2(1.0, 0.0),
	"rough": Vector2(4.0, 2.0)}
const _DRAWS: int = 12


func _get_scene_path() -> String:
	return "res://scenes/floors/forest.tscn"


func _run_tests() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1920, 1080)
	while (arena.get_node("Run") as RunDirector).phase == RunDirector.Phase.CORE_ROOM or get_tree().paused:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await place(_PLACE + Vector3.UP * (horde.nav.height_at(_PLACE) + 0.1))
	spawner.spawn_rate = 80.0
	spawner.target_count = 60
	await get_tree().create_timer(3.0).timeout
	var menu: CanvasLayer = arena.find_child("PauseMenu", true, false) as CanvasLayer
	_press_pause()
	await _take("menu")
	check("Esc opens the pause menu", menu.visible and get_tree().paused)
	menu.call("_open_picture")
	var panel: PicturePanel = menu.get("_picture") as PicturePanel
	for look in _LOOKS:
		(panel.get("_pixels") as HSlider).value = _LOOKS[look].x
		(panel.get("_grain") as HSlider).value = _LOOKS[look].y
		await _take(look)
		info("%s: %.0f rows, grain %.2f, 3D scale %.3f" % [look, Settings.get_value(&"picture_lines"), Settings.get_value(&"grain"), get_viewport().scaling_3d_scale])
	panel.call("_reset")
	check("Reset goes back to the normal picture", Settings.get_value(&"picture_lines") == 540.0 and Settings.get_value(&"grain") == 1.0)
	_press_pause()
	await get_tree().process_frame
	check("Esc goes from the picture back to the menu", menu.visible and not panel.visible and (menu.get("_main") as Control).visible)
	_press_pause()
	await get_tree().process_frame
	check("Esc closes the pause menu", not menu.visible and not get_tree().paused)


func _press_pause() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = "pause"
	press.pressed = true
	get_viewport().push_input(press)


func _take(picture: String) -> void:
	# macOS does not draw a window that is behind another one.
	for n in _DRAWS:
		await get_tree().process_frame
		RenderingServer.force_draw(false)
	var out: String = "/tmp"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("out="):
			out = argument.trim_prefix("out=")
	get_viewport().get_texture().get_image().save_png(out.path_join("picture_%s.png" % picture))
