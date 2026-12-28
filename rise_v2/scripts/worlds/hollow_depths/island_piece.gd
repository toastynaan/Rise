class_name IslandPiece
extends WorldPiece
## The island in the lake. Two trees of light stand on it, side by side, and
## their glow lies on the water. A place waits between them. The middle stays
## open from front to back, so that a fast player slides right across.
##
##   IslandPiece.new("forge", "Drowned Forge", color)

const _TREES: Array[Vector2] = [Vector2(-5.6, -1.6), Vector2(-7.4, 1.4)]

var _script: String
var _title: String
var _color: Color


func _init(script: String, title: String, color: Color) -> void:
	radius = 11.0
	purpose = Purpose.LANDMARK
	_script = script
	_title = title
	_color = color


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.fill_disc(spot.at, radius)
	shape.level(spot.at, radius * 0.9, 3.0, DepthsShape.BASIN + 0.6)


func build(world: WorldFloor, spot: Spot) -> void:
	world.add_place(_script, spot.out(6.6, 1.0), _title, _color, spot.yaw)
	var trunk: MeshBlocks = MeshBlocks.new()
	var crown: MeshBlocks = MeshBlocks.new()
	for n in _TREES.size():
		var foot: Vector3 = Vector3(_TREES[n].x, 0.0, _TREES[n].y)
		var tall: float = 6.4 - 1.5 * n
		var top: Vector3 = foot + Vector3(0.35, tall, 0.1)
		trunk.add_curve([foot + Vector3.DOWN * 0.5, foot + Vector3(-0.18, tall * 0.5, 0.0), top] as Array[Vector3], [0.20, 0.11, 0.07] as Array[float], 6)
		# The crown is one large leaf of light, pointed at its top.
		crown.add_drum(top + Vector3.DOWN * 0.5, 0.16, 1.15, 1.0, 7)
		crown.add_drum(top + Vector3.UP * 0.5, 1.15, 0.80, 1.2, 7, Vector3(0.12, 0.0, 0.0))
		crown.add_drum(top + Vector3(0.12, 1.7, 0.0), 0.80, 0.02, 1.9, 7, Vector3(-0.1, 0.0, 0.0))
	var here: Vector3 = world.on_ground(spot.at)
	world.add_mesh(trunk.make(), DepthsLook.get_wood(), here, Vector3(0.0, spot.yaw, 0.0))
	world.add_mesh(crown.make(), ForestLook.make_glow(Color(1.0, 0.72, 0.34), 1.5), here, Vector3(0.0, spot.yaw, 0.0), false)
	var middle: Vector2 = spot.out(-6.4, 0.0)
	world.add_light(world.on_ground(middle) + Vector3.UP * 5.4, DepthsLook.AMBER, 3.6, 24.0)
	var props: DepthsProps = DepthsProps.of(world)
	props.strew(DepthsProps.Kind.CAP, middle, 1.6, 3.6, 12, spot.dice, 0.4, 0.9)
	for n in 9:
		var out: Vector2 = Vector2.from_angle(TAU * n / 9.0 + 0.2) * radius * 0.86
		if absf(out.x) > 4.6:
			props.put(DepthsProps.Kind.STUB, spot.out(out.x, out.y), n * 2.1, spot.dice.randf_range(0.8, 2.2))
