extends SceneTree
## Builds scenes/arenas/spike_arena.tscn, the sandbox arena. The tests and
## the benchmark run in it, and it is a place to try abilities.
##
## Run from the project folder:
##   godot --headless -s tools/build_spike_arena.gd
##
## Running it again replaces the scene, so edits made to the scene in the
## editor are lost. Change the layout here, or stop using this script once
## the level is edited by hand.
##
## Layout rule: the swarm reads the level through a grid of 1.5 m cells
## (see NavGrid). Keep wall faces on multiples of 1.5 m so enemies stop
## flush against them. Walls must be taller than 3 m. Anything up to 2.5 m
## can be climbed.

const OUTPUT_PATH: String = "res://scenes/arenas/spike_arena.tscn"
const WALL_HEIGHT: float = 5.0

var _root: Node3D
var _floor_material: StandardMaterial3D
var _wall_material: StandardMaterial3D
var _block_material: StandardMaterial3D


func _initialize() -> void:
	_build()


func _build() -> void:
	# Wait for startup to finish so autoloads exist when scenes are loaded.
	await process_frame
	_root = Node3D.new()
	_root.name = "SpikeArena"
	_floor_material = _make_material(Color(0.17, 0.18, 0.22))
	_wall_material = _make_material(Color(0.27, 0.28, 0.35))
	_block_material = _make_material(Color(0.33, 0.33, 0.4))

	_add_lighting()
	_add_box("Floor", Vector3(0.0, -0.5, 0.0), Vector3(96.0, 1.0, 96.0), _floor_material)
	_add_perimeter()
	_add_pillars()
	_add_platform()
	_add_dividing_walls()
	_add_vault()
	_add_blocks()

	_add_scene("Horde", "res://scenes/horde/horde.tscn", Vector3.ZERO)
	_add_scene("Gore", "res://scenes/gore/gore.tscn", Vector3.ZERO)
	_add_scripted(MultiMeshInstance3D.new(), "XpOrbs", "res://scripts/progression/xp_orbs.gd")
	_add_scene("Player", "res://scenes/player/player.tscn", Vector3(0.0, 0.0, 3.0))
	_add_scene("Hud", "res://scenes/ui/hud.tscn", Vector3.ZERO)
	var debug: Node = load("res://scenes/ui/debug_hud.tscn").instantiate()
	debug.name = "DebugHud"
	debug.set("start_visible", true)
	_own(debug)
	_add_scripted(Node.new(), "SandboxSetup", "res://scripts/world/sandbox_setup.gd")
	_add_scripted(Node.new(), "RestartOnPlayerDeath", "res://scripts/world/restart_on_player_death.gd")

	var packed: PackedScene = PackedScene.new()
	packed.pack(_root)
	var result: Error = ResourceSaver.save(packed, OUTPUT_PATH)
	print("Saved ", OUTPUT_PATH, " result=", result)
	_root.free()
	quit()


func _add_perimeter() -> void:
	_add_wall("WallNorth", Vector3(0.0, 0.0, -44.25), Vector3(90.0, WALL_HEIGHT, 1.5))
	_add_wall("WallSouth", Vector3(0.0, 0.0, 44.25), Vector3(90.0, WALL_HEIGHT, 1.5))
	_add_wall("WallWest", Vector3(-44.25, 0.0, 0.0), Vector3(1.5, WALL_HEIGHT, 87.0))
	_add_wall("WallEast", Vector3(44.25, 0.0, 0.0), Vector3(1.5, WALL_HEIGHT, 87.0))


func _add_pillars() -> void:
	var index: int = 0
	for corner: Vector2 in [Vector2(12.0, 12.0), Vector2(-12.0, 12.0), Vector2(12.0, -12.0), Vector2(-12.0, -12.0)]:
		index += 1
		_add_wall("Pillar%d" % index, Vector3(corner.x, 0.0, corner.y), Vector3(3.0, WALL_HEIGHT, 3.0))


## A raised platform with a ramp. Enemies climb its sides or walk the ramp.
func _add_platform() -> void:
	_add_box("Platform", Vector3(0.0, 0.9, -22.5), Vector3(12.0, 1.8, 9.0), _block_material)
	# The ramp's top runs from the platform edge (x = 6, y = 1.8) down to
	# the floor (x = 13.5, y = 0).
	var ramp: Node3D = _add_box("Ramp", Vector3(9.692, 0.657, -23.25), Vector3(7.713, 0.5, 4.5), _block_material)
	ramp.rotation_degrees = Vector3(0.0, 0.0, -13.5)


## Two long walls with a breakable section in each.
func _add_dividing_walls() -> void:
	_add_wall("LongWallA", Vector3(-19.5, 0.0, 15.75), Vector3(21.0, WALL_HEIGHT, 1.5))
	_add_breakable("BreakableA", Vector3(-6.0, 0.0, 15.75), 0.0)
	_add_wall("LongWallB", Vector3(4.5, 0.0, 15.75), Vector3(15.0, WALL_HEIGHT, 1.5))

	_add_wall("SideWallA", Vector3(21.75, 0.0, 1.5), Vector3(1.5, WALL_HEIGHT, 21.0))
	_add_breakable("BreakableB", Vector3(21.75, 0.0, 15.0), 90.0)
	_add_wall("SideWallB", Vector3(21.75, 0.0, 24.0), Vector3(1.5, WALL_HEIGHT, 12.0))


## A sealed room. The only way in is through its breakable wall.
func _add_vault() -> void:
	_add_wall("VaultNorth", Vector3(-27.0, 0.0, -30.75), Vector3(15.0, WALL_HEIGHT, 1.5))
	_add_wall("VaultWest", Vector3(-33.75, 0.0, -24.0), Vector3(1.5, WALL_HEIGHT, 12.0))
	_add_wall("VaultEast", Vector3(-20.25, 0.0, -24.0), Vector3(1.5, WALL_HEIGHT, 12.0))
	_add_wall("VaultSouthLeft", Vector3(-32.25, 0.0, -17.25), Vector3(4.5, WALL_HEIGHT, 1.5))
	_add_wall("VaultSouthRight", Vector3(-21.75, 0.0, -17.25), Vector3(4.5, WALL_HEIGHT, 1.5))
	_add_breakable("BreakableVault", Vector3(-27.0, 0.0, -17.25), 0.0)


## Low blocks the player can jump onto and enemies can climb.
func _add_blocks() -> void:
	_add_box("BlockA", Vector3(15.0, 0.75, 21.0), Vector3(3.0, 1.5, 3.0), _block_material)
	_add_box("BlockB", Vector3(-15.0, 0.75, -3.0), Vector3(3.0, 1.5, 3.0), _block_material)
	_add_box("BlockC", Vector3(30.0, 1.0, -15.0), Vector3(6.0, 2.0, 6.0), _block_material)


func _add_lighting() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	sun.light_color = Color(0.86, 0.88, 1.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	_own(sun)

	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.03, 0.05)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.4, 0.55)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = environment
	_own(world)


## A solid wall. `base` is the middle of the wall's base.
func _add_wall(node_name: String, base: Vector3, size: Vector3) -> void:
	_add_box(node_name, base + Vector3.UP * size.y * 0.5, size, _wall_material)


func _add_breakable(node_name: String, base: Vector3, turn_degrees: float) -> void:
	var wall: Node3D = _add_scene(node_name, "res://scenes/props/breakable_wall.tscn", base)
	wall.rotation_degrees = Vector3(0.0, turn_degrees, 0.0)


func _add_box(node_name: String, center: Vector3, size: Vector3, material: StandardMaterial3D) -> StaticBody3D:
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


func _make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material
