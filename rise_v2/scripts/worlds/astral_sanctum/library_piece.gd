class_name LibraryPiece
extends WorldPiece
## A library whose roof is gone. Shelves stand in a broken horseshoe, books
## lie in stacks and drift through the air. Behind the last shelf is a chest
## that only shows when the shelf falls.

const _SHELF: Vector3 = Vector3(4.2, 4.6, 0.9)
const _SHELVES: int = 9
const _OUT: float = 8.6
const _FORCE: float = 9.0
const _FLYING: int = 26

static var _look: ShaderMaterial


func _init() -> void:
	radius = 11.5
	purpose = Purpose.SECRET


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 10.0, 3.0)
	shape.paint_disc(WorldShape.WORN, spot.at, 5.0, 9.5)


func build(world: WorldFloor, spot: Spot) -> void:
	_add_shelves(world, spot)
	_add_books(world, spot)
	var stacks: Array[Vector2] = []
	for n in 13:
		stacks.append(spot.out(spot.dice.randf_range(-6.5, 6.5), spot.dice.randf_range(-7.5, 5.0)))
	AstralProps.add_books(world, stacks)
	AstralProps.add_lamps(world, [spot.out(-3.4, -9.5), spot.out(3.4, -9.5)])
	world.add_light(world.on_ground(spot.at) + Vector3.UP * 4.0, AstralLook.GOLD, 2.2, 14.0)


## A horseshoe that is open to the front. One shelf stands before a niche.
func _add_shelves(world: WorldFloor, spot: Spot) -> void:
	var mason: WorldMason = world.mason
	mason.material = _get_look()
	mason.force = _FORCE
	mason.dust_color = Color(0.78, 0.70, 0.66)
	var hidden: int = spot.dice.randi_range(3, 5)
	for n in _SHELVES:
		var angle: float = lerpf(-0.25, PI + 0.25, n / (_SHELVES - 1.0))
		if n != hidden and spot.dice.randf() < 0.16:
			continue
		var at: Vector2 = spot.out(cos(angle) * _OUT, sin(angle) * _OUT)
		var yaw: float = spot.yaw + PI * 0.5 - angle
		mason.add_piece(at, _SHELF, yaw, -0.05)
		if n == hidden:
			world.add_chest(spot.out(cos(angle) * (_OUT + 1.9), sin(angle) * (_OUT + 1.9)))
	# Reading tables that slow nobody down.
	mason.material = AstralLook.get_marble(0.6)
	mason.force = 5.0
	for side: float in [-1.0, 1.0]:
		mason.add_piece(spot.out(side * 3.6, 0.6), Vector3(1.3, 0.85, 3.0), spot.yaw + side * 0.2)


func _add_books(world: WorldFloor, spot: Spot) -> void:
	var flying: Array[Transform3D] = []
	for n in _FLYING:
		var angle: float = spot.dice.randf() * TAU
		var out: float = spot.dice.randf_range(1.5, 9.0)
		var place: Vector3 = world.on_ground(spot.at + Vector2.from_angle(angle) * out) + Vector3.UP * spot.dice.randf_range(3.4, 10.5)
		flying.append(Transform3D(Basis.from_euler(Vector3(spot.dice.randf_range(-0.5, 0.5), angle, spot.dice.randf_range(-0.4, 0.4))).scaled(Vector3.ONE * spot.dice.randf_range(0.8, 1.7)), place))
	DriftBatch.add_books(world, flying)


static func _get_look() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = preload("res://shaders/astral_shelf.gdshader")
		_look.set_shader_parameter("size", Vector2(_SHELF.x * 0.5, _SHELF.y))
	return _look
