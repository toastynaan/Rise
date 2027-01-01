extends "res://tests/test_harness.gd"
## Takes screenshots of a build in action. Not a test.
## Run with: tests/run_shots.sh. The options are explained there.

const START: Vector3 = Vector3(0.0, 0.0, 3.0)

var _is_running: bool = false


## level=forest takes the pictures in the forest.
func _get_scene_path() -> String:
	if "level=forest" in OS.get_cmdline_user_args():
		return "res://scenes/floors/forest.tscn"
	return ARENA_SCENE


func _process(delta: float) -> void:
	if _is_running:
		var rig: CameraRig = player.get_node("CameraPivot")
		rig.set_look_angles(rig.get_yaw() + 0.35 * delta, deg_to_rad(-24.0))


func _run_tests() -> void:
	var options: Dictionary = {}
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280, 720)
	await place(START)
	if arena.has_node("Run"):
		await get_tree().create_timer(2.0).timeout
		arena.get_node("Run/Pacing").set_physics_process(false)
		silence_abilities()
	spawner.spawn_rate = 80.0
	spawner.target_count = int(options.get("crowd", "150"))
	horde.health_scale = float(options.get("health", "1"))
	for id: String in String(options.get("fusions", "")).split(",", false):
		TrainingBuild.unlock_fusion(player, StringName(id))
	for entry: String in String(options.get("abilities", "")).split(",", false):
		var parts: PackedStringArray = entry.split(":")
		var tier: int = 0
		var form: int = 0
		if parts.size() > 1:
			tier = int(parts[1])
		if parts.size() > 2:
			form = int(parts[2])
		TrainingBuild.set_ability(player, StringName(parts[0]), tier, form, 0, parts.size() > 3)
	if options.has("class"):
		var chosen: PackedStringArray = String(options["class"]).split(":")
		TrainingBuild.set_class(player, StringName(chosen[0]), int(chosen[1]))
	for id: String in String(options.get("traits", "")).split(",", false):
		player.traits.add(StringName(id))
	if options.get("run", "1") == "1":
		_is_running = true
		Input.action_press("move_forward")
	if options.has("at"):
		var spot: PackedStringArray = String(options["at"]).split(":")
		var at: Vector3 = Vector3(float(spot[0]), 0.0, float(spot[1]))
		at.y = horde.nav.height_at(at) + 0.1
		await place(at)
	if options.has("yaw"):
		(player.get_node("CameraPivot") as CameraRig).set_look_angles(deg_to_rad(float(options["yaw"])), deg_to_rad(-24.0))
	if options.has("slide"):
		player.slide.press()
	var first: float = float(options.get("wait", "5"))
	await get_tree().create_timer(first).timeout
	for n in int(options.get("shots", "4")):
		if options.has("skill"):
			var slot: SkillSlots.Slot = SkillSlots.Slot.PRIMARY
			if options["skill"] == "2":
				slot = SkillSlots.Slot.MOVEMENT
			player.skills.press(slot)
			player.skills.release(slot)
		if options.has("jump"):
			(player.get_node("Jump") as PlayerJump).request()
		await get_tree().create_timer(float(options.get("gap", "0.6"))).timeout
		var image: Image = get_viewport().get_texture().get_image()
		image.resize(1280, 720)
		image.save_png(String(options.get("out", "/tmp")).path_join("shot_%d.png" % n))
	info("%d alive, %d fps, horde step %.2f ms" % [horde.get_count(), Engine.get_frames_per_second(), horde.step_msec])
