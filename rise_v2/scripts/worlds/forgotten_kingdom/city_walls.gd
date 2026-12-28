class_name CityWalls
extends RefCounted
## The walls around the city, which close off the map, and the broken gate in
## the south through which the player came. Behind the gate one still sees the
## forest of the floor above. None of it breaks.
##
##   CityWalls.build(world)

## The inner face of the walls, from the middle of the map.
const FACE: float = 112.5
const _HEIGHT: float = 11.0
const _PART: float = 15.0
const _THICK: float = 5.0
const _GATE_HALF: float = 6.0


static func build(world: WorldFloor) -> void:
	var parts: Array[Transform3D] = []
	var towers: Array[Transform3D] = []
	for side in 4:
		# The palace closes the north, and the gate stands in the south.
		var turn: float = side * PI * 0.5
		for n in 16:
			var along: float = (n - 7.5) * _PART
			var at: Vector2 = Vector2(along, FACE + _THICK * 0.5).rotated(-turn)
			var is_gate: bool = side == 0 and absf(along) < 20.0
			var is_palace: bool = side == 2 and absf(along) < 60.0
			if is_gate or is_palace:
				continue
			parts.append(_stand(world, at, turn))
			if n % 3 == 1:
				towers.append(_stand(world, Vector2(along + _PART * 0.5, FACE + 1.4).rotated(-turn), turn))
	world.add_batch(_make_wall(), KingdomLook.get_firm_stone(), parts)
	world.add_batch(_make_tower(), KingdomLook.get_firm_stone(), towers)
	for side: float in [-1.0, 1.0]:
		var middle: float = side * (FACE + _THICK * 0.5)
		for n in 4:
			world.add_blocker(Vector2(middle, (n - 1.5) * 60.0), Vector3(_THICK, 16.0, 60.0))
			world.add_blocker(Vector2((n - 1.5) * 60.0, FACE + _THICK * 0.5), Vector3(60.0, 16.0, _THICK))
		world.add_blocker(Vector2(side * 63.0, -FACE - _THICK * 0.5), Vector3(114.0 - 12.0, 16.0, _THICK))
	_add_gate(world)
	_add_forest(world)


static func _stand(world: WorldFloor, at: Vector2, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), world.on_ground(at.clamp(Vector2.ONE * -119.0, Vector2.ONE * 119.0)) * Vector3(0.0, 1.0, 0.0) + Vector3(at.x, 0.0, at.y))


## One part of the wall, which looks to its -Z.
static func _make_wall() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(0.0, _HEIGHT * 0.5 - 3.0, 0.0), Vector3(_PART + 0.1, _HEIGHT + 6.0, _THICK))
	blocks.add_box(Vector3(0.0, -0.6, 0.0), Vector3(_PART + 0.1, 4.0, _THICK + 1.0))
	blocks.add_box(Vector3(0.0, _HEIGHT - 0.6, 0.0), Vector3(_PART + 0.1, 0.8, _THICK + 1.2))
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * _PART * 0.25, _HEIGHT * 0.36 - 1.0, -_THICK * 0.5 - 0.5), Vector3(1.5, _HEIGHT * 0.86, 1.6))
	for n in 5:
		if n != 3:
			blocks.add_box(Vector3((n - 2) * _PART * 0.2, _HEIGHT + 0.7, -_THICK * 0.5), Vector3(1.8, 1.9, 0.9))
	return blocks.make()


static func _make_tower() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.DOWN * 3.0, 4.6, 4.0, _HEIGHT + 8.5, 8)
	blocks.add_drum(Vector3.UP * (_HEIGHT + 4.6), 4.0, 4.9, 1.0, 8)
	blocks.add_drum(Vector3.UP * (_HEIGHT + 5.6), 4.9, 4.9, 0.6, 8)
	for n in 8:
		if n % 5 != 2:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + 0.5) / 8.0) * 4.1
			blocks.add_box(out + Vector3.UP * (_HEIGHT + 7.0), Vector3(0.7, 1.7, 1.6), Basis(Vector3.UP, -atan2(out.z, out.x)))
	return blocks.make()


