class_name SealedCourtPiece
extends EmberPiece
## A small court with walls that only a very strong build breaks. Its gate
## opens to a school or to a key, and a gift lies behind it.

const _HALF: float = 6.0
const _HEIGHT: float = 5.2
const _GATE_HALF: float = 3.0
const _STRONG: float = 40.0

var school: int = WorldGate.KEY_ONLY


func _init(holds: Gift = Gift.CHEST, opens_to: int = WorldGate.KEY_ONLY) -> void:
	radius = 9.5
	purpose = Purpose.SECRET
	gift = holds
	school = opens_to


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 8.5, 5.0)
	shape.paint_disc(WorldShape.PATH, spot.out(0.0, -7.0), 2.0, 4.0)
	shape.paint_disc(WorldShape.WORN, spot.at, 5.0, 7.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: WorldMason = world.mason
	var force: float = mason.force
	mason.force = _STRONG
	var corners: Array[Vector2] = [spot.out(-_GATE_HALF, -_HALF), spot.out(-_HALF, -_HALF), spot.out(-_HALF, _HALF), spot.out(_HALF, _HALF), spot.out(_HALF, -_HALF), spot.out(_GATE_HALF, -_HALF)]
	for n in corners.size() - 1:
		mason.add_wall(corners[n], corners[n + 1], _HEIGHT, 1.5)
	var fires: EmberFires = EmberFires.new()
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = spot.out(side * _HALF, -_HALF)
		fires.light(world.on_ground(at) + Vector3.UP * 6.6, 1.9, 2.8, mason.add_tower(at, 1.5, 7.0)[-1])
	mason.force = force
	world.add(fires, "Fires")
	var gate: WorldGate
	if school == WorldGate.KEY_ONLY:
		gate = world.add_gate("seal_gate", spot.out(0.0, -_HALF), "Sealed Armory", school, spot.yaw)
		gate.set("color", Color(0.72, 0.62, 1.0))
	else:
		gate = world.add_gate("seal_gate", spot.out(0.0, -_HALF), "Wall of Fire", school, spot.yaw)
		gate.set("color", Color(1.0, 0.36, 0.08))
	add_gift(world, spot.out(0.0, 1.5), spot.yaw)
	add_kegs(world, [spot.out(-4.0, 4.0), spot.out(-2.9, 4.4), spot.out(4.0, 4.1), spot.out(4.2, 2.9)] as Array[Vector2])
