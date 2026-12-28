class_name MinePiece
extends WorldPiece
## The mouth of an old mine. Rails come out of the rock and run down past two
## scaffolds. A cart full of violet ore waits on them: hit it and it runs down
## the track, off its end and on, and bursts where it stops.

const _RISE: float = 3.4
const _TOP: float = 8.0
const _END: float = -11.5


func _init() -> void:
	radius = 14.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.85, 3.5)
	var foot: float = shape.get_height(spot.at)
	var top: Vector2 = spot.out(0.0, _TOP)
	var bottom: Vector2 = spot.out(0.0, -2.0)
	shape.ramp(Vector3(top.x, foot + _RISE, top.y), Vector3(bottom.x, foot, bottom.y), 2.6, 3.5)
	shape.paint_line(WorldShape.WORN, top, spot.out(0.0, _END), 1.6, 3.8)


func build(world: WorldFloor, spot: Spot) -> void:
	_add_mouth(world, spot)
	MineCart.stand(world, _lay_rails(world, spot))
	CampPiece.add_scaffold(world, spot.out(-6.4, 0.6), spot.yaw, 3)
	CampPiece.add_scaffold(world, spot.out(6.6, -3.4), spot.yaw + 0.3, 2)
	var props: DepthsProps = DepthsProps.of(world)
	props.put(DepthsProps.Kind.LAMP, spot.out(-3.4, 6.2), spot.yaw)
	props.put(DepthsProps.Kind.LAMP, spot.out(3.6, 1.0), spot.yaw + PI)
	props.put(DepthsProps.Kind.LAMP, spot.out(-3.4, -5.6), spot.yaw)
	props.put(DepthsProps.Kind.LAMP, spot.out(3.4, -10.6), spot.yaw + PI)
	props.strew(DepthsProps.Kind.CRATE, spot.out(8.4, 3.0), 0.0, 3.4, 8, spot.dice, 0.9, 1.4)
	props.strew(DepthsProps.Kind.BARREL, spot.out(-8.0, -5.0), 0.0, 3.2, 8, spot.dice, 0.9, 1.2)
	world.add_chest(spot.out(9.6, 4.6))


## The rails, and the places the cart follows.
func _lay_rails(world: WorldFloor, spot: Spot) -> PackedVector3Array:
	var rails: Array[Transform3D] = []
	var track: PackedVector3Array = PackedVector3Array()
	var z: float = _TOP - 1.0
	while z > _END:
		var here: Vector3 = world.on_ground(spot.out(0.0, z))
		var next: Vector3 = world.on_ground(spot.out(0.0, z - 1.5))
		rails.append(Transform3D(Basis.looking_at((next - here).normalized(), Vector3.UP), (here + next) * 0.5))
		track.append(here + Vector3.UP * 0.1)
		z -= 1.5
	world.add_batch(MineShapes.get_rails(), DepthsLook.get_wood(), rails, false)
	return track


## Rock around a black hole, held open by frames of wood.
func _add_mouth(world: WorldFloor, spot: Spot) -> void:
	for side: float in [-1.0, 1.0]:
		CaveRocks.add_lump(world, spot.out(side * 6.0, 10.4), Vector3(8.0, 9.5, 7.0), spot.yaw + side)
	CaveRocks.add_lump(world, spot.out(0.0, 13.0), Vector3(9.0, 11.0, 5.0), spot.yaw)
	var floor_height: Vector3 = world.on_ground(spot.out(0.0, _TOP))
	var crown: MeshInstance3D = world.add_mesh(RockShapes.get_lump(0.8), DepthsLook.get_giant(false), floor_height + Vector3.UP * 7.6, Vector3(0.0, spot.yaw, 0.0))
	crown.scale = Vector3(13.0, 6.0, 8.0)
	crown.global_position += Basis(Vector3.UP, spot.yaw) * Vector3(0.0, 0.0, 2.6)
	var dark: QuadMesh = QuadMesh.new()
	dark.size = Vector2(7.0, 6.6)
	var hole: MeshInstance3D = world.add_mesh(dark, ForestLook.make_glow(Color(0.01, 0.01, 0.015), 0.0), floor_height + Vector3.UP * 3.0, Vector3(0.0, spot.yaw + PI, 0.0), false)
	hole.global_position += Basis(Vector3.UP, spot.yaw) * Vector3(0.0, 0.0, 1.9)
	for n in 2:
		world.add_mesh(MineShapes.get_frame(4.6, 4.4), DepthsLook.get_wood(), world.on_ground(spot.out(0.0, _TOP - 0.4 + n * 1.6)), Vector3(0.0, spot.yaw, 0.0))
	world.add_light(floor_height + Vector3.UP * 3.0, DepthsLook.AMBER, 3.0, 13.0)
