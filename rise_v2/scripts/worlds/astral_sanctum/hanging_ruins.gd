class_name HangingRuins
extends RefCounted
## Architecture that nobody can reach: arches whose stones hang apart over the
## bridges, and columns in the void whose drums turn slowly, each in its own
## way. Only for the eye, four draw calls in all. Used by AstralFill.

const _ARCH_STONES: int = 17
const _ARCH_EVERY: float = 13.0
const _COLUMNS: int = 16
const _DRUMS: int = 6
const _DRUM_HEIGHT: float = 2.3
const _TRIES: int = 400

var _world: WorldFloor
var _chart: IslandChart
var _dice: RandomNumberGenerator


func _init(world: WorldFloor, chart: IslandChart) -> void:
	_world = world
	_chart = chart
	_dice = world.dice


func add() -> void:
	_add_arches()
	_add_columns()


## The feet of an arch stand in the void on both sides of a bridge.
func _add_arches() -> void:
	var stones: Array[Transform3D] = []
	for bridge in _chart.bridges:
		# The first one would stand before the core as one arrives.
		if bridge == _chart.comet or bridge == _chart.bridges[0]:
			continue
		# The way to the goal has them all, the others here and there.
		if bridge.half_width < 4.9 and _dice.randf() < 0.45:
			continue
		var from: Vector3 = bridge.points[0]
		var to: Vector3 = bridge.points[-1]
		var count: int = maxi(1, floori(from.distance_to(to) / _ARCH_EVERY) - 1)
		for n in count:
			var middle: Vector3 = from.lerp(to, (n + 0.5) / count)
			if _chart.get_depth(IslandChart.flat(middle)) < -1.5:
				_add_arch(stones, middle, (to - from).slide(Vector3.UP).normalized(), bridge.half_width + 2.0)
	DriftBatch.add_marble(_world, _make_stone(), stones, 0.05, 0.0)


func _add_arch(stones: Array[Transform3D], middle: Vector3, along: Vector3, wide: float) -> void:
	var across: Vector3 = Vector3.UP.cross(along)
	var high: float = wide * 1.35
	var step: float = PI * (wide + high) * 0.5 / _ARCH_STONES
	# Two or three stones at one shoulder are gone, and what is beside them
	# has drifted out.
	var hole: int = _dice.randi_range(3, _ARCH_STONES - 5)
	for n in _ARCH_STONES:
		var gap: int = absi(n - hole)
		if gap <= 1:
			continue
		var angle: float = lerpf(-0.22, PI + 0.22, n / (_ARCH_STONES - 1.0))
		var out: Vector3 = across * cos(angle) * wide + Vector3.UP * sin(angle) * high
		var loose: float = 1.4 / gap
		var turn: Basis = Basis(along, angle) * Basis(across, Vector3.UP, across.cross(Vector3.UP))
		turn = turn * Basis.from_euler(Vector3(_dice.randf_range(-0.12, 0.12), _dice.randf_range(-0.2, 0.2), _dice.randf_range(-0.12, 0.12)) * (0.5 + loose))
		stones.append(Transform3D(turn.scaled_local(Vector3(1.15, step * 0.86, 1.5)), middle + out * (1.0 + 0.10 * loose) + Vector3.UP * 0.6))


## Columns that broke long ago and never fell.
func _add_columns() -> void:
	var drums: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var places: Array[Vector2] = []
	for n in _TRIES:
		if places.size() >= _COLUMNS:
			break
		var at: Vector2 = Vector2(_dice.randf_range(-100.0, 100.0), _dice.randf_range(-100.0, 100.0))
		if _is_open(at, places):
			places.append(at)
			_add_column(drums, heads, at)
	DriftBatch.add_marble(_world, _make_drum(), drums, 0.12, 0.22)
	DriftBatch.add_marble(_world, _make_head(), heads, 0.12, 0.22)


func _is_open(at: Vector2, places: Array[Vector2]) -> bool:
	var depth: float = _chart.get_depth(at)
	if depth > -3.5 or (depth < -11.0 and depth != -INF):
		return false
	for bridge in _chart.bridges:
		if bridge.is_on(at, 4.5):
			return false
	for other in places:
		if other.distance_to(at) < 16.0:
			return false
	return true


func _add_column(drums: Array[Transform3D], heads: Array[Transform3D], at: Vector2) -> void:
	var place: Vector3 = Vector3(at.x, _chart.find_isle(at).height + _dice.randf_range(-9.0, -3.0), at.y)
	var lean: Vector3 = Vector3(_dice.randf_range(-0.25, 0.25), 1.0, _dice.randf_range(-0.25, 0.25))
	var wide: float = _dice.randf_range(0.9, 1.5)
	for n in _DRUMS:
		var stray: Vector3 = Vector3(_dice.randf_range(-0.5, 0.5), 0.0, _dice.randf_range(-0.5, 0.5)) * (0.4 + 0.25 * n)
		var tilt: Basis = Basis.from_euler(Vector3(_dice.randf_range(-0.16, 0.16), _dice.randf() * TAU, _dice.randf_range(-0.16, 0.16)) * Vector3(n * 0.5, 1.0, n * 0.5))
		drums.append(Transform3D(tilt.scaled_local(Vector3(wide, 1.0, wide) * (1.0 - 0.03 * n)), place + lean * (_DRUM_HEIGHT + 0.5 + 0.16 * n) * n + stray))
	heads.append(Transform3D(Basis.from_euler(Vector3(0.2, 0.4, -0.15)).scaled_local(Vector3.ONE * wide), place + lean * (_DRUM_HEIGHT + 1.6) * _DRUMS))


## A stone of an arch, one unit wide, with a raised band around it.
func _make_stone() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3.ZERO, Vector3(0.88, 1.0, 0.9))
	blocks.add_box(Vector3.ZERO, Vector3(1.0, 0.62, 1.0))
	blocks.add_box(Vector3(0.5, 0.0, 0.0), Vector3(0.12, 0.34, 0.62))
	return blocks.make()


func _make_drum() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.ZERO, 0.88, 0.86, _DRUM_HEIGHT, 9)
	for n in 9:
		var angle: float = TAU * n / 9.0
		blocks.add_box(Vector3(cos(angle), 0.0, sin(angle)) * 0.87 + Vector3.UP * _DRUM_HEIGHT * 0.5, Vector3(0.13, _DRUM_HEIGHT * 0.84, 0.2), Basis(Vector3.UP, -angle))
	return blocks.make()


func _make_head() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.ZERO, 0.84, 1.25, 0.6, 9)
	blocks.add_box(Vector3.UP * 0.85, Vector3(2.7, 0.5, 2.7))
	return blocks.make()
