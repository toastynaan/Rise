class_name RainStreaks
extends MultiMeshInstance3D
## Draws every falling streak of Blood Rain in a level, and the splash of each.
## Visual only. A streak is added once, rain.gdshader does the rest.
##
##   RainStreaks.of(self).fall(land, 6.0)           from 6 m up onto `land`
##   RainStreaks.of(self).fall(land, 6.0, true)     a big one of hard blood

const SPEED: float = 19.0
const _GROUP: String = "rain_streaks"
const _SHADER: Shader = preload("res://schools/blood/blood_rain/look/rain.gdshader")
## With more than this many, the oldest make room.
const _MOST: int = 700

var _next: int = 0
var _now: float = 0.0


static func of(source: Node) -> RainStreaks:
	var found: RainStreaks = source.get_tree().get_first_node_in_group(_GROUP) as RainStreaks
	if found == null:
		found = RainStreaks.new()
		Level.of(source).add_child(found)
	return found


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	top_level = true
	global_transform = Transform3D.IDENTITY
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	material_override = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = _MOST
	for n in _MOST:
		multimesh.set_instance_custom_data(n, Color(-100.0, 0.0, 0.0, 0.0))


func _process(delta: float) -> void:
	_now += delta
	(material_override as ShaderMaterial).set_shader_parameter("now", _now)


## Returns the seconds until it lands.
func fall(land: Vector3, height: float, is_hard: bool = false) -> float:
	var speed: float = SPEED * (1.5 if is_hard else randf_range(0.85, 1.2))
	var length: float = 2.6 if is_hard else randf_range(0.5, 2.8)
	# Most are fine, a few are heavy.
	var thick: float = 0.05 if is_hard else lerpf(0.011, 0.026, randf() ** 2.0)
	var splash: float = 0.6 if is_hard else thick * randf_range(8.0, 15.0)
	multimesh.set_instance_transform(_next, Transform3D(Basis(Vector3(height, speed, length), Vector3(thick, splash, float(is_hard)), Vector3.ZERO), land))
	multimesh.set_instance_custom_data(_next, Color(_now, randf(), 0.0, 0.0))
	_next = (_next + 1) % _MOST
	return height / speed
