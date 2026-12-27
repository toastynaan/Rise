class_name ThornGate
extends WorldGate
## A wall of thorns across a gap. Fire burns it away.

const _VINES: int = 16
const _SIZE: Vector3 = Vector3(6.0, 4.5, 1.5)
const _BURN_SECONDS: float = 1.6

var _vines: Array[MeshInstance3D] = []


func _build() -> void:
	add_block(_SIZE)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.10, 0.045, 0.05)
	material.roughness = 0.9
	for n in _VINES:
		var vine: TorusMesh = TorusMesh.new()
		vine.inner_radius = 0.9 + 0.35 * absf(sin(n * 1.3))
		vine.outer_radius = vine.inner_radius + 0.22
		vine.rings = 9
		vine.ring_segments = 4
		var at: Vector3 = Vector3(lerpf(-2.7, 2.7, float(n) / (_VINES - 1)), 1.0 + 1.6 * absf(sin(n * 2.7)), 0.3 * sin(n * 1.9))
		_vines.append(add_part(vine, at, material, Vector3(PI * 0.5 + 0.7 * sin(n), n * 1.1, 0.0)))


func _open() -> void:
	Sfx.play(&"spell")
	for vine in _vines:
		vine.material_override = ForestLook.make_glow(Color(1.0, 0.36, 0.08), 3.0)
		FireFx.embers(self, vine.global_position)
		var tween: Tween = create_tween()
		tween.tween_property(vine, "scale", Vector3.ONE * 0.02, _BURN_SECONDS * randf_range(0.6, 1.0))
		tween.tween_callback(vine.hide)
