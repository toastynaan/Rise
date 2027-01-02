extends "res://tests/test_harness.gd"
## Films attacks for looking at them. Not a test.
##
## For each entry it gives the player that one build, waits until it fires,
## and saves one sheet with a row of moments from that shot. Run it with
## tests/run_gallery.sh. The options are explained there.

## Ticks after the shot at which a picture is taken.
const MOMENTS: Array[int] = [2, 5, 9, 14, 21, 30, 44, 70]
const COLUMNS: int = 4
## Attacks that go on all the time never say that they fired.
const LONGEST_WAIT: int = 130

## Open grass, away from trees.
const SPOTS: Array[String] = ["30:0", "0:-14"]

## Some attacks need the player to run past or to look the other way.
const HABITS: Dictionary = {
	"phantom_blades": {"run": "40"}, "afterimage": {"run": "40"}, "debris_storm": {"run": "40"},
	"flame_trail": {"run": "40"}, "blizzard": {"yaw": "180"},
	"soul_devour": {"with": "soul_shards,soul_drain", "health": "0.6", "wait": "400"},
	"retribution": {"wait": "300"}, "maelstrom": {"run": "150"},
}
## The same for class skills, by class. Shift skills end in :2.
const SKILL_HABITS: Dictionary = {
	"bladedancer": {"run": "45"}, "crimson_duelist": {"hold": "118"}, "steamcaller": {"again": "50"},
	"necromancer": {"with": "raise_warrior,bone_colossus", "warm": "200", "crowd": "16"},
	"ashwalker": {"with": "fire_ring,burning_ground", "warm": "110"},
	"berserker:2": {"pin": "0"}, "bladedancer:2": {"pin": "0"}, "bulwark:2": {"pin": "0"},
	"blood_reaper:2": {"pin": "0"}, "cryomancer:2": {"pin": "0"}, "ashwalker:2": {"pin": "0"},
	"soulreaper:2": {"pin": "0"},
}

var _turn: int = -1
var _habit: Dictionary = {}
## The abilities this film is about. A level gained on the way adds others.
var _wanted: Array[StringName] = []
var _options: Dictionary = {}
var _has_fired: bool = false
var _pin: Vector3 = Vector3.INF


func _get_scene_path() -> String:
	if "level=arena" in OS.get_cmdline_user_args():
		return ARENA_SCENE
	return "res://scenes/floors/forest.tscn"


## The crowd must not push the player out of the picture.
func _physics_process(_delta: float) -> void:
	if not _wanted.is_empty():
		_drop_the_unwanted()
	if _pin.is_finite():
		player.global_position.x = _pin.x
		player.global_position.z = _pin.z


func _run_tests() -> void:
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	# macOS does not draw a window that nobody sees, but the game goes on. So the
	# pictures are drawn by hand, one for each tick of a film.
	RenderingServer.render_loop_enabled = false
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280, 720)
	get_window().position = Vector2i(4000, 4000)
	if arena.has_node("Hud"):
		(arena.get_node("Hud") as CanvasLayer).visible = false
	if arena.has_node("Run"):
		await get_tree().create_timer(1.0).timeout
		_send_everyone_home()
	player.offense.after_fire.append(func(ability: Ability) -> void: _has_fired = _has_fired or _wanted.is_empty() or ability.definition.id == _wanted[0])
	for entry: String in _read("moves", "").split(",", false):
		await _film_move(entry)
	for entry: String in _read("skills", "").split(",", false):
		await _film_skill(entry)


func _read(option: String, fallback: String) -> String:
	return String(_options.get(option, _habit.get(option, fallback)))


func _drop_the_unwanted() -> void:
	for ability in player.loadout.get_abilities().duplicate():
		if not ability.definition.id in _wanted:
			player.loadout.remove(ability)


## An entry is id:tier:form, and :f takes the Fusion's own form.
func _film_move(entry: String) -> void:
	var parts: PackedStringArray = (entry + ":0:0").split(":")
	_habit = HABITS.get(parts[0], {})
	_wanted = []
	for id: String in _read("with", "").split(",", false):
		_wanted.append(StringName(id))
	_wanted.push_front(StringName(parts[0]))
	await _start_over()
	_unlock_fusions()
	var ability: Ability = TrainingBuild.set_ability(player, StringName(parts[0]), int(parts[1]), int(parts[2]), int(_read("rank", "0")), entry.ends_with(":f"))
	if ability == null:
		info("no ability %s" % entry)
		return
	for id: String in _read("with", "").split(",", false):
		TrainingBuild.set_ability(player, StringName(id), 2)
	await _bring_crowd()
	if _read("run", "") != "":
		await _run_and_turn()
	_has_fired = false
	ability.make_ready()
	for n in int(_read("wait", str(LONGEST_WAIT))):
		if _has_fired or _read("run", "") != "":
			break
		await _draw_frames(1)
	await _film(entry)
	Input.action_release("move_forward")


