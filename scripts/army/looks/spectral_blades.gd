class_name SpectralBlades
extends Node3D
## The swords of light that warriors hold with the Deathblade Fusion.
##
## Made by DeathbladeRule as a child of Army. One draw call for all. The
## blade lies over the sword that raised_body.gdshader swings, so _get_arm() and
## _get_twist() are the same curves as get_arm() and the twist there.

const _HIP: float = 0.83
## The pose of the warrior in RaisedBodies.
const _HELD: Vector3 = Vector3(0.1, 1.85, 0.16)
const _SWING: float = 0.32
const _CROUCH: float = 0.07
const _SIZE: float = 1.05
## From the hand to the sword's own middle, along the blade.
const _GRIP: float = 0.26
const _COLOR: Color = Color("10c980")
const _RIM: Color = Color("c9ffe6")

var _army: ArmySim
var _batch: MultiMesh
var _joints: Dictionary = {}


func _ready() -> void:
	_joints = RaisedBodies.get_joints(RaisedBodies.Body.WARRIOR)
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
	if summon.strike_age >= 0.0:
		strike = clampf(summon.strike_age / (summon.type.wind_up + Summon.FOLLOW_THROUGH), 0.0, 1.0)
	var arm: Vector3 = _get_arm(strike, summon.walk_phase)
	var shoulder: Vector3 = _joints["shoulder"]
	var elbow: Vector3 = _joints["elbow"]
	var upper: Basis = Basis(Vector3.BACK, arm.z) * Basis(Vector3.RIGHT, arm.x)
	var blade: Basis = upper * Basis(Vector3.RIGHT, arm.y)
	var hand: Vector3 = shoulder + upper * (elbow - shoulder) + blade * (_joints["hand"] - elbow + Vector3.FORWARD * _GRIP)
	var twist: Basis = Basis(Vector3.UP, _get_twist(strike))
	var place: Vector3 = twist * hand
	place.z -= maxf(place.y - _HIP, 0.0) * _CROUCH * 1.4
	var body: Transform3D = Transform3D(Basis(Vector3.UP, summon.yaw).scaled(Vector3.ONE * summon.size), summon.previous_position.lerp(summon.position, fraction))
	return body * Transform3D((twist * blade).scaled(Vector3.ONE * _SIZE), place)


## x at the shoulder, y at the elbow, z out to the side.
func _get_arm(strike: float, walk: float) -> Vector3:
	var held: Vector3 = _HELD + Vector3(sin(walk) * _SWING, 0.0, 0.0)
	if strike <= 0.0:
		return held
	var up: Vector3 = held.lerp(Vector3(1.9, 1.15, 0.55), smoothstep(0.0, 0.36, strike))
	var struck: Vector3 = up.lerp(Vector3(0.75, 0.0, -0.42), smoothstep(0.38, 0.52, strike))
	return held.lerp(struck, 1.0 - smoothstep(0.8, 1.0, strike))


func _get_twist(strike: float) -> float:
	var twist: float = lerpf(-0.55 * smoothstep(0.0, 0.36, strike), 0.6, smoothstep(0.38, 0.52, strike))
	return twist * (1.0 - smoothstep(0.8, 1.0, strike))
