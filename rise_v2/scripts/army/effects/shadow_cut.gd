class_name ShadowCut
extends MeshInstance3D
## The stab of a shadow: two crossed streaks of violet light, thin at the
## ends and bright in the middle, that flare and are gone.
##
## Made in code with ShadowCut.spawn(). Visual only.

const _TIME: float = 0.22
const _MAX_LIVE: int = 24

static var _live: int = 0
static var _mesh: Mesh
static var _material: ShaderMaterial


## `direction` is the way the stab goes, `length` is in meters.
static func spawn(level: Node, place: Vector3, direction: Vector3, length: float) -> void:
	if _live >= _MAX_LIVE:
		return
	var cut: ShadowCut = ShadowCut.new()
	level.add_child(cut)
	cut.global_position = place
	cut._play(direction, length)


func _enter_tree() -> void:
	_live += 1


func _exit_tree() -> void:
	_live -= 1


func _play(direction: Vector3, length: float) -> void:
	if _mesh == null:
		var pieces: MeshPieces = MeshPieces.new()
		pieces.glow = 1.6
		for side: float in [-1.0, 1.0]:
			var end: Vector3 = Vector3(0.36 * side, 0.36, 0.0)
			pieces.rod(Vector3.ZERO, end, 0.045, SummonLooks.GLOW, 0.0)
			pieces.rod(Vector3.ZERO, -end, 0.045, SummonLooks.GLOW, 0.0)
		_mesh = pieces.commit()
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/bone_prop.gdshader")
	mesh = _mesh
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rotation = Vector3(0.0, atan2(-direction.x, -direction.z), randf_range(-0.3, 0.3))
	scale = Vector3(0.3, 0.3, 1.0) * length
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3(1.0, 1.0, 1.0) * length, _TIME * 0.35).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3(1.25, 0.02, 0.02) * length, _TIME * 0.65).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
