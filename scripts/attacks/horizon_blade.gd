class_name HorizonBlade
extends Node3D
## The cut of Horizon Cut: a line of fire at waist height, as wide as the
## view, that sweeps forward and cuts everyone it passes, once.
##
## It is made of columns one meter wide. A wall stops the columns that meet
## it and the rest fly on. Where they end, they leave hanging lines.
##
## Made in code: set the values, add it to the level, then call sweep(). It
## frees itself.

const _SPEED: float = 30.0
const _HEIGHT: float = 1.0
const _HIGHEST_STEP: float = 1.3
const _COLUMN: float = 1.0
const _MOST_COLUMNS: int = 48
## The cut opens from the middle to the sides in this many seconds.
const _OPEN_TIME: float = 0.12
const _TRAIL: float = 1.5
## Neighbours further apart than this leave two lines.
const _LARGEST_GAP: float = 1.2

var length: float = 20.0
var width: float = 24.0
var hit: HitInfo

var _way: Vector3 = Vector3.FORWARD
var _side: Vector3 = Vector3.RIGHT
var _start: Vector3 = Vector3.ZERO
var _reached: float = 0.0
var _age: float = 0.0
var _horde: HordeSim
## How far each column has come, its height, and whether it still flies.
var _ends: PackedFloat32Array = PackedFloat32Array()
var _heights: PackedFloat32Array = PackedFloat32Array()
var _flies: PackedByteArray = PackedByteArray()
var _bosses: Dictionary = {}
var _edge: MultiMesh
var _flames: MultiMesh


func sweep(from: Vector3, way: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_way = way
	_side = way.cross(Vector3.UP)
	_start = from
	var count: int = clampi(roundi(width / _COLUMN), 4, _MOST_COLUMNS)
	_ends.resize(count)
	_heights.resize(count)
	_heights.fill(from.y)
	_flies.resize(count)
	_flies.fill(1)
	_edge = PooledBatch.add_to(self, HangingLinesView.build_ribbons(), HangingLinesView.make_material(preload("res://shaders/hanging_line.gdshader")), count, false)
	_flames = PooledBatch.add_to(self, HangingLinesView.build_ribbons(), HangingLinesView.make_material(preload("res://shaders/line_flame.gdshader")), count, false)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"judgement", -3.0)
	Sfx.play(&"spell", -5.0)


func _physics_process(delta: float) -> void:
	_age += delta
	var before: float = _reached
	_reached = minf(_reached + _SPEED * delta, length)
	for n in _ends.size():
		if _flies[n] == 1:
			_move_column(n)
	_cut(before, _reached)
	if _reached >= length or not _flies.has(1):
		_leave_lines()
		queue_free()


func _move_column(n: int) -> void:
	var place: Vector3 = _start + _side * _get_offset(n) + _way * _reached
	var floor_height: float = _horde.nav.height_at(place)
	if not _horde.nav.is_walkable_at(place) or absf(floor_height - _heights[n]) > _HIGHEST_STEP:
		_flies[n] = 0
		return
	_heights[n] = floor_height
	_ends[n] = _reached


func _cut(from: float, to: float) -> void:
	var middle: Vector3 = _start + _way * (from + to) * 0.5
	for index in _horde.query_circle(middle, width * 0.5 + 1.0):
		var offset: Vector3 = _horde.get_agent_position(index) - _start
		var along: float = offset.dot(_way)
		if along < from or along >= to:
			continue
		var column: int = _get_column(offset.dot(_side))
		if column >= 0 and _flies[column] == 1:
			_horde.damage_agent(index, hit, _way)
	for enemy in Hits.get_big_enemies(self):
		var offset: Vector3 = enemy.global_position - _start
		var along: float = offset.dot(_way)
		var column: int = _get_column(offset.dot(_side))
		if column < 0 or _flies[column] == 0 or _bosses.has(enemy) or along < from - enemy.radius or along > to + enemy.radius:
			continue
		_bosses[enemy] = true
		enemy.take_hit(hit, _way)


func _get_offset(n: int) -> float:
	return (n + 0.5 - _ends.size() * 0.5) * _COLUMN


## The column at a distance to the right of the middle, or -1.
func _get_column(across: float) -> int:
	var n: int = floori(across / _COLUMN + _ends.size() * 0.5)
	return n if n >= 0 and n < _ends.size() else -1


## Columns that ended side by side share one line.
func _leave_lines() -> void:
	var line: HangingLine = null
	var lines: Array[HangingLine] = []
	for n in _ends.size():
		if _ends[n] < 1.0:
			line = null
			continue
		var is_joined: bool = line != null and absf(_ends[n] - _ends[n - 1]) <= _LARGEST_GAP and absf(_heights[n] - _heights[n - 1]) < 0.5
		if not is_joined:
			line = HangingLine.new()
			lines.append(line)
			line.pieces.append(_get_place(n) - _side * _COLUMN * 0.5)
			line.pieces.append(_get_place(n) + _side * _COLUMN * 0.5)
		elif is_equal_approx(_ends[n], _ends[n - 1]) and line.get_piece_count() == 1:
			line.pieces[1] = _get_place(n) + _side * _COLUMN * 0.5
		else:
			line.pieces.append(line.pieces[line.pieces.size() - 1])
			line.pieces.append(_get_place(n) + _side * _COLUMN * 0.5)
	for left in lines:
		left.middle = (left.pieces[0] + left.pieces[left.pieces.size() - 1]) * 0.5
		left.age = 1.0
		SearingEdgeRule.leave_line(self, left, hit)


func _get_place(n: int) -> Vector3:
	return _start + _side * _get_offset(n) + _way * _ends[n] + Vector3.UP * (_heights[n] - _start.y + _HEIGHT)


func _process(_delta: float) -> void:
	var half: float = _ends.size() * 0.5
	var opened: float = clampf(_age / _OPEN_TIME, 0.0, 1.0)
	var fade: float = clampf((length - _reached) / 3.0, 0.25, 1.0)
	for n in _ends.size():
		var is_open: bool = absf(n + 0.5 - half) <= half * opened
		var width_now: float = 1.1 if is_open else 0.001
		var place: Vector3 = _get_place(n)
		var from: Vector3 = place - _side * _COLUMN * 0.5
		var to: Vector3 = place + _side * _COLUMN * 0.5
		_edge.set_instance_transform(n, HangingLinesView.stretch(from, to, width_now, width_now * 1.4))
		_edge.set_instance_color(n, Color(float(n == 0), float(n == _ends.size() - 1), 0.0))
		_edge.set_instance_custom_data(n, Color(0.95, 1.0, n * 0.13, _COLUMN))
		# The flames stream back from the edge.
		var back: Vector3 = _way * _TRAIL * 0.4 - Vector3.UP * 0.15
		_flames.set_instance_transform(n, HangingLinesView.stretch(from - back, to - back, 1.1 * width_now, _TRAIL * width_now))
		_flames.set_instance_color(n, Color.BLACK)
		_flames.set_instance_custom_data(n, Color(fmod(_age * 2.0 + n * 0.29, 0.45) + 0.2 * (1.0 - fade), n * 0.17, _COLUMN, 0.0))
	_edge.visible_instance_count = _ends.size()
	_flames.visible_instance_count = _ends.size()
	for share: float in [0.2, 0.5, 0.8]:
		FireLights.offer(self, _get_place(int(_ends.size() * share)), 1.6)
