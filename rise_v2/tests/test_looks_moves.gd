extends "res://tests/test_harness.gd"
## Not a test: every move of one boss on one sheet. A row for each move, and
## in it the same moment apart again and again. The camera looks over the
## player's shoulder, from a little higher and further away than in play.
##
##   tests/run_looks.sh sheet=moves out=DIR floor=3
##   half=2 the second half. moves=_rake,_vein only these. step=0.4 seconds
##   between two pictures. back=9 how far away the player stands. death=1 only
##   the end of the boss. crowd=60 no boss, but the swarm of these floors:
##   floors=1,2,3

const _BOSSES: Array[String] = ["seal_warden", "throne_king", "vein_eater", "bell_saint", "ashen_wyrm", "first_risen"]
const _TILE: Vector2i = Vector2i(480, 270)
const _COLUMNS: int = 6

var _options: Dictionary = {"out": "/tmp", "floor": "1", "half": "1", "moves": "", "step": "0.45", "back": "9", "death": "0", "crowd": "0", "floors": "1,2,3,4,5,6"}
var _camera: Camera3D = Camera3D.new()
var _rows: Array[Image] = []


func _run_tests() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.split("=")
		if parts.size() == 2:
			_options[parts[0]] = parts[1]
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(960, 540)
	Ascent.depth = int(_options["floor"])
	health.invulnerable = true
	arena.add_child(_camera)
	_camera.fov = 62.0
	await place(Vector3(0.0, 0.2, float(_options["back"])))
	if _options["crowd"] != "0":
		await _show_crowds()
		_save_sheet()
		return
	var boss: BigEnemy = (load("res://scenes/enemies/%s.tscn" % _BOSSES[Ascent.depth - 1]) as PackedScene).instantiate() as BigEnemy
	arena.add_child(boss)
	boss.global_position = Vector3.UP * 0.2
	var brain: BossBrain = boss.get_node("AI") as BossBrain
	brain.gap_least = 0.3
	brain.gap_most = 0.3
	brain.wake()
	_camera.current = true
	if _options["death"] == "1":
		await _show_death(boss)
	else:
		await _show_moves(boss, brain)
	_save_sheet()


func _show_moves(boss: BigEnemy, brain: BossBrain) -> void:
	await _rest(brain)
	if _options["half"] == "2":
		boss.health.set_ratio(0.45)
		await _film(boss, 0.45)
		while not (brain.is_second and brain._walks):
			await frames(1)
	var wanted: PackedStringArray = String(_options["moves"]).split(",", false)
	for move in brain._moves:
		var label: String = move.action.get_method()
		if not wanted.is_empty() and label not in wanted or move.half == 1 and brain.is_second or move.half == 2 and not brain.is_second:
			continue
		brain._choose_only = move
		brain._last = null
		await _set_places(boss, clampf(float(_options["back"]), move.nearest, move.furthest))
		while brain._last == null:
			await physics_frame
		info("row %d: %s" % [_rows.size() + 1, label])
		await _film(boss, float(_options["step"]))
		brain._choose_only = null
		await _rest(brain)


func _show_crowds() -> void:
	_camera.current = true
	for floor_index: String in String(_options["floors"]).split(","):
		Ascent.depth = int(floor_index)
		await clear_horde()
		spawner.mix.resize(horde.enemy_types.size())
		FloorCast.current().fill_mix(spawner.mix, 600.0, 600.0)
		spawner.target_count = int(_options["crowd"])
		await frames(240)
		await _film(null, float(_options["step"]))
		await _film(null, float(_options["step"]))


func _show_death(boss: BigEnemy) -> void:
	await frames(150)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 10000000.0
	boss.take_hit(hit, Vector3.FORWARD)
	for n in 3:
		await _film(null, float(_options["step"]))


## Until it walks again. Then the crowd it called is taken away.
func _rest(brain: BossBrain) -> void:
	while not brain._walks:
		await physics_frame
	await clear_horde()


func _set_places(boss: BigEnemy, gap: float) -> void:
	boss.global_position = Vector3.UP * 0.2
	boss.face(Vector3.BACK)
	player.global_position = Vector3(0.0, 0.2, gap)
	await physics_frame


func _film(boss: BigEnemy, step: float) -> void:
	var row: Image = Image.create(_TILE.x * _COLUMNS, _TILE.y, false, Image.FORMAT_RGB8)
	for column in _COLUMNS:
		for n in maxi(roundi(step * 60.0), 1):
			await physics_frame
			_look(boss)
			if n % 3 == 0:
				RenderingServer.force_draw(false)
		RenderingServer.force_draw()
		var tile: Image = get_viewport().get_texture().get_image()
		tile.convert(Image.FORMAT_RGB8)
		tile.resize(_TILE.x, _TILE.y, Image.INTERPOLATE_BILINEAR)
		row.blit_rect(tile, Rect2i(Vector2i.ZERO, _TILE), Vector2i(_TILE.x * column, 0))
	_rows.append(row)


func _look(boss: BigEnemy) -> void:
	var at: Vector3 = Vector3.UP * 2.4
	if is_instance_valid(boss):
		at += boss.global_position * Vector3(1.0, 0.0, 1.0)
	var way: Vector3 = (player.global_position - at).slide(Vector3.UP).normalized()
	_camera.global_position = player.global_position + way * 6.5 + way.cross(Vector3.UP) * 4.5 + Vector3.UP * 4.6
	_camera.look_at(at.lerp(player.global_position, 0.25))


func _save_sheet() -> void:
	var sheet: Image = Image.create(_TILE.x * _COLUMNS, _TILE.y * _rows.size(), false, Image.FORMAT_RGB8)
	for n in _rows.size():
		sheet.blit_rect(_rows[n], Rect2i(Vector2i.ZERO, _rows[n].get_size()), Vector2i(0, _TILE.y * n))
	if _options["crowd"] != "0":
		_options["floor"] = "crowd" + String(_options["floors"]).replace(",", "")
	var path: String = "%s/moves_%s_%s%s.png" % [_options["out"], _options["floor"], _options["half"], "_death".repeat(int(_options["death"]))]
	sheet.save_png(path)
	info(path)
