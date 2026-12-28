class_name StoneHallPiece
extends WorldPiece
## A low roof of rock on three pillars, full of hanging stones. Every blast
## below brings some of them down. The roof itself is only to look at.

const _STONES: int = 11
const _ROOF: float = 17.0


func _init() -> void:
	radius = 13.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.85, 3.5)


func build(world: WorldFloor, spot: Spot) -> void:
	var turn: float = spot.dice.randf() * TAU
	for n in 3:
		var out: Vector2 = Vector2.from_angle(TAU * n / 3.0 + turn) * 10.4
		CaveRocks.add_pillar(world, spot.out(out.x, out.y), 1.5, _ROOF + 3.0, n, turn + n)
	_add_roof(world, spot, turn)
	var places: PackedVector2Array = PackedVector2Array()
	for attempt in _STONES * 8:
		var at: Vector2 = Vector2.from_angle(spot.dice.randf() * TAU) * sqrt(spot.dice.randf()) * 9.0
		if places.size() < _STONES and _is_apart(places, at):
			places.append(at)
			var tip: float = spot.dice.randf_range(7.0, 11.0)
			DepthsHangingStone.hang(world, spot.out(at.x, at.y), tip, _ROOF - tip + 1.0, spot.dice.randf_range(1.0, 1.8))
	DepthsProps.of(world).strew(DepthsProps.Kind.STUB, spot.at, 3.0, radius, 14, spot.dice, 0.9, 2.4)
	DepthsProps.of(world).strew(DepthsProps.Kind.SHARD, spot.at, 6.0, radius, 8, spot.dice)


func _add_roof(world: WorldFloor, spot: Spot, turn: float) -> void:
	var place: Vector3 = world.on_ground(spot.at) + Vector3.UP * (_ROOF + 1.6)
	var roof: MeshInstance3D = world.add_mesh(RockShapes.get_lump(0.7), DepthsLook.get_giant(false), place, Vector3(0.0, turn, 0.04), false)
	roof.scale = Vector3(27.0, 7.0, 25.0)
	var over: MeshInstance3D = world.add_mesh(RockShapes.get_lump(0.9), DepthsLook.get_giant(false), place + Vector3(3.0, 3.6, -2.0), Vector3(0.0, turn + 1.0, 0.0), false)
	over.scale = Vector3(17.0, 7.0, 15.0)


func _is_apart(places: PackedVector2Array, at: Vector2) -> bool:
	for other in places:
		if other.distance_to(at) < 3.4:
			return false
	return true
