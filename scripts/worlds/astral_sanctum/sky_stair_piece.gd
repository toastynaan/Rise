class_name SkyStairPiece
extends WorldPiece
## A stair that leads nowhere. The hill below it can be walked up. Where the
## steps go on without ground, a ring throws the player high over the islands
## and back down to the foot of the hill, through a line of stars.

const _HIGH: float = 6.0
const _FLIGHT_SECONDS: float = 2.6
const _STEPS: int = 16
const _STARS: int = 9

var _top: float = 0.0


func _init() -> void:
	radius = 14.0
	purpose = Purpose.MOVEMENT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	_top = shape.get_height(spot.at) + _HIGH
	shape.level(spot.out(0.0, 3.0), 3.2, 9.5, _top)
	shape.paint_line(WorldShape.PATH, spot.out(0.0, -11.0), spot.out(0.0, 3.0), 2.6, 3.4)
	shape.paint_disc(WorldShape.WORN, spot.out(0.0, 3.0), 2.6, 3.8)


func build(world: WorldFloor, spot: Spot) -> void:
	var from: Vector3 = world.on_ground(spot.out(0.0, 3.0))
	var to: Vector3 = world.on_ground(spot.out(0.0, -10.0))
	var ring: LaunchRing = LaunchRing.new()
	ring.position = from
	ring.target = to
	ring.flight = _FLIGHT_SECONDS
	world.add(ring, "SkyWell")
	_add_steps(world, spot, from)
	_add_stars(world, from, to)
	var lamps: Array[Vector2] = []
	for n in 4:
		for side: float in [-1.0, 1.0]:
			lamps.append(spot.out(side * 3.7, -9.0 + n * 3.2))
	AstralProps.add_lamps(world, lamps)


## The steps go on into the sky, further apart the higher they are.
func _add_steps(world: WorldFloor, spot: Spot, from: Vector3) -> void:
	var steps: Array[Transform3D] = []
	for n in _STEPS:
		var share: float = float(n) / _STEPS
		var bend: float = share * share * 9.0
		var flat: Vector2 = spot.out(bend, 6.5 + n * 1.25) - spot.at
		var place: Vector3 = Vector3(spot.at.x + flat.x, from.y + 0.4 + n * 0.82 + share * share * 5.0, spot.at.y + flat.y)
		var turn: Basis = Basis(Vector3.UP, spot.yaw - share * 0.9) * Basis(Vector3.BACK, 0.10 * sin(n * 2.3) * share * 3.0)
		steps.append(Transform3D(turn.scaled_local(Vector3(4.6 - share * 1.4, 0.42, 1.25)), place))
	DriftBatch.add_marble(world, WorldMason.get_box(Vector3.ONE), steps, 0.08)


## Stars along the way the ring throws the player. The ones up high are only
## there for whoever flies.
func _add_stars(world: WorldFloor, from: Vector3, to: Vector3) -> void:
	var gravity: float = MovementFeel.get_feel().gravity
	var rise: float = (to.y - from.y) / _FLIGHT_SECONDS + gravity * _FLIGHT_SECONDS * 0.5
	var field: SmashField = SmashField.new()
	field.mesh = AstralShapes.get_star()
	field.material = AstralLook.get_glow(AstralLook.GOLD, 1.6)
	field.touch = 2.6
	field.tall = 2.6
	field.find = 4
	field.chunks = 2
	field.chunk_size = 0.2
	field.sound = &"pickup"
	for n in _STARS:
		var clock: float = _FLIGHT_SECONDS * (0.12 + 0.76 * n / (_STARS - 1.0))
		var place: Vector3 = from.lerp(to, clock / _FLIGHT_SECONDS)
		place.y = from.y + rise * clock - gravity * clock * clock * 0.5 + 1.0
		field.places.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.5), place))
	world.add(field, "SkyStars")
