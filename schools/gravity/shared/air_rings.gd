class_name AirRings
extends Node3D
## Rings of pushed air. Every Gravity move that pushes leaves them.
##
##   AirRings.open(self, place, way, 0.3, 1.4, 0.35)
##
## The ring faces `way` and widens from 0.3 m to 1.4 m in 0.35 seconds. The first
## call makes one node in the level, and its rings are used in turn. Visual only.

const _GROUP: String = "air_rings"
const _SHADER: Shader = preload("res://schools/gravity/shared/air_ring.gdshader")
const _COUNT: int = 48


class Ring:
	var visual: MeshInstance3D
	var age: float = 0.0
	var seconds: float = 0.0
	var from: float = 0.0
	var to: float = 0.0


var _rings: Array[Ring] = []
var _next: int = 0


static func open(source: Node, place: Vector3, way: Vector3, from: float, to: float, seconds: float, strength: float = 1.0) -> void:
	var rings: AirRings = source.get_tree().get_first_node_in_group(_GROUP) as AirRings
	if rings == null:
		rings = AirRings.new()
		Level.of(source).add_child(rings)
	rings._open(place, way, from, to, seconds, strength)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var square: QuadMesh = QuadMesh.new()
	square.size = Vector2(2.0, 2.0)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = _SHADER
	for n in _COUNT:
		var ring: Ring = Ring.new()
		ring.visual = MeshInstance3D.new()
		ring.visual.mesh = square
		ring.visual.material_override = paint
		ring.visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visual.visible = false
		add_child(ring.visual)
		_rings.append(ring)


func _open(place: Vector3, way: Vector3, from: float, to: float, seconds: float, strength: float) -> void:
	var ring: Ring = _rings[_next]
	_next = (_next + 1) % _COUNT
	ring.age = 0.0
	ring.seconds = seconds
	ring.from = from
	ring.to = to
	var up: Vector3 = Vector3.UP
	if absf(way.normalized().y) > 0.98:
		up = Vector3.FORWARD
	ring.visual.global_transform = Transform3D(Basis.looking_at(way, up), place)
	ring.visual.set_instance_shader_parameter(&"seed", randf())
	ring.visual.set_instance_shader_parameter(&"strength", strength)
	ring.visual.visible = true
	_show(ring)


func _process(delta: float) -> void:
	for ring in _rings:
		if not ring.visual.visible:
			continue
		ring.age += delta
		if ring.age >= ring.seconds:
			ring.visual.visible = false
		else:
			_show(ring)


## Fast at first, then slower.
func _show(ring: Ring) -> void:
	var share: float = ring.age / ring.seconds
	ring.visual.scale = Vector3.ONE * lerpf(ring.from, ring.to, 1.0 - (1.0 - share) * (1.0 - share))
	ring.visual.set_instance_shader_parameter(&"age", share)
