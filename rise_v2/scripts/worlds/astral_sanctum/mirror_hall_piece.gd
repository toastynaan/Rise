class_name MirrorHallPiece
extends WorldPiece
## Two rings of standing mirrors on a floor of marble. Running through one
## shatters it, and its shards cut whoever follows. In the middle, out of
## sight until some of them are gone, is a chest.

const _OUTER: float = 9.6
const _INNER: float = 5.2
const _IN_OUTER: int = 11
const _IN_INNER: int = 6
## One of so many is missing.
const _MISSING: float = 0.12


func _init() -> void:
	radius = 11.0
	purpose = Purpose.SECRET


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 10.5, 3.0)
	shape.paint_disc(WorldShape.WORN, spot.at, 9.0, 12.0)


func build(world: WorldFloor, spot: Spot) -> void:
	_add_ring(world, spot, _OUTER, _IN_OUTER, 0.0)
	_add_ring(world, spot, _INNER, _IN_INNER, 0.5)
	world.add_chest(spot.at)
	var splinters: Array[Transform3D] = []
	for n in 18:
		var place: Vector3 = world.on_ground(spot.at + Vector2.from_angle(spot.dice.randf() * TAU) * spot.dice.randf_range(1.0, 9.0)) + Vector3.UP * spot.dice.randf_range(6.0, 11.0)
		splinters.append(Transform3D(Basis.from_euler(Vector3(spot.dice.randf(), spot.dice.randf(), spot.dice.randf()) * TAU).scaled(Vector3(0.5, 0.9, 0.06) * spot.dice.randf_range(0.6, 1.6)), place))
	world.add_batch(WorldMason.get_box(Vector3.ONE), StarMirror.get_glass(), splinters, false)
	world.add_light(world.on_ground(spot.at) + Vector3.UP * 3.5, AstralLook.CYAN, 1.8, 14.0)


func _add_ring(world: WorldFloor, spot: Spot, out: float, count: int, shift: float) -> void:
	for n in count:
		if spot.dice.randf() < _MISSING:
			continue
		var angle: float = TAU * (n + shift) / count
		var mirror: StarMirror = StarMirror.new()
		world.put(world.add(mirror, "Mirror"), spot.out(cos(angle) * out, sin(angle) * out), spot.yaw + PI * 0.5 - angle + spot.dice.randf_range(-0.12, 0.12))
