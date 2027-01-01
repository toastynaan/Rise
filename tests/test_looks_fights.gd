extends "res://tests/test_harness.gd"
## Not a test: takes pictures of a floor's enemies, or of a boss in the middle
## of a move, from the player's own camera.
##
##   tests/run_looks.sh sheet=fights out=DIR floor=3 crowd=120
##   tests/run_looks.sh sheet=fights out=DIR floor=5 move=_breath at=0.8,1.6,2.4 back=14
##   half=2  the second half first. level=forest  on real ground

const _BOSSES: Array[String] = ["seal_warden", "throne_king", "vein_eater", "bell_saint", "ashen_wyrm", "first_risen"]

var _options: Dictionary = {"out": "/tmp", "floor": "1", "crowd": "0", "move": "", "at": "2", "back": "12", "half": "1", "pitch": "-14"}


func _get_scene_path() -> String:
	if "level=forest" in OS.get_cmdline_user_args():
		return "res://scenes/floors/forest.tscn"
	return ARENA_SCENE


func _run_tests() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.split("=")
		if parts.size() == 2:
			_options[parts[0]] = parts[1]
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280, 720)
	Ascent.depth = int(_options["floor"])
	health.invulnerable = true
	var back: float = float(_options["back"])
	var middle: Vector3 = Vector3.ZERO
	if arena.has_node("SealWarden"):
		middle = (arena.get_node("SealWarden") as Node3D).global_position
		arena.get_node("SealWarden").queue_free()
	await place(middle + Vector3(0.0, 0.2, back))
	var camera: CameraRig = player.get_node("CameraPivot")
	camera.set_look_angles(0.0, deg_to_rad(float(_options["pitch"])))
	if _options["crowd"] != "0":
		spawner.mix.resize(horde.enemy_types.size())
		FloorCast.current().fill_mix(spawner.mix, 600.0, 600.0)
		spawner.spawn_rate = 80.0
		spawner.target_count = int(_options["crowd"])
	if _options["move"] != "":
		await _start_move(middle)
	var passed: float = 0.0
	for moment: String in String(_options["at"]).split(","):
		# Drawn each time, or fire and sparks stand still in a hidden window.
		for n in roundi((float(moment) - passed) * 60.0):
			await physics_frame
			RenderingServer.force_draw(false)
		passed = float(moment)
		await _save(moment)


func _start_move(middle: Vector3) -> void:
	var boss: BigEnemy = (load("res://scenes/enemies/%s.tscn" % _BOSSES[Ascent.depth - 1]) as PackedScene).instantiate() as BigEnemy
	arena.add_child(boss)
	boss.global_position = middle + Vector3.UP * 0.2
	var brain: BossBrain = boss.get_node("AI") as BossBrain
	brain.wake()
	if _options["move"] == "wake":
		return
	await frames(150)
	if _options["half"] == "2":
		boss.health.set_ratio(0.45)
		while not (brain.is_second and brain._walks):
			await frames(5)
	for move in brain._moves:
		if move.action.get_method() == _options["move"]:
			brain._choose_only = move
			brain._last = null
	brain.move_speed = 0.0
	boss.global_position = middle + Vector3.UP * 0.2
	boss.face(Vector3.BACK)
	var way: Vector3 = Vector3.BACK
	player.global_position = boss.global_position + way * float(_options["back"]) + Vector3.UP * 0.2
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(atan2(way.x, way.z), deg_to_rad(float(_options["pitch"])))
	while brain._last == null:
		await physics_frame


func _save(moment: String) -> void:
	RenderingServer.force_draw()
	var path: String = "%s/fight_%s%s_%s.png" % [_options["out"], _options["floor"], _options["move"], moment]
	get_viewport().get_texture().get_image().save_png(path)
	info(path)
