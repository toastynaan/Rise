class_name SpectralBlades
extends Node3D
## The swords of light that warriors hold with the Deathblade Fusion.
##
## Made by DeathbladeRule as a child of Army. One draw call for all. The
## blade follows the arm that shaders/summon.gdshader swings, so the
## numbers below match that shader.

const _SHOULDER: Vector3 = Vector3(0.31, 1.45, 0.0)
const _ARM_LENGTH: float = 0.66
const _WALK_SWING: float = 0.7
## How the blade is held against the forearm, at rest and in a strike.
const _REST_TILT: float = 0.45
const _STRIKE_TILT: float = -0.45
const _SIZE: float = 1.05
## From the hand to the sword's own middle, along the blade.
const _GRIP: float = 0.26
const _COLOR: Color = Color(0.5, 0.24, 1.0)
const _RIM: Color = Color(0.93, 0.85, 1.0)

var _army: ArmySim
var _batch: MultiMesh


func _ready() -> void:
	_army = get_parent() as ArmySim
	var sample: MeshInstance3D = SwordMesh.make_phantom()
	var material: ShaderMaterial = sample.material_override.duplicate() as ShaderMaterial
	material.set_shader_parameter("color", _COLOR)
	material.set_shader_parameter("rim_color", _RIM)
	_batch = PooledBatch.add_to(self, sample.mesh, material, ArmySim.MAX_BODIES, false)
	sample.free()


func _process(_delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var written: int = 0
	for summon in _army.summons:
		if summon.unit != ArmySim.Unit.WARRIOR or not summon.is_up() or written >= ArmySim.MAX_BODIES:
			continue
		_batch.set_instance_transform(written, _get_place(summon, fraction))
		_batch.set_instance_color(written, Color.WHITE)
		written += 1
	_batch.visible_instance_count = written


func _get_place(summon: Summon, fraction: float) -> Transform3D:
	var strike: float = 0.0
	var tilt: float = _REST_TILT
	if summon.strike_age >= 0.0:
		var share: float = clampf(summon.strike_age / (summon.type.wind_up + Summon.FOLLOW_THROUGH), 0.0, 1.0)
		strike = _get_strike_angle(share)
		tilt = lerpf(_REST_TILT, _STRIKE_TILT, smoothstep(0.5, 0.72, share))
	var arm: Basis = Basis(Vector3.RIGHT, strike - sin(summon.walk_phase) * _WALK_SWING)
	var blade: Basis = arm * Basis(Vector3.RIGHT, tilt)
	var hand: Vector3 = _SHOULDER + arm * Vector3.DOWN * _ARM_LENGTH + blade * Vector3.FORWARD * _GRIP
	var body: Transform3D = Transform3D(Basis(Vector3.UP, summon.yaw).scaled(Vector3.ONE * summon.size), summon.previous_position.lerp(summon.position, fraction))
	return body * Transform3D(blade.scaled(Vector3.ONE * _SIZE), hand)


## The same curve as strike_angle() in the shader.
func _get_strike_angle(share: float) -> float:
	var lift: float = smoothstep(0.0, 0.5, share) * 2.7
	var fall: float = smoothstep(0.55, 0.72, share) * 2.1
	return (lift - fall) * (1.0 - smoothstep(0.85, 1.0, share))
