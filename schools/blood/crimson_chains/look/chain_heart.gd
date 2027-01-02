class_name ChainHeart
extends MultiMeshInstance3D
## Heartstring: the heart that beats over an enemy on a Crimson Chain. Splinters that
## stand out to all sides, around nothing. It beats each time the chains cut. Visual only.

const _SPLINTERS: int = 10
const _SIZE: float = 0.3
const _BEAT: float = 0.22
const _GROW_TIME: float = 0.12


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = BloodSpearLook.get_crystal()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = BloodCrystal.get_spike(1)
	multimesh.instance_count = _SPLINTERS
	for n in _SPLINTERS:
		var high: float = 1.0 - 2.0 * (n + 0.5) / _SPLINTERS
		var flat: float = sqrt(1.0 - high * high)
		var out: Vector3 = Vector3(cos(n * 2.4) * flat, high, sin(n * 2.4) * flat)
		var side: Vector3 = out.cross(Vector3.UP).normalized()
		var long: float = 1.3 if n % 3 == 0 else 0.85
		multimesh.set_instance_transform(n, Transform3D(Basis(side * 2.6, out * long, side.cross(out) * 2.6), Vector3.ZERO))


func _ready() -> void:
	set_instance_shader_parameter("heat", 0.8)


## `age` is how long it has hung there, `gap` the time from beat to beat.
func beat(age: float, gap: float) -> void:
	var swell: float = 1.0 + _BEAT * maxf(sin(age * TAU / gap), 0.0) ** 3.0
	rotation.y = age * 1.4
	scale = Vector3.ONE * maxf(_SIZE * swell * smoothstep(0.0, _GROW_TIME, age), 0.001)
