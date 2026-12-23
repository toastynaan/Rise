class_name HangingLinesView
extends Node3D
## Draws the lines of SearingEdgeRule: thin cuts that glow in the air and
## heat up from red to white, and the sheets of flame they become.
## Visual only.

const _MOST_PIECES: int = 700
const _MOST_SHEETS: int = 420
const _GLOW_WIDTH: float = 0.75
const _FLASH_TIME: float = 0.42
## Height of the flame over and under the line.
const _FLASH_HEIGHT: float = 2.5
const _FLASH_DEPTH: float = 1.3
## How long closing walls need to meet.
const _SHUT_TIME: float = 0.13
const _LIGHTS_PER_LINE: int = 3

## One piece of a line, burning.
class Sheet:
	var from: Vector3
	var to: Vector3
	## The way it flies while closing walls meet.
	var shut: Vector3
	var age: float
	var look_seed: float
	## Red and green are 1 where the line starts or ends.
	var ends: Color

var rule: SearingEdgeRule

var _lines: MultiMesh
var _flames: MultiMesh
var _sheets: Array[Sheet] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lines = PooledBatch.add_to(self, build_ribbons(), make_material(preload("res://shaders/hanging_line.gdshader")), _MOST_PIECES, false)
	_flames = PooledBatch.add_to(self, build_ribbons(), make_material(preload("res://shaders/line_flame.gdshader")), _MOST_SHEETS, false)


## Turns a line into flame.
func flash(line: HangingLine) -> void:
	var count: int = line.get_piece_count()
	for n in count:
		if _sheets.size() >= _MOST_SHEETS:
			_sheets.pop_front()
		var sheet: Sheet = Sheet.new()
		sheet.from = line.pieces[n * 2]
		sheet.to = line.pieces[n * 2 + 1]
		sheet.look_seed = randf()
		sheet.ends = _get_ends(line, n)
		if line.shape == HangingLine.Shape.WALLS:
			var gap: Vector3 = line.middle - (sheet.from + sheet.to) * 0.5
			sheet.shut = gap * 0.85
		_sheets.append(sheet)
	var spark: Vector3 = line.pieces[(count / 2) * 2].lerp(line.pieces[(count / 2) * 2 + 1], randf())
	FireFx.embers(self, spark)


func _process(delta: float) -> void:
	_draw_lines()
	_draw_flames(delta)


func _draw_lines() -> void:
	var written: int = 0
	for volley in rule.volleys:
		var heat: float = volley.get_heat()
		for n in range(volley.lit, volley.lines.size()):
			var line: HangingLine = volley.lines[n]
			var shown: int = line.get_shown_count()
			for k in shown:
				if written >= _MOST_PIECES:
					break
				var from: Vector3 = line.pieces[k * 2]
				var to: Vector3 = line.pieces[k * 2 + 1]
				var width: float = _GLOW_WIDTH * (0.8 + 0.5 * heat)
				_lines.set_instance_transform(written, stretch(from, to, width, width))
				_lines.set_instance_color(written, _get_ends(line, k))
				_lines.set_instance_custom_data(written, Color(heat, smoothstep(0.0, 0.1, line.age), fmod(n * 0.37 + k * 0.13, 1.0), from.distance_to(to)))
				written += 1
	_lines.visible_instance_count = written


func _draw_flames(delta: float) -> void:
	for n in range(_sheets.size() - 1, -1, -1):
		_sheets[n].age += delta
		if _sheets[n].age >= _FLASH_TIME:
			_sheets.remove_at(n)
	for n in _sheets.size():
		var sheet: Sheet = _sheets[n]
		var share: float = sheet.age / _FLASH_TIME
		var moved: Vector3 = sheet.shut * ease(clampf(sheet.age / _SHUT_TIME, 0.0, 1.0), 2.0)
		var lift: Vector3 = moved + Vector3.UP * (0.25 + 0.5 * share)
		var tall: float = _FLASH_HEIGHT * smoothstep(-0.12, 0.16, share)
		_flames.set_instance_transform(n, stretch(sheet.from + lift, sheet.to + lift, tall, _FLASH_DEPTH * (0.4 + share)))
		_flames.set_instance_color(n, sheet.ends)
		_flames.set_instance_custom_data(n, Color(share, sheet.look_seed, sheet.from.distance_to(sheet.to), 0.0))
		if n % maxi(_sheets.size() / _LIGHTS_PER_LINE, 1) == 0:
			FireLights.offer(self, (sheet.from + sheet.to) * 0.5 + moved, 2.0 * (1.0 - share))
	_flames.visible_instance_count = _sheets.size()


## Red and green say whether the line starts or ends in this piece.
static func _get_ends(line: HangingLine, piece: int) -> Color:
	match line.shape:
		HangingLine.Shape.RING:
			return Color.BLACK
		HangingLine.Shape.WALLS:
			return Color(1.0, 1.0, 0.0)
	return Color(float(piece == 0), float(piece == line.get_piece_count() - 1), 0.0)


## Lays a ribbon from one point to the other. X stands upright.
static func stretch(from: Vector3, to: Vector3, tall: float, deep: float) -> Transform3D:
	var way: Vector3 = to - from
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	if side == Vector3.ZERO:
		side = Vector3.RIGHT
	var up: Vector3 = side.cross(way).normalized()
	return Transform3D(Basis(up * tall, way, side * deep), from)


static func make_material(shader: Shader) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	return material


## An upright ribbon and a flat one that cross along the Y axis, 1 m long.
## UV.x runs across from 0 to 1, UV.y along.
static func build_ribbons() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(corner)
			tool.set_uv2(Vector2(1.0 if side == Vector3.BACK else 0.0, 0.0))
			tool.add_vertex(side * (corner.x - 0.5) + Vector3.UP * corner.y)
	return tool.commit()
