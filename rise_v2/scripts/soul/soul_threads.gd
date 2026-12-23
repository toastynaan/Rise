class_name SoulThreads
extends Node3D
## Threads and chains between two moving points, all in one batch.
##
##   SoulThreads.of(self).draw(key, from, to, width)          a thread
##   SoulThreads.of(self).draw(key, from, to, width, true)    a chain
##
##   SoulThreads.of(self).flash(from, to, width, seconds)     a thread for once
##
## Call draw() on every tick one should show. `key` is any number that stays the
## same from tick to tick, so that it moves smoothly between two. One that
## is not drawn again fades out. Visual only.

const _GROUP: String = "soul_threads"
const _MOST: int = 90
const _STEPS: int = 14
const _FADE: float = 0.16


class Line:
	var from: Vector3
	var to: Vector3
	var from_before: Vector3
	var to_before: Vector3
	var width: float
	var is_chain: bool
	var tick: int
	var strength: float = 0.0


var _lines: Dictionary = {}
var _batch: MultiMesh
var _flash_key: int = -1000000000000000


static func of(source: Node) -> SoulThreads:
	var threads: SoulThreads = source.get_tree().get_first_node_in_group(_GROUP) as SoulThreads
	if threads == null:
		threads = SoulThreads.new()
		Level.of(source).add_child(threads)
	return threads


func draw(key: int, from: Vector3, to: Vector3, width: float = 0.07, is_chain: bool = false) -> void:
	var line: Line = _lines.get(key)
	if line == null:
		if _lines.size() >= _MOST:
			return
		line = Line.new()
		line.from = from
		line.to = to
		_lines[key] = line
	line.from_before = line.from
	line.to_before = line.to
	line.from = from
	line.to = to
	line.width = width
	line.is_chain = is_chain
	line.tick = Engine.get_physics_frames()


func flash(from: Vector3, to: Vector3, width: float = 0.07, seconds: float = 0.2) -> void:
	_flash_key -= 1
	draw(_flash_key, from, to, width)
	if _lines.has(_flash_key):
		(_lines[_flash_key] as Line).tick += roundi(seconds * Engine.physics_ticks_per_second)


func get_count() -> int:
	return _lines.size()


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, _make_strip(), SoulLook.thread_material(), _MOST, false)


func _process(delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var now: int = Engine.get_physics_frames()
	var shown: int = 0
	for key: int in _lines.keys():
		var line: Line = _lines[key]
		if now - line.tick > 2:
			line.strength -= delta / _FADE
			line.from_before = line.from
			line.to_before = line.to
			if line.strength <= 0.0:
				_lines.erase(key)
				continue
		else:
			line.strength = minf(line.strength + delta / _FADE, 1.0)
		var from: Vector3 = line.from_before.lerp(line.from, fraction)
		var way: Vector3 = line.to_before.lerp(line.to, fraction) - from
		if way.length_squared() < 0.01:
			continue
		var kind: float = 0.0
		if line.is_chain:
			kind = 1.0
		_batch.set_instance_transform(shown, Transform3D(Basis(Vector3.RIGHT, way, Vector3.BACK), from))
		_batch.set_instance_custom_data(shown, Color(fmod(absf(key * 0.618), 1.0), line.strength, line.width, kind))
		shown += 1
	_batch.visible_instance_count = shown


func _make_strip() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in _STEPS:
		var low: float = float(n) / _STEPS
		var high: float = float(n + 1) / _STEPS
		for corner: Vector2 in [Vector2(0.0, low), Vector2(1.0, low), Vector2(0.0, high), Vector2(1.0, low), Vector2(1.0, high), Vector2(0.0, high)]:
			tool.set_uv(corner)
			tool.add_vertex(Vector3(corner.x - 0.5, corner.y, 0.0))
	tool.index()
	return tool.commit()
