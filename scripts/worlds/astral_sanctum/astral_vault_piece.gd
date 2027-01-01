class_name AstralVaultPiece
extends WorldPiece
## A court with high walls that only the strongest builds can break, and one
## gate. What is inside is worth it. While gravity is low, a good jump goes
## over the wall too: that is no mistake.

const _WALL: float = 5.4
const _HARD: float = 40.0
const _SIZE: Vector2 = Vector2(13.5, 12.5)

var _title: String = ""
var _school: int = WorldGate.KEY_ONLY


func _init(title: String = "Sealed Vault", school: int = WorldGate.KEY_ONLY) -> void:
	radius = 10.0
	purpose = Purpose.REWARD
	_title = title
	_school = school


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 9.0, 4.0)
	shape.paint_disc(WorldShape.WORN, spot.at, 6.0, 9.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: WorldMason = world.mason
	mason.material = AstralLook.get_marble(0.0, 1.0)
	mason.force = _HARD
	mason.dust_color = AstralLook.DUST
	mason.add_house(spot.at, _SIZE, _WALL, spot.yaw, 0.0, false, 6.0)
	var gate: SealGate = world.add_gate("seal_gate", spot.out(0.0, -_SIZE.y * 0.5), _title, _school, spot.yaw) as SealGate
	gate.color = AstralLook.GOLD
	if _school != WorldGate.KEY_ONLY:
		gate.color = Schools.color_of(_school)
	world.add_chest(spot.out(-2.2, 2.0))
	# A key is harder to come by than a school.
	if _school == WorldGate.KEY_ONLY:
		world.add_chest(spot.out(2.2, 2.0))
	var jars: Array[Vector2] = []
	for n in 6:
		jars.append(spot.out(-5.0 + 2.0 * n, 4.6))
	AstralProps.add_jars(world, jars)
	_add_crown(world, spot)


## Splinters of its roof hang over it, so that it is seen from afar.
func _add_crown(world: WorldFloor, spot: Spot) -> void:
	var pieces: Array[Transform3D] = []
	for n in 12:
		var angle: float = TAU * n / 12.0
		var out: Vector2 = spot.out(cos(angle) * 5.0, sin(angle) * 5.0)
		pieces.append(Transform3D(Basis(Vector3.UP, spot.yaw - angle).scaled(Vector3(1.5, 0.7, 2.4) * spot.dice.randf_range(0.7, 1.1)), world.on_ground(out) + Vector3.UP * spot.dice.randf_range(8.0, 11.5)))
	DriftBatch.add_marble(world, WorldMason.get_box(Vector3.ONE), pieces)
