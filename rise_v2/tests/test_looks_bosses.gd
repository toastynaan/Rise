extends Node
## Not a test: takes pictures of a boss in its poses, in a small window.
##
##   tests/run_looks.sh sheet=bosses out=/some/dir boss=aldren poses=idle,fell_hit
##
## boss=all shows the six side by side. half=2 shows what the second half shows.

const _FOLDER: String = "res://resources/enemies/bosses/%s.tres"
const _ALL: Array[String] = ["aldren", "halvard", "ghorrad", "veyra", "vharoth", "first_risen"]
const _SCENES: Array[String] = ["seal_warden", "throne_king", "vein_eater", "bell_saint", "ashen_wyrm", "first_risen"]

var _options: Dictionary = {"out": "/tmp", "boss": "all", "poses": "idle", "half": "1", "turn": "25", "gap": "9"}


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.split("=")
		if parts.size() == 2:
			_options[parts[0]] = parts[1]
	get_window().mode = Window.MODE_WINDOWED
	get_window().content_scale_factor = 1.0
	get_window().size = Vector2i(1800, 760)
	_light()
	var gap: float = float(_options["gap"])
	var names: PackedStringArray = PackedStringArray(_ALL)
	var poses: PackedStringArray = String(_options["poses"]).split(",")
	if _options["boss"] != "all":
		names = PackedStringArray()
		for n in poses.size():
			names.append(_options["boss"])
	for n in names.size():
		var x: float = (n - (names.size() - 1) * 0.5) * gap
		_show(names[n], poses[n % poses.size()], x)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.fov = 40.0
	var back: float = maxf(names.size() * gap * 0.66, 14.0)
	camera.look_at_from_position(Vector3(0.0, 4.5 + back * 0.12, -back), Vector3(0.0, 2.9, 0.0))
	# Drawn by hand: a window behind another one is not drawn by itself.
	for n in 20:
		await get_tree().process_frame
	RenderingServer.force_draw()
	var path: String = "%s/boss_%s_%s.png" % [_options["out"], _options["boss"], _options.get("name", poses[0])]
	get_viewport().get_texture().get_image().save_png(path)
	print("INFO  ", path)
	get_tree().quit()


func _show(boss: String, pose: String, x: float) -> void:
	var scene: Node = (load("res://scenes/enemies/%s.tscn" % _SCENES[_ALL.find(boss)]) as PackedScene).instantiate()
	var size: float = scene.get("body_scale")
	scene.free()
	var rig: BossRig = BossRig.new()
	rig.look = load(_FOLDER % boss) as BossLook
	rig.tint = Color.WHITE
	rig.walk_speed = 0.0
	add_child(rig)
	rig.scale = Vector3.ONE * size
	rig.position = Vector3(x, 0.0, 0.0)
	rig.rotation.y = deg_to_rad(float(_options["turn"]))
	if _options["half"] == "2":
		for joint in rig.look.hidden:
			rig.show_joint(joint, true)
		if rig.joints.has(&"hammer"):
			rig.show_joint(&"throne", false)
		if rig.look.poses.has(&"idle_2"):
			rig.change_stance(&"idle_2", 0.01)
		rig.set_glow(rig.look.second_glow, 0.01)
	if rig.look.poses.has(StringName(pose)):
		rig.pose(StringName(pose), 0.01)


func _light() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 150.0, 0.0)
	sun.shadow_enabled = true
	sun.light_energy = 1.5
	add_child(sun)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("2a3140")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("8fa0c0")
	world.environment.ambient_light_energy = 0.8
	world.environment.glow_enabled = true
	add_child(world)
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2.ONE * 200.0
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = floor_mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color("3c4654")
	ground.material_override = material
	add_child(ground)
