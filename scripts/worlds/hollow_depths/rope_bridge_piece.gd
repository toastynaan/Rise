class_name RopeBridgePiece
extends WorldPiece
## A chasm with a rope bridge over it. The bridge runs from front to back, the
## chasm from side to side. A thin span of rock carries the planks, so the swarm
## can cross as well, a few at a time.

const _HALF_CHASM: float = 4.4
const _HALF_BRIDGE: float = 2.3
const _ENDS: float = 8.2


func _init() -> void:
	radius = 14.0
	purpose = Purpose.MOVEMENT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.8, 3.0)
	shape.dig_line(PackedVector2Array([spot.out(-radius, 0.0), spot.out(radius, 0.0)]), _HALF_CHASM)
	shape.fill_line(spot.out(0.0, -_ENDS), spot.out(0.0, _ENDS), _HALF_BRIDGE)
	shape.paint_line(WorldShape.WORN, spot.out(0.0, -radius), spot.out(0.0, radius), 1.4, 3.4)


func build(world: WorldFloor, spot: Spot) -> void:
	var height: float = world.shape.get_height(spot.at)
	_add_planks(world, spot, height)
	_add_ropes(world, spot, height)
	for side: float in [-1.0, 1.0]:
		DepthsProps.of(world).put(DepthsProps.Kind.LAMP, spot.out(side * 3.6, side * (_ENDS + 0.6)), spot.yaw + PI * 0.5 * (1.0 - side))
	DepthsProps.of(world).strew(DepthsProps.Kind.CRATE, spot.out(-5.0, _ENDS + 2.2), 0.0, 2.0, 4, spot.dice, 0.9, 1.2)
	DepthsProps.of(world).strew(DepthsProps.Kind.SHARD, spot.out(6.0, -_ENDS - 1.0), 0.0, 3.5, 6, spot.dice)


func _add_planks(world: WorldFloor, spot: Spot, height: float) -> void:
	var plank: MeshBlocks = MeshBlocks.new()
	plank.add_box(Vector3.ZERO, Vector3(_HALF_BRIDGE * 2.0 + 1.2, 0.14, 0.46))
	var places: Array[Transform3D] = []
	var count: int = roundi(_ENDS * 2.0 / 0.56)
	for n in count + 1:
		if spot.dice.randf() < 0.07:
			continue
		var at: Vector2 = spot.out(spot.dice.randf_range(-0.12, 0.12), lerpf(-_ENDS, _ENDS, float(n) / count))
		var turn: Basis = Basis(Vector3.UP, spot.yaw + spot.dice.randf_range(-0.06, 0.06)) * Basis(Vector3.BACK, spot.dice.randf_range(-0.03, 0.03))
		places.append(Transform3D(turn, Vector3(at.x, maxf(height, world.shape.get_height(at)) + 0.03, at.y)))
	world.add_batch(plank.make(), DepthsLook.get_wood(), places, false)


## Posts at both ends, and two ropes on each side that hang between them.
func _add_ropes(world: WorldFloor, spot: Spot, height: float) -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	var out: float = _HALF_BRIDGE + 0.7
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			blocks.add_limb(Vector3(side * out, -0.6, end * _ENDS), Vector3(side * (out + 0.15), 2.3, end * (_ENDS + 0.2)), 0.20, 0.16, 6)
		for top: float in [2.05, 1.05]:
			var points: Array[Vector3] = []
			var thick: Array[float] = []
			for n in 9:
				var share: float = n / 4.0 - 1.0
				points.append(Vector3(side * out, top - 0.85 * (1.0 - share * share), share * _ENDS))
				thick.append(0.055)
			blocks.add_curve(points, thick, 4)
		for n in 7:
			var share: float = (n + 1) / 4.0 - 1.0
			var sag: float = 0.85 * (1.0 - share * share)
			blocks.add_limb(Vector3(side * out, 0.0, share * _ENDS), Vector3(side * out, 2.05 - sag, share * _ENDS), 0.035, 0.035, 3)
	world.add_mesh(blocks.make(), DepthsLook.get_wood(), Vector3(spot.at.x, height, spot.at.y), Vector3(0.0, spot.yaw, 0.0))
