class_name CrescentLook
extends MeshInstance3D
## What one sees of one Crescent Slash: the crescent comes down from above, drives
## into the ground and tears splinters out of it. Visual only.
##
##   CrescentLook.play(level, place, along, 3.0, school)
##
## `place` is where it strikes the ground. `along` is flat: the way the crescent
## goes as it comes down, and the way of the slit it leaves. It frees itself.

const _SHADER: Shader = preload("res://schools/blade/crescent_slash/look/crescent.gdshader")
## Seconds until it is in the ground.
const FALL_TIME: float = 0.075
const _HOLD_TIME: float = 0.05
const _GO_TIME: float = 0.26
const _FIRST_SHOWN: float = 0.3
## Where it begins, in radians over level, and how high its middle is, as a share
## of its radius.
const _TOP: float = 2.05
const _MIDDLE_HEIGHT: float = 0.3

var _radius: float = 3.0
var _along: Vector3 = Vector3.RIGHT
var _place: Vector3 = Vector3.ZERO
var _school: int = Schools.School.BLADE
var _seed: float = randf() * 20.0


static func play(level: Node, place: Vector3, along: Vector3, radius: float, school: int, broad: float = 1.0) -> void:
	var look: CrescentLook = CrescentLook.new()
	look._radius = radius
	look._along = along
	look._place = place
	look._school = school
	look.set_instance_shader_parameter("size", Vector2(radius, broad))
	level.add_child(look)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = ArcMesh.get_band()
	custom_aabb = AABB(Vector3.ONE * -1.2, Vector3.ONE * 2.4)
	material_override = BladePaint.make(_SHADER, _school)
	# Its lower end lies exactly on `_place`.
	var ahead: float = sqrt(1.0 - _MIDDLE_HEIGHT * _MIDDLE_HEIGHT) * _radius
	var middle: Vector3 = _place - _along * ahead + Vector3.UP * _MIDDLE_HEIGHT * _radius
	global_transform = Transform3D(Basis(_along, Vector3.UP, _along.cross(Vector3.UP)).scaled(Vector3.ONE * _radius), middle)
	_show_progress(_FIRST_SHOWN)
	var tween: Tween = create_tween()
	tween.tween_method(_show_progress, _FIRST_SHOWN, 1.0, FALL_TIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(_strike)
	tween.tween_interval(_HOLD_TIME)
	tween.tween_method(_show_progress, 1.0, 2.0, _GO_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(queue_free)


func _show_progress(progress: float) -> void:
	set_instance_shader_parameter("stroke_now", Vector4(progress, _TOP, -asin(_MIDDLE_HEIGHT) - 0.04, _seed))


## It is in the ground: two fans of splinters, a few that hang in the air, and a
## slit that stays.
func _strike() -> void:
	var size: float = _radius / 3.0
	for side: float in [-1.0, 1.0]:
		var way: Vector3 = _along * side + Vector3.UP * 0.75
		SteelShards.burst(self, _place + _along * side * 0.3, way.normalized(), 0.55, 12.0 * size, 1.05 * size, 15, _school)
	for n in 5:
		var out: Vector3 = Vector3(randfn(0.0, 1.0), absf(randfn(0.9, 0.5)), randfn(0.0, 1.0)) * size
		SteelShards.fly(self, _place + out * 1.1, out * 1.2, randf_range(0.25, 0.5) * size, _school, SteelShards.Kind.GLINT, 0.5)
	GroundMarks.scar(self, _place - _along * 1.9 * size, _place + _along * 1.5 * size, 0.24 * size, _school)
	GroundMarks.crack(self, _place, 1.35 * size, _school)
	SteelSparks.glint(self, _place + Vector3.UP * 0.8, 2.4, 6.0 * size)
