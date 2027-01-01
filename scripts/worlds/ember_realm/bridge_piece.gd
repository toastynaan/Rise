class_name BridgePiece
extends EmberPiece
## An old bridge over lava that falls behind the player, slab by slab, with
## everyone who follows. It holds once. It looks along the crossing, brings its
## own lava, and there must be another way across somewhere else.

const _SLABS: int = 6
const _SLAB: Vector3 = Vector3(6.4, 0.9, 2.15)
const _PATIENCE: float = 0.5


func _init() -> void:
	radius = 10.0
	purpose = Purpose.MOVEMENT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.dig_line(PackedVector2Array([spot.out(-6.0, 0.0), spot.out(6.0, 0.0)]), 4.6)
	for side: float in [-1.0, 1.0]:
		shape.level(spot.out(0.0, side * 8.5), 3.5, 4.0, 0.45)
		shape.paint_disc(WorldShape.PATH, spot.out(0.0, side * 7.5), 2.0, 4.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var height: float = world.shape.get_height(spot.out(0.0, 7.0))
	for n in _SLABS:
		var slab: CrustPlate = CrustPlate.new()
		slab.box = _SLAB
		slab.material = EmberLook.get_loose_slab()
		slab.patience = _PATIENCE
		slab.enemies = 0
		slab.returns_after = 0.0
		world.add(slab, "BridgeSlab")
		var at: Vector2 = spot.out(0.0, (n - (_SLABS - 1) * 0.5) * _SLAB.z)
		slab.position = Vector3(at.x, height + 0.04, at.y)
		slab.rotation.y = spot.yaw
	var fires: EmberFires = EmberFires.new()
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var at: Vector2 = spot.out(side * 4.2, end * 7.6)
			var post: BreakPiece = world.mason.add_piece(at, Vector3(1.5, 4.2, 1.5), spot.yaw, -0.3)
			var bowl: BreakPiece = world.mason.add_piece(at, Vector3(2.0, 0.7, 2.0), spot.yaw + PI * 0.25, 3.9)
			bowl.rest_on(post)
			fires.light(world.on_ground(at) + Vector3.UP * 4.4, 1.5, 2.4, bowl)
	world.add(fires, "Fires")
