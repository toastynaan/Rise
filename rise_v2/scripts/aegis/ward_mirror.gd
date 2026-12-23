class_name WardMirror
extends MeshInstance3D
## One mirror of light. It stands in the world or stays beside the player. The
## ability moves and counts it. Visual only.

const _FADE: float = 6.0

var side: Vector3 = Vector3.FORWARD
var left: float = 3.0
## Blows it can still catch.
var charges: int = 3
var has_been_used: bool = false
## True once it stays where its time ended.
var is_standing: bool = false

var _shown: float = 0.0
var _flash: float = 0.0


func setup(is_dark: bool, size: float) -> void:
	mesh = AegisLook.mirror()
	material_override = AegisLook.glass(is_dark)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	scale = Vector3.ONE * size


func flash() -> void:
	_flash = 1.0


func put_at(place: Vector3) -> void:
	var size: float = scale.x
	global_transform = SoulLook.aim(place, side, Vector3.ONE * size)


func is_over() -> bool:
	return left <= 0.0 or charges <= 0


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 0.0 if is_over() else 1.0, _FADE * delta)
	_flash = move_toward(_flash, 0.0, 5.0 * delta)
	set_instance_shader_parameter("strength", _shown * (0.8 + _flash * 0.8))
	if is_over() and _shown <= 0.0:
		queue_free()
