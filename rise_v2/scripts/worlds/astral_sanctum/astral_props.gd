class_name AstralProps
extends RefCounted
## The small things of the Astral Sanctum that break at a touch. Every piece
## and the plan put them where they like:
##
##   AstralProps.add_lamps(world, [spot.out(2, 0), spot.out(4, 0)])
##
## Each call is one SmashField, so give it all the places at once.


## A marble column that falls the way it is hit.
static func add_column(world: WorldFloor, at: Vector2, height: float = 6.0, width: float = 1.4) -> MarbleColumn:
	var column: MarbleColumn = MarbleColumn.new()
	column.size = Vector3(width, height, width)
	return world.put(world.add(column, "Column"), at) as MarbleColumn


## Small stars over a foot of marble. Gold shows the way, cyan is only there.
static func add_lamps(world: WorldFloor, places: Array[Vector2], color: Color = AstralLook.GOLD) -> SmashField:
	var field: SmashField = SmashField.new()
	var foot: MeshBlocks = MeshBlocks.new()
	foot.add_drum(Vector3.DOWN * 0.2, 0.26, 0.20, 0.36, 6)
	foot.add_drum(Vector3.UP * 0.16, 0.12, 0.07, 0.66, 6)
	foot.add_drum(Vector3.UP * 0.82, 0.07, 0.24, 0.12, 6)
	field.mesh = foot.make()
	field.material = AstralLook.get_marble()
	field.glow_mesh = _make_lamp_star()
	field.glow_material = AstralLook.get_glow(color, 1.5)
	field.sound = &"pickup"
	field.chunk_size = 0.22
	return _finish(world, field, places, Vector2(0.95, 1.25), "Lamps")


## Crystals in clusters.
static func add_crystals(world: WorldFloor, places: Array[Vector2]) -> SmashField:
	var field: SmashField = SmashField.new()
	field.mesh = AstralShapes.get_crystals()
	field.material = AstralLook.get_crystal()
	field.dust_color = Color(0.60, 0.82, 0.95)
	field.chunks = 4
	return _finish(world, field, places, Vector2(0.9, 2.1), "Crystals")


## Stacks of old books.
static func add_books(world: WorldFloor, places: Array[Vector2]) -> SmashField:
	var field: SmashField = SmashField.new()
	var stack: MeshBlocks = MeshBlocks.new()
	for n in 5:
		stack.add_box(Vector3(0.05 * sin(n * 2.1), 0.09 + n * 0.17, 0.04 * cos(n * 3.3)), Vector3(0.74 - 0.05 * (n % 3), 0.155, 0.54), Basis(Vector3.UP, 0.5 * sin(n * 1.9)))
	stack.add_box(Vector3(0.72, 0.09, 0.2), Vector3(0.6, 0.16, 0.46), Basis(Vector3.UP, 0.7))
	field.mesh = stack.make()
	field.material = AstralLook.get_books()
	field.dust_color = Color(0.86, 0.82, 0.74)
	field.chunks = 5
	field.chunk_size = 0.3
	return _finish(world, field, places, Vector2(0.9, 1.4), "Books")


## Jars of glass with a star inside.
static func add_jars(world: WorldFloor, places: Array[Vector2]) -> SmashField:
	var field: SmashField = SmashField.new()
	var jar: MeshBlocks = MeshBlocks.new()
	jar.add_drum(Vector3.DOWN * 0.1, 0.20, 0.40, 0.42, 7)
	jar.add_drum(Vector3.UP * 0.32, 0.40, 0.34, 0.34, 7)
	jar.add_drum(Vector3.UP * 0.66, 0.34, 0.16, 0.16, 7)
	jar.add_drum(Vector3.UP * 0.82, 0.22, 0.22, 0.12, 7)
	field.mesh = jar.make()
	field.material = AstralLook.get_marble(0.7)
	field.find = 2
	return _finish(world, field, places, Vector2(0.9, 1.45), "Jars")


## Flowers with a light in them. They burst into petals.
static func add_blooms(world: WorldFloor, places: Array[Vector2]) -> SmashField:
	var field: SmashField = SmashField.new()
	var stems: MeshBlocks = MeshBlocks.new()
	var heads: MeshBlocks = MeshBlocks.new()
	for n in 5:
		var out: Vector3 = Vector3(cos(n * 2.4), 0.0, sin(n * 2.4)) * (0.12 + 0.13 * n)
		var tip: Vector3 = out * 1.25 + Vector3.UP * (0.34 + 0.09 * ((n * 3) % 5))
		stems.add_limb(out + Vector3.DOWN * 0.1, tip, 0.028, 0.014, 4)
		stems.add_limb(out, out * 1.7 + Vector3.UP * 0.2, 0.05, 0.004, 3)
		heads.add_drum(tip, 0.015, 0.085, 0.10, 5)
	field.mesh = stems.make()
	field.material = AstralLook.get_leaf()
	field.glow_mesh = heads.make()
	field.glow_material = AstralLook.get_glow(Color(0.80, 0.78, 1.0), 0.85)
	field.dust_color = Color(0.72, 0.76, 1.0)
	field.chunk_size = 0.12
	field.chunks = 2
	field.find = 0
	field.sound = &""
	return _finish(world, field, places, Vector2(0.9, 1.7), "Blooms")


## Star moss that stands up in tufts, with a spark on some blades. Only for the
## eye: nobody notices whether so small a thing breaks.
static func add_tufts(world: WorldFloor, places: Array[Vector2]) -> void:
	var blades: MeshBlocks = MeshBlocks.new()
	var sparks: MeshBlocks = MeshBlocks.new()
	for n in 7:
		var out: Vector3 = Vector3(cos(n * 2.4), 0.0, sin(n * 2.4)) * (0.05 + 0.045 * n)
		var tip: Vector3 = out * 1.9 + Vector3.UP * (0.24 + 0.05 * ((n * 3) % 5))
		blades.add_limb(out + Vector3.DOWN * 0.06, tip, 0.045, 0.004, 3)
		if n % 3 == 0:
			sparks.add_drum(tip, 0.028, 0.028, 0.05, 4)
	var spots: Array[Transform3D] = []
	for at in places:
		var own: float = 0.5 + 0.5 * sin(at.x * 12.9 + at.y * 78.2)
		spots.append(Transform3D(Basis(Vector3.UP, own * TAU).scaled(Vector3.ONE * lerpf(0.9, 2.1, own)), world.on_ground(at)))
	world.add_batch(blades.make(), AstralLook.get_leaf(), spots, false)
	world.add_batch(sparks.make(), AstralLook.get_glow(AstralLook.CYAN, 0.9), spots, false)


static func _make_lamp_star() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	for turn: float in [0.0, PI * 0.5]:
		tool.append_from(AstralShapes.get_star(), 0, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(0.62, 0.9, 0.62)), Vector3.UP * 1.42))
	return tool.commit()


## `sizes` is the smallest and the largest of them.
static func _finish(world: WorldFloor, field: SmashField, places: Array[Vector2], sizes: Vector2, title: String) -> SmashField:
	for at in places:
		var own: float = 0.5 + 0.5 * sin(at.x * 12.9 + at.y * 78.2)
		var turn: Basis = Basis(Vector3.UP, own * TAU).scaled(Vector3.ONE * lerpf(sizes.x, sizes.y, own))
		field.places.append(Transform3D(turn, world.on_ground(at)))
	return world.add(field, title) as SmashField
