class_name EmberEdge
extends RefCounted
## The edge of the Ember Realm and what lies beyond it: cliffs of basalt
## columns in the west and the south with lava falling out of them, and in the
## east and the north a sea of lava with black fortresses on the horizon.
##
##   EmberEdge.new(world, land).build()

const _WALL_GAP: float = 3.1
## Rows of columns: how far out, how high at least, and how much more.
const _ROWS: Array[Vector3] = [Vector3(115.6, 3.0, 6.0), Vector3(118.2, 9.0, 8.0), Vector3(121.4, 15.0, 11.0)]
const _MOUTHS: Array[float] = [46.0, -36.0]
const _MOUTH_HALF: float = 7.4
## Where the lava falls: how far out and how high, from the lip down.
const _FALL: Array[Vector2] = [Vector2(120.5, 15.6), Vector2(117.6, 15.0), Vector2(116.0, 13.2), Vector2(115.2, 9.5), Vector2(114.7, 5.0), Vector2(114.3, -1.0)]
const _FALL_HALF: Vector2 = Vector2(3.4, 4.8)
const _SEA: float = 560.0
const _SPIRES: int = 15
## Far fortresses: a place, and how large.
const _FAR: Array[Vector3] = [Vector3(214, 0, -118), Vector3(262, 0, 34), Vector3(88, 0, -262), Vector3(-126, 0, -236), Vector3(196, 0, 150)]
const _FAR_SIZES: Array[float] = [1.0, 1.35, 1.2, 0.85, 1.1]

var _world: WorldFloor
var _land: EmberLand


func _init(world: WorldFloor, land: EmberLand) -> void:
	_world = world
	_land = land


func build() -> void:
	var west: Array[Transform3D] = []
	var south: Array[Transform3D] = []
	var count: int = ceili(WorldShape.SIZE / _WALL_GAP)
	for n in count + 1:
		var along: float = -WorldShape.HALF + n * _WALL_GAP
		for row in _ROWS:
			if not _is_mouth(along):
				west.append(_make_column(Vector2(-row.x, along), row))
			# The vault door stands in the first two rows.
			if absf(along) > 8.5 or row.x > 120.0:
				south.append(_make_column(Vector2(along, row.x), row))
	for wall: Array[Transform3D] in [west, south]:
		_world.add_batch(EmberShapes.get_hex(), EmberLook.get_bank(), wall, false)
	for mouth in _MOUTHS:
		_add_fall(mouth)
	_add_banks()
	_add_sea()
	_add_spires()
	_add_far()


func _is_mouth(along: float) -> bool:
	for mouth in _MOUTHS:
		if absf(along - mouth) < _MOUTH_HALF:
			return true
	return false


func _make_column(place: Vector2, row: Vector3) -> Transform3D:
	var dice: RandomNumberGenerator = _world.dice
	var at: Vector2 = _land.at(place + Vector2(dice.randf_range(-0.7, 0.7), dice.randf_range(-0.7, 0.7)))
	var wide: float = dice.randf_range(1.9, 2.7)
	# Steps of a few heights, as basalt breaks.
	var top: float = _world.shape.get_height(at) * 0.55 + row.y + snappedf(dice.randf() * row.z, 1.6)
	return Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis.from_scale(Vector3(wide, top + 5.0, wide)), Vector3(at.x, -5.0, at.y))


## Lava comes out of the cliff and falls into the river.
func _add_fall(along: float) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in _FALL.size() - 1:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var row: int = n + int(corner.y)
			var share: float = row / float(_FALL.size() - 1)
			var at: Vector2 = _land.at(Vector2(-_FALL[row].x, along + (corner.x * 2.0 - 1.0) * lerpf(_FALL_HALF.x, _FALL_HALF.y, share)))
			tool.set_uv(Vector2(corner.x, share))
			tool.add_vertex(Vector3(at.x, _FALL[row].y, at.y))
	_world.add_mesh(tool.commit(), EmberLook.get_fall(), Vector3.ZERO, Vector3.ZERO, false)
	# Dark rock behind it, or one would look out of the world.
	var back: Array[Transform3D] = []
	for n in 7:
		var spot: Vector2 = _land.at(Vector2(-121.6, along + (n - 3) * 2.7))
		back.append(Transform3D(Basis.from_scale(Vector3(2.6, 27.0 + 2.0 * (n % 3), 2.6)), Vector3(spot.x, -5.0, spot.y)))
	_world.add_batch(EmberShapes.get_hex(), EmberLook.get_bank(), back, false)
	var light_at: Vector2 = _land.at(Vector2(-109.0, along))
	_world.add_light(Vector3(light_at.x, 5.0, light_at.y), EmberLook.EMBER, 3.0, 24.0)


