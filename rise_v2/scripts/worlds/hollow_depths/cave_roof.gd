class_name CaveRoof
extends RefCounted
## What hangs from the roof, far above everyone: rows of long stones that come
## out of the dark. Only to look at. They have no shadow, or no light would ever
## reach the ground.
##
##   CaveRoof.build(world, cavern)

const _COUNT: int = 64
const _KINDS: int = 3
const _LENGTH: float = 46.0


static func build(world: WorldFloor, cavern: DepthsShape) -> void:
	var batches: Array[Array] = []
	for kind in _KINDS:
		batches.append([] as Array[Transform3D])
	for n in _COUNT:
		var at: Vector2 = Vector2.from_angle(world.dice.randf() * TAU) * sqrt(world.dice.randf()) * 112.0
		if cavern.is_outside(at):
			continue
		# They stay out of the view from the stair to the doors.
		var least: float = 34.0
		if absf(at.x) < 26.0:
			least = 56.0
		var tip: float = least + world.dice.randf_range(0.0, 26.0)
		var wide: float = world.dice.randf_range(0.5, 1.5)
		var turn: Basis = Basis(Vector3.UP, world.dice.randf() * TAU).scaled(Vector3(wide, world.dice.randf_range(0.7, 1.3), wide))
		batches[n % _KINDS].append(Transform3D(turn, Vector3(at.x, tip, at.y)))
	for kind in _KINDS:
		world.add_batch(CaveShapes.get_spike(kind, 5.0, _LENGTH), DepthsLook.get_giant(), batches[kind], false)
