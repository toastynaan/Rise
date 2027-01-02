class_name WaterPool
extends MeshInstance3D
## Shallow water on the ground, as it looks: a lane, a circle or a whirlpool. It opens by
## itself. Visual only. WaterCurrent is the water that pushes enemies.
##
##   var pool: WaterPool = WaterPool.circle(2.5)
##   var pool: WaterPool = WaterPool.circle(2.5, 0.6)    turns a second of a whirlpool
##   var pool: WaterPool = WaterPool.lane(1.2, 4.0)      half its width, half its length
##   add_child(pool)
##   pool.let_go(0.5)                                    it runs off

const _SHADER: Shader = preload("res://schools/water/shared/pool.gdshader")
## The box is this much bigger than the water, and reaches so far up and down.
const _ROOM: float = 1.3
const _DEEP: float = 1.2
const _OPENS: float = 0.25

static var _look: ShaderMaterial


static func circle(radius: float, whirl: float = 0.0) -> WaterPool:
	return _make(Vector2(radius, radius), true, whirl)


static func lane(half_width: float, half_length: float) -> WaterPool:
	return _make(Vector2(half_width, half_length), false, 0.0)


static func _make(half_size: Vector2, is_round: bool, whirl: float) -> WaterPool:
	var pool: WaterPool = WaterPool.new()
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = _SHADER
		_look.render_priority = -1
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(half_size.x * _ROOM, _DEEP, half_size.y * _ROOM) * 2.0
	pool.mesh = box
	pool.material_override = _look
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.set_instance_shader_parameter(&"half_size", half_size)
	pool.set_instance_shader_parameter(&"is_round", float(is_round))
	pool.set_instance_shader_parameter(&"whirl", whirl)
	pool.set_instance_shader_parameter(&"own", randf())
	pool.set_instance_shader_parameter(&"gone", 1.0)
	return pool


func _ready() -> void:
	create_tween().tween_method(_set_gone, 0.9, 0.0, _OPENS).set_ease(Tween.EASE_OUT)


func let_go(seconds: float) -> void:
	if get_parent() != Level.of(self):
		reparent(Level.of(self))
	var tween: Tween = create_tween()
	tween.tween_method(_set_gone, 0.0, 1.0, seconds)
	tween.tween_callback(queue_free)


func _set_gone(share: float) -> void:
	set_instance_shader_parameter(&"gone", share)