## Broken columns along every bank, a little lower than the land, so that the
## rivers do not end in straight steps.
func _add_banks() -> void:
	var dice: RandomNumberGenerator = _world.dice
	var shape: WorldShape = _world.shape
	var points: int = WorldShape.POINTS
	var columns: Array[Transform3D] = []
	for z in range(1, points - 1):
		for x in range(1, points - 1):
			var n: int = z * points + x
			if shape.pits[n] == 1:
				continue
			var out: Vector2 = Vector2(shape.pits[n + 1] - shape.pits[n - 1], shape.pits[n + points] - shape.pits[n - points])
			if out == Vector2.ZERO:
				continue
			var at: Vector2 = shape.get_place(n) + out.normalized() * dice.randf_range(0.25, 0.85) + Vector2(dice.randf_range(-0.4, 0.4), dice.randf_range(-0.4, 0.4))
			var wide: float = dice.randf_range(0.75, 1.25)
			var top: float = shape.heights[n] - dice.randf_range(0.06, 0.5)
			columns.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis.from_scale(Vector3(wide, top + 3.0, wide)), Vector3(at.x, -3.0, at.y)))
	_world.add_batch(EmberShapes.get_hex(), EmberLook.get_bank(), columns, false)


## The sea goes on to the horizon. It is the same liquid as in the rivers.
func _add_sea() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var half: float = WorldShape.HALF
	for part: Rect2 in [Rect2(half, -_SEA, _SEA, _SEA * 2.0), Rect2(-_SEA, -_SEA, _SEA + half, _SEA - half)]:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var at: Vector2 = _land.at(part.position + corner * part.size)
			tool.add_vertex(Vector3(at.x, 0.0, at.y))
	var sea: ShaderMaterial = EmberLook.make_lava()
	sea.set_shader_parameter("crust", 0.6)
	_world.add_mesh(tool.commit(), sea, Vector3.UP * EmberLook.LAVA_LEVEL, Vector3.ZERO, false)


## Groups of columns that stand in the sea.
func _add_spires() -> void:
	var dice: RandomNumberGenerator = _world.dice
	var spires: Array[Transform3D] = []
	for n in _SPIRES:
		var middle: Vector2 = Vector2(dice.randf_range(126.0, 172.0), dice.randf_range(-130.0, 100.0))
		if n % 2 == 1:
			middle = Vector2(dice.randf_range(-100.0, 100.0), dice.randf_range(-176.0, -128.0))
			# Not in front of the gateway.
			if absf(middle.x) < 30.0:
				middle.x += 46.0
		var tall: float = dice.randf_range(4.0, 17.0)
		for part in 5:
			var out: Vector2 = Vector2.from_angle(TAU * part / 4.0) * 3.0 * minf(part, 1.0)
			var at: Vector2 = _land.at(middle + out)
			var wide: float = dice.randf_range(1.6, 2.6)
			spires.append(Transform3D(Basis.from_scale(Vector3(wide, tall * dice.randf_range(0.35, 1.0) + 3.0, wide)), Vector3(at.x, -3.0, at.y)))
	_world.add_batch(EmberShapes.get_hex(), EmberLook.get_bank(), spires, false)


func _add_far() -> void:
	var outline: ShaderMaterial = ShaderMaterial.new()
	outline.shader = preload("res://shaders/ember_far.gdshader")
	outline.set_shader_parameter("top_color", _world.mood.ridge_color.lerp(_world.mood.mist_color, 0.12))
	outline.set_shader_parameter("foot_color", _world.mood.mist_color.lerp(_world.mood.ridge_color, 0.25))
	var fires: EmberFires = EmberFires.new()
	var fortress: ArrayMesh = _make_far()
	for n in _FAR.size():
		var at: Vector2 = _land.at(Vector2(_FAR[n].x, _FAR[n].z))
		var place: Vector3 = Vector3(at.x, -2.0, at.y)
		var turn: float = atan2(at.x, at.y) + _world.dice.randf_range(-0.4, 0.4)
		var node: MeshInstance3D = _world.add_mesh(fortress, outline, place, Vector3(0.0, turn, 0.0), false)
		node.scale = Vector3.ONE * _FAR_SIZES[n]
		for fire: Vector3 in [Vector3(-9.0, 32.0, 0.0), Vector3(15.0, 25.0, 0.0), Vector3(3.0, 17.0, 2.0)]:
			fires.light(place + node.basis * fire, 9.0 * _FAR_SIZES[n], 12.0 * _FAR_SIZES[n])
	_world.add(fires, "FarFires")


func _make_far() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3(2.0, 0.0, 0.0), 40.0, 26.0, 11.0, 9)
	for tower: Array in [[-9.0, 5.5, 32.0], [15.0, 4.6, 25.0], [-22.0, 4.0, 20.0], [25.0, 3.4, 17.0], [4.0, 6.5, 18.0], [-15.0, 3.0, 26.0]]:
		blocks.add_drum(Vector3(tower[0], 6.0, 0.0), tower[1], float(tower[1]) * 0.8, float(tower[2]) - 6.0, 7)
		blocks.add_drum(Vector3(tower[0], float(tower[2]) - 2.5, 0.0), tower[1], float(tower[1]) * 1.15, 2.6, 7)
		for side: float in [-1.0, 0.0, 1.0]:
			blocks.add_drum(Vector3(float(tower[0]) + side * float(tower[1]) * 0.8, tower[2], 0.0), 1.0, 0.1, 3.2, 4)
	blocks.add_box(Vector3(2.0, 12.0, 0.0), Vector3(48.0, 7.0, 6.0))
	return blocks.make()
