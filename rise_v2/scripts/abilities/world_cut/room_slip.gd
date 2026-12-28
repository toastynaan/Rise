class_name RoomSlip
extends Node3D
## What a World Cut looks like: a black line that tears open along the floor,
## a bright one in the air above it, and streaks that run forward on its left
## and back on its right. Visual only.
##
##   RoomSlip.show_at(self, from, to)

const _WIDTH: float = 1.8
## The crack that hangs in the air for a blink.
const _CRACK_HEIGHT: float = 2.4
const _CRACK_TIME: float = 0.16
const _OPEN_TIME: float = 0.07
const _HOLD_TIME: float = 0.45
const _SHUT_TIME: float = 0.4
## Streaks on each side, and how far off the line the first and last are.
const _STREAKS: int = 3
const _NEAREST: float = 1.3
const _FURTHEST: float = 4.6
const _STREAK_LENGTH: float = 5.0


static func show_at(source: Node, from: Vector3, to: Vector3) -> void:
	var slip: RoomSlip = RoomSlip.new()
	Level.of(source).add_child(slip)
	slip._play(from, to)


func _play(from: Vector3, to: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var way: Vector3 = (to - from).normalized()
	var length: float = from.distance_to(to)
	var middle: Vector3 = (from + to) * 0.5
	global_transform = Transform3D(Basis.looking_at(-way, Vector3.UP), middle + Vector3.UP * 0.1)
	var seam: MeshInstance3D = VoidLook.make_seam()
	add_child(seam)
	# A value can only be tweened once it has been set.
	VoidLook.set_value(seam, &"shut", 0.0)
	VoidLook.set_value(seam, &"fade", 1.0)
	seam.scale = Vector3(_WIDTH, 1.0, 0.1)
	var tween: Tween = create_tween()
	tween.tween_property(seam, "scale:z", length, _OPEN_TIME)
	tween.tween_interval(_HOLD_TIME)
	tween.tween_property(seam.material_override, "shader_parameter/shut", 1.0, _SHUT_TIME)
	tween.tween_property(seam.material_override, "shader_parameter/fade", 0.0, 0.1)
	tween.tween_callback(queue_free)
	SlashFlash.along(Level.of(self), middle + Vector3.UP * 1.1, way, length, 0.16, Schools.School.VOID)
	_add_streaks(middle, way)
	_add_crack(length)


## The same black line, standing upright over the one on the floor.
func _add_crack(length: float) -> void:
	var crack: MeshInstance3D = VoidLook.make_seam()
	add_child(crack)
	crack.rotation.z = PI * 0.5
	crack.position.y = _CRACK_HEIGHT * 0.5
	crack.scale = Vector3(_CRACK_HEIGHT, 1.0, length)
	VoidLook.set_value(crack, &"fade", 1.0)
	var tween: Tween = crack.create_tween()
	tween.tween_property(crack, "scale:x", 0.2, _CRACK_TIME).set_ease(Tween.EASE_IN)
	tween.tween_property(crack.material_override, "shader_parameter/fade", 0.0, 0.06)
	tween.tween_callback(crack.queue_free)



func _add_streaks(middle: Vector3, way: Vector3) -> void:
	var right: Vector3 = way.cross(Vector3.UP)
	for n in _STREAKS * 2:
		var side: float = 1.0 if n % 2 == 0 else -1.0
		var out: float = lerpf(_NEAREST, _FURTHEST, floorf(n * 0.5) / (_STREAKS - 1))
		var start: Vector3 = middle + right * side * out + Vector3.UP * 0.12 + way * side * _STREAK_LENGTH * 0.5
		var streak: MeshInstance3D = MeshInstance3D.new()
		streak.mesh = SlashFlash.get_line_mesh()
		streak.top_level = true
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(streak)
		streak.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP).scaled_local(Vector3(0.09, 0.03, _STREAK_LENGTH)), start)
		var tween: Tween = streak.create_tween()
		tween.tween_property(streak, "global_position", start - way * side * WorldCutRule.SLIDE, RiftRules.FOLD_TIME).set_ease(Tween.EASE_IN)
		tween.tween_property(streak, "scale:x", 0.001, 0.18)
		tween.tween_callback(streak.queue_free)
