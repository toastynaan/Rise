class_name WaterBreaker
extends MeshInstance3D
## A breaking wave: straight, closed to a ring, or a part of one. It rises by itself.
## Whoever made it moves it. Visual only.
##
##   var breaker: WaterBreaker = WaterBreaker.front(1.2, 1.3)    half its width, its height
##   var breaker: WaterBreaker = WaterBreaker.ring(0.8)          its height
##   add_child(breaker)                                          it rolls toward -Z
##   breaker.set_radius(2.0)                                     for a ring
##   breaker.let_go(0.4)                                         it breaks and runs out
##
##   WaterBreaker.dash(self, place, way, 0.6, 3.5, 1.1)    a splash that does it all by
##                     itself: half its angle in radians, how far it runs, its height

const _SHADER: Shader = preload("res://schools/water/shared/breaker.gdshader")
const _COLUMNS: int = 96
const _ROWS: int = 30
const _RISES: float = 0.14
## The sides of a straight one hang back by this share of its half width.
const _BEND: float = 0.34
const _DASH_STARTS: float = 0.55
const _DASH_RUNS: float = 0.24
const _DASH_BREAKS: float = 0.3

var _shape: Vector4


static func front(half_width: float, height: float) -> WaterBreaker:
	return _make(Vector4(half_width, height, _BEND, randf()), 0.0)


static func ring(height: float) -> WaterBreaker:
	return _make(Vector4(1.0, height, 0.0, randf()), 0.1)


static func dash(source: Node, place: Vector3, way: Vector3, half_angle: float, reach: float, height: float) -> void:
	var breaker: WaterBreaker = _make(Vector4(1.0, height, 0.0, randf()), _DASH_STARTS)
	breaker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	breaker.set_instance_shader_parameter(&"sector", half_angle if half_angle < 3.1 else 3.15)
	Level.of(source).add_child(breaker)
	breaker.global_transform = Transform3D(GroundTilt.get_basis(source, place) * Basis.looking_at(way), place)
	# Its crest curls over ahead of the place where it stands.
	var ends: float = maxf(reach - height * 0.6, _DASH_STARTS + 0.4)
	var tween: Tween = breaker.create_tween()
	tween.tween_method(breaker.set_radius, _DASH_STARTS, ends, _DASH_RUNS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(breaker.let_go.bind(_DASH_BREAKS))


static func _make(shape: Vector4, radius: float) -> WaterBreaker:
	var breaker: WaterBreaker = WaterBreaker.new()
	WaterGrid.show(breaker, _SHADER, _COLUMNS, _ROWS)
	breaker._shape = shape
	breaker.set_instance_shader_parameter(&"shape", shape)
	breaker.set_instance_shader_parameter(&"radius", radius)
	breaker.set_instance_shader_parameter(&"sector", 3.15)
	breaker.set_instance_shader_parameter(&"risen", 0.0)
	breaker.set_instance_shader_parameter(&"broken", 0.0)
	return breaker


func _ready() -> void:
	create_tween().tween_method(_set_risen, 0.1, 1.0, _RISES).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func set_half_width(half_width: float) -> void:
	_shape.x = half_width
	set_instance_shader_parameter(&"shape", _shape)


func set_radius(radius: float) -> void:
	set_instance_shader_parameter(&"radius", maxf(radius, 0.05))


func let_go(seconds: float) -> void:
	if get_parent() != Level.of(self):
		reparent(Level.of(self))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var tween: Tween = create_tween()
	tween.tween_method(_set_broken, 0.0, 1.0, seconds)
	tween.tween_callback(queue_free)


func _set_risen(share: float) -> void:
	set_instance_shader_parameter(&"risen", share)


func _set_broken(share: float) -> void:
	set_instance_shader_parameter(&"broken", share)
