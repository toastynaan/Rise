extends SceneTree
## The shared part of the scene-builder scripts in this folder. It is not
## run by itself.
##
## A builder extends this file. It makes `_root` and the three materials,
## adds nodes with the helpers below, then calls _save().

const WALL_HEIGHT: float = 5.0

## The root of the scene being built. Every node added is saved with it.
var _root: Node3D
var _floor_material: Material
var _wall_material: Material
var _block_material: Material
var _torch_count: int = 0
var _crate_count: int = 0


## Writes the scene to `path` and ends the script.
func _save(path: String) -> void:
	var packed: PackedScene = PackedScene.new()
	packed.pack(_root)
	var result: Error = ResourceSaver.save(packed, path)
	print("Saved ", path, " result=", result)
	_root.free()
	quit()



## A solid wall. `base` is the middle of the wall's base.
func _add_wall(node_name: String, base: Vector3, size: Vector3) -> void:
	_add_box(node_name, base + Vector3.UP * size.y * 0.5, size, _wall_material)


func _add_box(node_name: String, center: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = center
	_own(body)

	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "CollisionShape3D"
	collider.shape = shape
	body.add_child(collider)
	collider.owner = _root

	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = box
	body.add_child(mesh)
	mesh.owner = _root
	return body


func _add_scene(node_name: String, path: String, position: Vector3) -> Node3D:
	var scene: PackedScene = load(path)
	var node: Node = scene.instantiate()
	node.name = node_name
	_own(node)
	var spatial: Node3D = node as Node3D
	if spatial != null:
		spatial.position = position
	return spatial


## Adds a node that is just a built-in node with one of our scripts on it.
func _add_scripted(node: Node, node_name: String, script_path: String) -> Node:
	node.name = node_name
	node.set_script(load(script_path))
	_own(node)
	return node


func _own(node: Node) -> void:
	_root.add_child(node)
	node.owner = _root


## The three stones of a level. Call it before adding any box.
func _make_materials(wall: Color, ground: Color, block: Color) -> void:
	_wall_material = _make_stone(wall, Vector2(1.0, 0.5))
	_floor_material = _make_stone(ground, Vector2(1.5, 0.75))
	_block_material = _make_stone(block, Vector2(0.75, 0.75))


func _make_stone(color: Color, brick: Vector2) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://shaders/stone.gdshader")
	material.set_shader_parameter("stone_color", color)
	material.set_shader_parameter("brick_size", brick)
	return material


## Cold moonlight from above, dark blue fog and warm torches: the look of
## every level.
func _add_mood(world_script: String = "") -> void:
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-56.0, 32.0, 0.0)
	moon.light_color = Color(0.80, 0.86, 1.0)
	moon.light_energy = 1.5
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 70.0
	_own(moon)

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.03, 0.055)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.58, 0.64)
	environment.ambient_light_energy = 1.0
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.5
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_hdr_threshold = 1.1
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.10, 0.10, 0.14)
	environment.fog_density = 0.009
	environment.ssao_enabled = true
	environment.ssao_radius = 1.4
	environment.ssao_intensity = 2.2
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.12
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = environment
	if world_script == "":
		_own(world)
	else:
		_add_scripted(world, "WorldEnvironment", world_script)


## A torch on a wall face. `out` points from the wall into the room.
func _add_torch(face: Vector3, out: Vector3, color: Color = Color(1.0, 0.56, 0.24)) -> void:
	_torch_count += 1
	var torch: Node3D = _add_scripted(Node3D.new(), "Torch%02d" % _torch_count, "res://scripts/world/torch.gd") as Node3D
	torch.position = face + Vector3.UP * 2.3
	torch.rotation.y = atan2(-out.x, -out.z)
	torch.set("light_color", color)


## A crate that smashes. Two high when `is_tall`.
func _add_crate(position: Vector3, is_tall: bool = false) -> void:
	_crate_count += 1
	var crate: Node3D = StaticBody3D.new()
	_add_scripted(crate, "Crate%02d" % _crate_count, "res://scripts/destruction/smash_prop.gd")
	crate.position = position
	crate.set("size", Vector3(1.3, 1.2, 1.3))
	crate.set("chunks", Vector3i(3, 3, 2))
	if is_tall:
		crate.set("size", Vector3(1.3, 2.2, 1.3))
		crate.set("chunks", Vector3i(2, 5, 2))
	crate.set("break_force", 5.0)
	crate.set("color", Color(0.36, 0.22, 0.12))
	crate.set("brick_size", Vector2(1.3, 0.3))
	crate.set("cracks", 0.0)
	crate.set("chunk_damage", 8.0)