## Two great towers, one of them broken, an arch between them, and the rubble
## that has closed the way back.
static func _add_gate(world: WorldFloor) -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	var z: float = FACE + 1.5
	for side: float in [-1.0, 1.0]:
		var foot: Vector3 = Vector3(side * 13.5, -3.0, z)
		var height: float = 25.0 - 7.0 * maxf(side, 0.0)
		blocks.add_drum(foot, 7.2, 6.3, height, 10)
		for level: float in [0.34, 0.68]:
			blocks.add_drum(foot + Vector3.UP * height * level, 7.0, 6.9, 0.7, 10)
		if side < 0.0:
			blocks.add_drum(foot + Vector3.UP * height, 6.3, 7.4, 1.2, 10)
			for n in 10:
				var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + 0.5) / 10.0) * 6.6
				blocks.add_box(foot + Vector3.UP * (height + 2.0) + out, Vector3(0.8, 2.0, 2.0), Basis(Vector3.UP, -atan2(out.z, out.x)))
		else:
			for n in 6:
				var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 9.0) * 4.6
				blocks.add_box(foot + Vector3.UP * (height + 0.9 * n) + out, Vector3(3.0, 1.0 + 1.9 * n, 3.0), Basis(Vector3.UP, -TAU * n / 9.0))
		blocks.add_box(Vector3(side * (_GATE_HALF + 0.9), 4.5, z), Vector3(2.4, 11.0, 6.0))
	for n in 11:
		if n == 3 or n == 4:
			continue
		var angle: float = PI * (n + 0.5) / 11.0
		var out: Vector3 = Vector3(cos(angle), sin(angle), 0.0) * (_GATE_HALF + 1.0)
		blocks.add_box(Vector3(0.0, 9.5, z) + out, Vector3(2.2, (_GATE_HALF + 2.0) * PI / 11.0, 6.0), Basis(Vector3.BACK, angle))
	world.add_mesh(blocks.make(), KingdomLook.get_firm_stone(), Vector3.UP * KingdomLand.RIM)
	var rubble: Array[Transform3D] = []
	for n in 26:
		var size: float = world.dice.randf_range(1.1, 3.2)
		var place: Vector3 = Vector3(world.dice.randf_range(-6.5, 6.5), KingdomLand.RIM + size * 0.2, FACE + world.dice.randf_range(0.0, 4.0))
		rubble.append(Transform3D(Basis.from_euler(Vector3(n, n * 2.1, n * 0.7)).scaled(Vector3(size, size * 0.8, size)), place))
	world.add_batch(RockShapes.get_lump(0.8), ForestLook.get_rock(), rubble)


## A sunny meadow with trees behind the gate and the southern walls.
static func _add_forest(world: WorldFloor) -> void:
	var meadow: PlaneMesh = PlaneMesh.new()
	meadow.size = Vector2(240.0, 60.0)
	world.add_mesh(meadow, ForestLook.get_flat(world.mood.pool_color), Vector3(0.0, KingdomLand.RIM - 0.4, 148.0), Vector3.ZERO, false)
	for kind: TreeShapes.Kind in TreeShapes.Kind.values():
		var places: Array[Transform3D] = []
		for n in 14:
			var x: float = world.dice.randf_range(-115.0, 115.0)
			if absf(x) < 5.0:
				x += 12.0
			var size: float = world.dice.randf_range(1.2, 1.9)
			places.append(Transform3D(Basis(Vector3.UP, n * 2.0).scaled(Vector3.ONE * size), Vector3(x, KingdomLand.RIM - 0.5, world.dice.randf_range(124.0, 146.0))))
		world.add_batch(TreeShapes.make_wood(kind), ForestLook.get_bark(), places, false)
		world.add_batch(TreeShapes.make_crown(kind, true), ForestLook.get_leaves(false), places, false)
