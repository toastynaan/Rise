extends Node
## Takes pictures of the main menu and its pages. Not a test. It runs in the back,
## like every film:
##   TEST=looks_menu tests/run_gallery.sh out=/some/dir pages=main,character
##
## Options, each as name=value:
##   pages    any of vista, main, character, abilities, synergies, stats, codex,
##            settings, separated by commas
##   after    seconds before the picture (2)

const _SIZE: Vector2i = Vector2i(1920, 1080)

var _options: Dictionary = {"pages": "main", "out": "/tmp", "after": "2"}
var _view: SubViewport = SubViewport.new()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	RenderingServer.render_loop_enabled = false
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(480, 200)
	get_window().position = Vector2i(4000, 4000)
	_view.size = _SIZE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	for page in String(_options["pages"]).split(","):
		await _take(page)
	get_tree().quit()


func _take(page: String) -> void:
	var is_vista: bool = page == "vista"
	var scene: String = "res://scenes/menu/vista.tscn" if is_vista else "res://scenes/menu/main_menu.tscn"
	var shown: Node = (load(scene) as PackedScene).instantiate()
	_view.add_child(shown)
	if not is_vista and page != "main":
		shown.call("open", StringName(page))
	for n in int(float(_options["after"]) * 60.0):
		await get_tree().process_frame
		RenderingServer.force_draw(false, 1.0 / 60.0)
	var file: String = String(_options["out"]).path_join("menu_%s.png" % page)
	_view.get_texture().get_image().save_png(file)
	print("  INFO  ", file)
	shown.free()