## An entry is class:tier, and :2 films the Shift skill.
func _film_skill(entry: String) -> void:
	var parts: PackedStringArray = (entry + ":1").split(":")
	var whose: String = parts[0]
	if int(parts[2]) == 2:
		whose += ":2"
	_habit = SKILL_HABITS.get(whose, {})
	_wanted = []
	await _start_over()
	TrainingBuild.set_class(player, StringName(parts[0]), int(parts[1]))
	var slot: SkillSlots.Slot = SkillSlots.Slot.PRIMARY
	if int(parts[2]) == 2:
		slot = SkillSlots.Slot.MOVEMENT
	for id: String in _read("with", "").split(",", false):
		TrainingBuild.set_ability(player, StringName(id), 2)
	await _bring_crowd()
	await _draw_frames(int(_read("warm", "30")))
	if _read("run", "") != "":
		await _run_and_turn()
	if _read("again", "") != "":
		player.skills.press(slot)
		player.skills.release(slot)
		await _draw_frames(int(_read("again", "50")))
		player.skills.get_skill(slot).make_ready()
	player.skills.press(slot)
	await _draw_frames(int(_read("hold", "1")))
	player.skills.release(slot)
	await _film(entry)
	Input.action_release("move_forward")


## For attacks that need a run. The player runs, and turns sharply just before
## the first picture.
func _run_and_turn() -> void:
	var camera: CameraRig = player.get_node("CameraPivot") as CameraRig
	_pin = Vector3.INF
	Input.action_press("move_forward")
	await _draw_frames(int(_read("run", "60")))
	camera.set_look_angles(deg_to_rad(float(_read("yaw", "0")) + 110.0), deg_to_rad(float(_read("pitch", "-22"))))


func _unlock_fusions() -> void:
	for id: String in _read("fusions", "").split(",", false):
		TrainingBuild.unlock_fusion(player, StringName(id))


func _start_over() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	_take_crowd_away()
	await frames(int(_read("rest", "150")))
	_turn += 1
	# A new place each time, or the blood of the last film is still there.
	var spot: PackedStringArray = _read("at", SPOTS[_turn % SPOTS.size()]).split(":")
	var at: Vector3 = Vector3(float(spot[0]), 0.0, float(spot[1]))
	at.y = horde.nav.height_at(at) + 0.1
	_pin = Vector3.INF
	await place(at)
	if _read("pin", "1") == "1":
		_pin = at
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(deg_to_rad(float(_read("yaw", "0"))), deg_to_rad(float(_read("pitch", "-22"))))


## Nobody else may walk into the picture: no waves, packs, elites or rivals.
func _send_everyone_home() -> void:
	arena.get_node("Run").process_mode = Node.PROCESS_MODE_DISABLED
	for rival in Hits.get_big_enemies(self):
		rival.queue_free()


func _take_crowd_away() -> void:
	for index in range(horde.get_count() - 1, -1, -1):
		horde.take_out(index)


func _bring_crowd() -> void:
	horde.health_scale = float(_read("health", "4"))
	var count: int = int(_read("crowd", "22"))
	var middle: Vector3 = player.global_position
	var ahead: Vector3 = -(player.get_node("CameraPivot") as CameraRig).get_flat_basis().z
	for n in count:
		var way: Vector3 = ahead.rotated(Vector3.UP, randf_range(-1.15, 1.15))
		var spot: Vector3 = middle + way * randf_range(float(_read("near", "4")), 14.0)
		spot.y = horde.nav.height_at(spot)
		horde.spawn(0, spot)
	await _draw_frames(int(_read("settle", "8")))


func _draw_frames(count: int) -> void:
	for n in count:
		await physics_frame
		await get_tree().process_frame
		RenderingServer.force_draw(false, 1.0 / 60.0)


## With film=, every tick becomes a picture, and run_gallery.sh makes a video
## of them.
func _save_video(entry: String) -> void:
	var folder: String = _read("out", "/tmp").path_join(entry.replace(":", "_") + "_frames")
	DirAccess.make_dir_recursive_absolute(folder)
	for n in int(float(_read("film", "0")) * 60.0):
		await _draw_frames(1)
		if n % 2 == 0:
			get_viewport().get_texture().get_image().save_jpg(folder.path_join("%04d.jpg" % (n / 2)), 0.92)
	info("%s  %d alive" % [entry, horde.get_count()])


func _film(entry: String) -> void:
	if _read("film", "") != "":
		await _save_video(entry)
		return
	var size: Vector2i = Vector2i(480, 270)
	var rows: int = ceili(float(MOMENTS.size()) / COLUMNS)
	var sheet: Image = Image.create(size.x * COLUMNS, size.y * rows, false, Image.FORMAT_RGB8)
	var zoom: float = float(_read("zoom", "1.5"))
	var now: int = 0
	for n in MOMENTS.size():
		await _draw_frames(MOMENTS[n] - now)
		now = MOMENTS[n]
		var image: Image = get_viewport().get_texture().get_image()
		var part: Vector2i = Vector2i(Vector2(image.get_size()) / zoom)
		image = image.get_region(Rect2i((image.get_size() - part) / 2, part))
		image.convert(Image.FORMAT_RGB8)
		image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, size), Vector2i(n % COLUMNS * size.x, n / COLUMNS * size.y))
	var file: String = _read("out", "/tmp").path_join(entry.replace(":", "_") + ".png")
	sheet.save_png(file)
	info("%s  %d alive" % [entry, horde.get_count()])
