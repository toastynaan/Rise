class_name ElectricGlows
extends Node3D
## The flashes where lightning lands, all in one batch. Visual only.
##
##   ElectricGlows.add(self, place, 1.2, 0.2)         in the air, `1.2` m wide to each side
##   ElectricGlows.add(self, place, 1.8, 0.3, true)   on the ground

const _GROUP: String = "electric_glows"
const _SHADER: Shader = preload("res://schools/lightning/shared/electric_glow.gdshader")
const _MOST: int = 48
const _LIFT: float = 0.1

var _batch: MultiMesh
var _paint: ShaderMaterial = ShaderMaterial.new()
var _next: int = 0
var _now: float = 1.0


static func add(source: Node, place: Vector3, size: float, seconds: float, is_flat: bool = false) -> void:
	var glows: ElectricGlows = source.get_tree().get_first_node_in_group(_GROUP) as ElectricGlows
	if glows == null:
		glows = ElectricGlows.new()
		Level.of(source).add_child(glows)
	glows._add(place, size, seconds, is_flat)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_paint.shader = _SHADER
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_batch = PooledBatch.add_to(self, plane, _paint, _MOST, false)
	_batch.visible_instance_count = _MOST
	for n in _MOST:
		_batch.set_instance_custom_data(n, Color(-100.0, 0.1, 0.0, 0.0))


func _process(delta: float) -> void:
	_now += delta
	_paint.set_shader_parameter(&"now", _now)


func _add(place: Vector3, size: float, seconds: float, is_flat: bool) -> void:
	var turn: Basis = Basis.IDENTITY
	if is_flat:
		turn = GroundTilt.get_basis(self, place)
		place += Vector3.UP * _LIFT
	_batch.set_instance_transform(_next, Transform3D(turn.scaled_local(Vector3.ONE * size), place))
	_batch.set_instance_custom_data(_next, Color(_now, seconds, randf(), float(is_flat)))
	_next = (_next + 1) % _MOST
