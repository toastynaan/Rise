class_name SinkholePiece
extends WorldPiece
## The city falls into the caves below it. A round hole in the street with cold
## light in it: a jump for the player, and an end for whoever is thrown in.
## With `ramp` a slab of the street sticks up before it on its front side.

const _RAMP_LENGTH: float = 6.5
const _RAMP_HEIGHT: float = 1.25
## From the edge of the hole to the end of the ramp.
const _RAMP_GAP: float = 1.3

var hole: float = 4.6
var ramp: bool = false


func _init(hole_radius: float = 4.6, has_ramp: bool = false) -> void:
	hole = hole_radius
	ramp = has_ramp
	radius = hole + 4.0
	purpose = Purpose.MOVEMENT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, hole + 1.5, 3.0)
	shape.dig(func(at: Vector2) -> bool:
		var out: Vector2 = at - spot.at
		return out.length() < hole + 0.7 * sin(out.angle() * 3.0 + spot.at.x))
	shape.paint_disc(WorldShape.VEIN, spot.at, hole + 1.4, hole + 4.4)
	if ramp:
		var ground: float = shape.get_height(spot.at)
		var lip: Vector2 = spot.out(0.0, -hole - _RAMP_GAP)
		var foot: Vector2 = spot.out(0.0, -hole - _RAMP_GAP - _RAMP_LENGTH)
		shape.ramp(Vector3(foot.x, ground, foot.y), Vector3(lip.x, ground + _RAMP_HEIGHT, lip.y), 2.6, 0.4)


func build(world: WorldFloor, spot: Spot) -> void:
	var props: KingdomProps = (world as ForgottenKingdom).props
	var curtain: MeshInstance3D = KingdomLook.make_cold_curtain(hole * 0.92, 5.5, 0.42)
	world.put(world.add(curtain, "ColdLight"), spot.at, 0.0, -1.6)
	# The bottom shines, so that nobody takes it for a puddle.
	var pool: CylinderMesh = CylinderMesh.new()
	pool.top_radius = hole + 1.5
	pool.bottom_radius = pool.top_radius
	pool.height = 0.1
	world.add_mesh(pool, WorldLook.make_glow(KingdomLook.COLD.darkened(0.45), 0.9), Vector3(spot.at.x, WorldShape.BOTTOM + 0.12, spot.at.y), Vector3.ZERO, false)
	world.add_light(world.on_ground(spot.at) + Vector3.UP * 0.8, KingdomLook.COLD, 2.6, hole + 8.0)
	var slabs: Array[Transform3D] = []
	for n in 9:
		var angle: float = TAU * n / 9.0 + spot.dice.randf() * 0.4
		var out: Vector2 = Vector2.from_angle(angle) * (hole + 1.5)
		# Nothing stands where one runs onto the ramp or lands.
		if ramp and absf(cos(angle)) < 0.6:
			continue
		var turn: Basis = Basis.from_euler(Vector3(spot.dice.randf_range(-0.3, 0.3), -angle, 0.35))
		slabs.append(Transform3D(turn.scaled(Vector3(1.9, 0.5, 1.5)), world.on_ground(spot.at + out) + Vector3.UP * 0.05))
	world.add_batch(RockShapes.get_lump(0.5), ForestLook.get_rock(), slabs)
	props.add_heap(KingdomProps.Kind.MUSHROOM, spot.out(hole + 2.8, 2.5), 3, 1.0, spot.dice)
