class_name SunkenStair
extends RefCounted
## Where the player came from: the lower end of the stair under the palace of
## the Forgotten Kingdom. Pale steps go up into a gate, and the last sun of the
## city falls through it.
##
##   SunkenStair.build(world, Vector2(0, 103))    its foot. It climbs to +Z

const _STEPS: int = 7
const _WIDTH: float = 11.0
const _TREAD: float = 1.15
const _STEP: float = 0.46
const _STONE: Color = Color(0.64, 0.55, 0.43)
const _SUN: Color = Color(1.0, 0.78, 0.44)


static func build(world: WorldFloor, foot: Vector2) -> void:
	var pale: Material = WorldLook.make_stone(_STONE, 0.0, 1.0, 0.3)
	var floor_height: float = world.shape.get_height(foot)
	for n in _STEPS:
		var size: Vector3 = Vector3(_WIDTH - 0.3 * n, _STEP * (n + 1) + 1.0, _TREAD * (_STEPS - n))
		var at: Vector2 = foot + Vector2(0.0, _TREAD * n + size.z * 0.5)
		world.add_mesh(WorldMason.get_box(size), pale, Vector3(at.x, floor_height - 1.0 + size.y * 0.5, at.y))
		var block: StaticBody3D = world.add_blocker(at, size)
		block.position.y = floor_height - 1.0
	var gate: Vector2 = foot + Vector2(0.0, _TREAD * _STEPS)
	_add_gate(world, gate, floor_height + _STEP * _STEPS, pale)
	world.mason.material = WorldLook.make_stone(_STONE, 0.7, 1.0, 0.3)
	world.mason.force = 14.0
	world.mason.dust_color = _STONE
	for side: float in [-1.0, 1.0]:
		world.mason.add_wall(foot + Vector2(side * 6.6, 1.0), foot + Vector2(side * 6.6, 7.0), 3.2, 1.1, 0.5)


static func _add_gate(world: WorldFloor, at: Vector2, height: float, pale: Material) -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * 5.6, 4.0, 0.0), Vector3(2.4, 12.0, 2.6))
		blocks.add_box(Vector3(side * 5.6, 6.6, 0.0), Vector3(3.0, 0.7, 3.2))
	for n in 9:
		var angle: float = PI * (n + 0.5) / 9.0
		blocks.add_box(Vector3(cos(angle) * 5.6, 7.0 + sin(angle) * 5.0, 0.0), Vector3(2.0, 1.95, 2.3), Basis(Vector3.BACK, angle))
	world.add_mesh(blocks.make(), pale, Vector3(at.x, height, at.y))
	var pane: QuadMesh = QuadMesh.new()
	pane.size = Vector2(10.4, 13.0)
	var sun: StandardMaterial3D = ForestLook.make_glow(_SUN, 1.1)
	sun.disable_fog = true
	world.add_mesh(pane, sun, Vector3(at.x, height + 5.6, at.y + 1.0), Vector3(0.0, PI, 0.0), false)
	world.add_light(Vector3(at.x, height + 5.0, at.y - 4.0), _SUN, 2.6, 20.0)
