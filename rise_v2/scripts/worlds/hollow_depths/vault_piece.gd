class_name VaultPiece
extends WorldPiece
## A hollow in the rock full of crystals, with a gate in its mouth. What opens
## the gate, the plan decides. Inside lies the best this terrace has.
##
##   VaultPiece.new("seal_gate", "Sealed Hollow", WorldGate.KEY_ONLY)

var _gate: String
var _title: String
var _school: int


func _init(gate: String, title: String, school: int) -> void:
	radius = 11.0
	purpose = Purpose.SECRET
	_gate = gate
	_title = title
	_school = school


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.9, 3.0)
	shape.paint_disc(WorldShape.VEIN, spot.at, 2.0, 6.5)


func build(world: WorldFloor, spot: Spot) -> void:
	for n in 9:
		var angle: float = -PI * 0.5 + 0.74 + (TAU - 1.48) * n / 8.0
		var out: Vector2 = Vector2.from_angle(angle) * 7.7
		var size: Vector3 = Vector3(6.2, spot.dice.randf_range(6.5, 11.0), 5.2)
		CaveRocks.add_lump(world, spot.out(out.x, out.y), size, spot.yaw - angle)
	world.add_gate(_gate, spot.out(0.0, -7.2), _title, _school, spot.yaw)
	world.add_chest(spot.out(-1.6, 2.4))
	world.add_chest(spot.out(1.6, 2.4))
	SpringCrystal.stand(world, spot.out(0.0, -1.4), spot.yaw + PI, 12.0, 5.0)
	DepthsProps.of(world).strew(DepthsProps.Kind.SHARD, spot.at, 2.4, 4.8, 18, spot.dice, 0.8, 1.9)
	for side: float in [-1.0, 1.0]:
		DepthsProps.of(world).put(DepthsProps.Kind.LAMP, spot.out(side * 4.6, -9.8), spot.yaw + PI * 0.5 * (1.0 - side))
	world.add_light(world.on_ground(spot.at) + Vector3.UP * 3.0, DepthsLook.TEAL, 2.2, 10.0)
