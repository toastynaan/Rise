extends TraitRule
## Red Haze (Bloodrager, Common). The less health the player has, the faster
## they attack. A red haze rises from them as it grows.

## Attack speed with no health left, as a share on top.
const _MOST: float = 0.7
const _BETTER_MOST: float = 1.1
const _WISPS: int = 26

var _haze: GPUParticles3D


func _ready() -> void:
	_haze = _make_haze()
	player.add_child(_haze)


func _exit_tree() -> void:
	super()
	_haze.queue_free()
	player.stats.set_haste(&"red_haze", 0.0)


func _step(_delta: float) -> void:
	var missing: float = 1.0 - player.health.get_ratio()
	player.stats.set_haste(&"red_haze", grade(_MOST, _BETTER_MOST) * missing)
	_haze.emitting = missing > 0.1
	_haze.amount_ratio = clampf(missing, 0.05, 1.0)


func _make_haze() -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.45
	process.direction = Vector3.UP
	process.spread = 18.0
	process.initial_velocity_min = 0.7
	process.initial_velocity_max = 1.9
	process.gravity = Vector3(0.0, 0.8, 0.0)
	process.scale_min = 0.02
	process.scale_max = 0.05
	var haze: GPUParticles3D = GPUParticles3D.new()
	haze.process_material = process
	haze.draw_pass_1 = BloodLook.get_drop()
	haze.material_override = BloodLook.liquid(0.0, 0.0, 2.2)
	haze.amount = _WISPS
	haze.lifetime = 0.9
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haze.position.y = 0.9
	return haze
