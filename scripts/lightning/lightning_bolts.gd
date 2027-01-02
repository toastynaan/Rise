class_name LightningBolts
extends Node3D
## Draws every bolt of lightning in the game in one batch: jagged, forked
## and gone in a blink.
##
##   LightningBolts.draw(self, from, to)
##   LightningBolts.draw(self, from, to, width, seconds, forks, tint, shape)
##
## `width` is that of the glow in meters. `forks` is the share of side
## branches shown, 0 to 1. A bolt of more than 0.4 seconds is a thin steady
## thread. Two bolts with the same `shape` (0 to 90) have the same bends, so one that
## is drawn again and again looks like one bolt. The oldest bolt makes room for a new
## one. Visual only.
##
## This only draws the line. For a strike from the sky with its light and
## its burn on the floor use LightningFx.strike().

## The plain blue of lightning. The same as ELECTRIC_MID in electric.gdshaderinc.
const BOLT: Color = Color(0.045, 0.4, 1.0)
## For the charge itself, what is numb and what is dying.
const COLD: Color = Color(0.3, 0.62, 1.0)
const _GROUP: String = "lightning_bolts"
const _SHADER: Shader = preload("res://shaders/lightning_bolt.gdshader")
const _CAPACITY: int = 260
const _MAX_PER_TICK: int = 60
## Both are powers of two, as the corners in the shader are. Then every corner is sharp.
const _MAIN_PIECES: int = 64
const _FORKS: int = 7
const _FORK_PIECES: int = 16

var _batch: MultiMesh
var _material: ShaderMaterial = ShaderMaterial.new()
var _next: int = 0
var _clock: float = 1.0
var _last_tick: int = -1
var _drawn_this_tick: int = 0


static func draw(source: Node, from: Vector3, to: Vector3, width: float = 0.3, seconds: float = 0.17, forks: float = 0.5, tint: Color = BOLT, shape: float = -1.0) -> void:
	var bolts: LightningBolts = source.get_tree().get_first_node_in_group(_GROUP) as LightningBolts
	if bolts == null:
		bolts = LightningBolts.new()
		Level.of(source).add_child(bolts)
	bolts._draw_bolt(from, to, width, seconds, forks, tint, shape if shape >= 0.0 else randf() * 90.0)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_material.shader = _SHADER
	_batch = PooledBatch.add_to(self, _make_mesh(), _material, _CAPACITY, false)
	_batch.visible_instance_count = _CAPACITY
	for n in _CAPACITY:
		_batch.set_instance_custom_data(n, Color(-10.0, 0.1, 0.0, 0.0))


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("now", _clock)


func _draw_bolt(from: Vector3, to: Vector3, width: float, seconds: float, forks: float, tint: Color, shape: float) -> void:
	var tick: int = Engine.get_physics_frames()
	if tick != _last_tick:
		_last_tick = tick
		_drawn_this_tick = 0
	var along: Vector3 = to - from
	if _drawn_this_tick >= _MAX_PER_TICK or along.length_squared() < 0.01:
		return
	_drawn_this_tick += 1
	var side: Vector3 = Vector3.RIGHT
	if absf(along.normalized().x) > 0.9:
		side = Vector3.FORWARD
	side = side.cross(along).normalized()
	_batch.set_instance_transform(_next, Transform3D(Basis(side, along, side.cross(along).normalized()), from))
	_batch.set_instance_color(_next, Color(tint, forks))
	_batch.set_instance_custom_data(_next, Color(_clock, seconds, shape, width))
	_next = (_next + 1) % _CAPACITY


## One long strip and a few short ones for the forks. The shader puts them
## where they belong.
func _make_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_strip(tool, 0, _MAIN_PIECES)
	for fork in _FORKS:
		_add_strip(tool, fork + 1, _FORK_PIECES)
	# Corners that two pieces share are kept once.
	tool.index()
	return tool.commit()


func _add_strip(tool: SurfaceTool, branch: int, pieces: int) -> void:
	for n in pieces:
		var low: float = float(n) / pieces
		var high: float = float(n + 1) / pieces
		for corner: Vector2 in [Vector2(-1.0, low), Vector2(1.0, low), Vector2(1.0, high), Vector2(-1.0, low), Vector2(1.0, high), Vector2(-1.0, high)]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv2(Vector2(branch, 0.0))
			tool.add_vertex(Vector3(corner.x, corner.y, 0.0))
