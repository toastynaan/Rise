class_name PalaceStair
extends RefCounted
## The court of the palace and the stair that sinks below it: the way down to
## the Hollow Depths. Cold light climbs out of the hole at its end.
##
##   PalaceStair.build(world)

const _FRONT: float = -111.0
const _STEPS: int = 22
const _SIDE: float = KingdomLand.STAIR_HALF
const _PILLARS: int = 8
const _PILLAR_RING: float = 19.0


static func build(world: WorldFloor) -> void:
	var palace: KingdomPalace = KingdomPalace.new()
	palace.mood = world.mood
	palace.sun_way = Basis.from_euler(Vector3(deg_to_rad(-world.mood.sun_height), deg_to_rad(world.mood.sun_turn), 0.0)).z
	palace.position = Vector3(0.0, KingdomLand.COURT, _FRONT)
	world.add(palace, "Palace")
	_add_banners(world)
	_add_steps(world)
	_add_sides(world)
	_add_light(world)
	# Columns around the court. They are weapons against the guardian.
	for n in _PILLARS:
		var out: Vector2 = Vector2.from_angle(TAU * (n + 0.5) / _PILLARS) * _PILLAR_RING
		TopplingTower.raise_column(world, world.guardian_at + out, 8.0, 1.7)


## The king's colours still hang beside the gate, torn at their ends.
static func _add_banners(world: WorldFloor) -> void:
	var cloth: MeshBlocks = MeshBlocks.new()
	var gold: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		for strip in 4:
			var long: float = 10.5 - 1.9 * ((strip * 5 + int(side) + 1) % 3)
			cloth.add_box(Vector3(side * 18.4 + (strip - 1.5) * 0.95, 16.6 - long * 0.5, 0.12 * (strip % 2)), Vector3(0.95, long, 0.14))
		gold.add_box(Vector3(side * 18.4, 16.7, 0.1), Vector3(4.6, 0.32, 0.4))
		gold.add_box(Vector3(side * 18.4, 13.0, 0.16), Vector3(1.5, 0.5, 0.2))
		for point in 3:
			gold.add_box(Vector3(side * 18.4 + (point - 1) * 0.6, 13.6, 0.16), Vector3(0.32, 1.0, 0.2))
	var place: Vector3 = Vector3(0.0, KingdomLand.COURT, _FRONT - 1.75)
	world.add_mesh(cloth.make(), ForestLook.get_flat(KingdomLook.CLOTH[0].darkened(0.22)), place, Vector3.ZERO, false)
	world.add_mesh(gold.make(), ForestLook.get_flat(KingdomLook.CLOTH[2]), place, Vector3.ZERO, false)


static func _add_steps(world: WorldFloor) -> void:
	var step: BoxMesh = BoxMesh.new()
	var deep: float = (KingdomLand.STAIR_TOP - KingdomLand.STAIR_END) / _STEPS
	step.size = Vector3(_SIDE * 2.0, 0.6, deep * 1.02)
	var places: Array[Transform3D] = []
	for n in _STEPS:
		var z: float = KingdomLand.STAIR_TOP - (n + 0.5) * deep
		places.append(Transform3D(Basis.IDENTITY, world.on_ground(Vector2(0.0, z)) + Vector3.DOWN * 0.22))
	world.add_batch(step, KingdomLook.get_firm_stone(), places)


## The walls beside the stair, with a low parapet so that nobody runs over the
## edge, and the palace beside its gate.
static func _add_sides(world: WorldFloor) -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	var length: float = KingdomLand.STAIR_TOP - _FRONT
	for side: float in [-1.0, 1.0]:
		var middle: Vector3 = Vector3(side * (_SIDE + 0.75), KingdomLand.COURT + 0.9 - 4.5, _FRONT + length * 0.5)
		var size: Vector3 = Vector3(1.5, 9.0, length)
		blocks.add_box(middle, size)
		blocks.add_box(middle + Vector3.UP * 4.4, Vector3(1.9, 0.4, length + 0.4))
		blocks.add_box(Vector3(middle.x, KingdomLand.COURT + 0.8, KingdomLand.STAIR_TOP), Vector3(2.4, 3.0, 2.4))
		_add_solid(world, middle, size)
		_add_solid(world, Vector3(side * 10.4, KingdomLand.COURT + 6.0, -114.0), Vector3(8.8, 30.0, 6.0))
	world.add_mesh(blocks.make(), KingdomLook.get_firm_stone(), Vector3.ZERO)


static func _add_light(world: WorldFloor) -> void:
	var hole: Vector3 = Vector3(0.0, WorldShape.BOTTOM + 0.1, -117.0)
	var glow: PlaneMesh = PlaneMesh.new()
	glow.size = Vector2(14.0, 9.0)
	world.add_mesh(glow, WorldLook.make_glow(KingdomLook.COLD, 1.4), hole, Vector3.ZERO, false)
	for n in 2:
		var curtain: MeshInstance3D = KingdomLook.make_cold_curtain(3.4 + 1.6 * n, 15.0 - 3.0 * n, 0.5)
		curtain.position = hole + Vector3.UP * 7.4
		world.add(curtain, "ColdLight")
	world.add_light(Vector3(0.0, 3.0, -113.0), KingdomLook.COLD, 5.0, 22.0)
	world.add_light(Vector3(0.0, 5.0, -98.0), KingdomLook.COLD, 2.4, 13.0)


static func _add_solid(world: WorldFloor, middle: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = world.add_blocker(Vector2(middle.x, middle.z), size)
	body.position = middle
	(body.get_child(0) as Node3D).position = Vector3.ZERO
