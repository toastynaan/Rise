class_name DepthsDressing
extends RefCounted
## Everything in The Hollow Depths that is not a piece: the wall and the roof of
## the cavern, the faces of the cliffs, single crystals and hanging stones on
## open ground, small things everywhere, and what floats in the air.
##
##   DepthsDressing.build(world, cavern)


static func build(world: WorldFloor, cavern: DepthsShape) -> void:
	var rule: CliffRule = CliffRule.new()
	rule.shape = world.shape
	rule.cavern = cavern
	world.add(rule, "CliffRule")
	var hull: CaveHull = CaveHull.new()
	hull.cavern = cavern
	hull.ground = world.ground
	hull.luck = world.luck
	world.add(hull, "CaveHull")
	CliffFaces.build(world)
	CaveRoof.build(world, cavern)
	_add_loose_things(world, cavern)
	_add_mouths(world, cavern)
	world.add(WorldMotes.make(world.mood.mist_color.lerp(Color.WHITE, 0.3), 70, Vector3(0.1, 0.12, 0.0), 0.05, 1.3), "Dust")
	world.add(WorldMotes.make(DepthsLook.AMBER, 14, Vector3(0.0, 0.25, 0.1), 0.07, 2.4, 1.2), "Sparks")


## Something that reacts every few steps, wherever nothing else stands.
static func _add_loose_things(world: WorldFloor, cavern: DepthsShape) -> void:
	var is_inside: Callable = func(at: Vector2) -> bool:
		return at.length() < cavern.get_wall(at.normalized()) - 3.0 and world.shape.get_grade(at) < 0.5
	var props: DepthsProps = DepthsProps.of(world)
	for at in world.scatter(12, 22.0, 1.8, is_inside):
		BurstCrystal.stand(world, at, world.dice.randf() * TAU, world.dice.randf_range(0.7, 1.1))
		world.claim(at, 2.0)
	for at in world.scatter(14, 20.0, 2.0, is_inside):
		DepthsHangingStone.hang(world, at, world.dice.randf_range(9.0, 13.0), 13.0, world.dice.randf_range(1.6, 2.4), 56.0)
	for at in world.scatter(130, 6.0, 0.8, is_inside):
		_put_group(world, props, at)


## A few of one kind close together read better than one of each everywhere.
static func _put_group(world: WorldFloor, props: DepthsProps, at: Vector2) -> void:
	var kind: DepthsProps.Kind = [DepthsProps.Kind.SHARD, DepthsProps.Kind.STUB, DepthsProps.Kind.CAP, DepthsProps.Kind.STUB][world.dice.randi_range(0, 3)]
	var most: float = 1.7
	if kind == DepthsProps.Kind.CAP:
		most = 0.8
	props.strew(kind, at, 0.0, 2.2, world.dice.randi_range(2, 4), world.dice, most * 0.35, most)


## Rivals come out of further caves: openings in the wall with cold light in
## them.
static func _add_mouths(world: WorldFloor, cavern: DepthsShape) -> void:
	for entry in world.entries:
		var way: Vector2 = entry.normalized()
		var at: Vector2 = way * (cavern.get_wall(way) - 0.6)
		var yaw: float = -(way.angle() + PI * 0.5)
		var place: Vector3 = world.on_ground(at)
		var hole: ArrayMesh = CaveShapes.turn([Vector2(4.6, 0.6), Vector2(4.4, 0.0)] as Array[Vector2], 11, 0.12, 5)
		var mouth: MeshInstance3D = world.add_mesh(hole, ForestLook.make_glow(world.mood.mist_color.lerp(Color.WHITE, 0.25), 0.9), place + Vector3.UP * 3.4, Vector3.ZERO, false)
		mouth.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
