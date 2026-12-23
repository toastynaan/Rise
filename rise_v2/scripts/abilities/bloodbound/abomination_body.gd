class_name AbominationBody
extends Node3D
## What is sewn onto the Abomination: more arms, heads and backs of the same
## mannequin that ArmyRenderer already draws for it. It starts with a few,
## and gains one after the other as it grows.
##
## Made by the Abomination ability. Blood that is drawn to it flies to this
## node. Visual only.

## Each piece: the body part, where its joint sits on a body of size 1, how
## it is turned (degrees) and its size. In the order they are gained.
const _SEWN: Array[Dictionary] = [
	{"part": MannequinSpec.Part.CHEST, "at": Vector3(0.05, 1.34, 0.17), "turn": Vector3(38.0, 14.0, 9.0), "size": 1.05},
	{"part": MannequinSpec.Part.ARM_RIGHT, "at": Vector3(0.26, 1.52, 0.2), "turn": Vector3(-58.0, 0.0, 52.0), "size": 1.15},
	{"part": MannequinSpec.Part.HEAD, "at": Vector3(-0.23, 1.5, 0.02), "turn": Vector3(6.0, 18.0, 34.0), "size": 0.95},
	{"part": MannequinSpec.Part.ARM_LEFT, "at": Vector3(-0.27, 1.38, 0.22), "turn": Vector3(-74.0, 0.0, -44.0), "size": 1.1},
	{"part": MannequinSpec.Part.CHEST, "at": Vector3(-0.1, 0.98, -0.08), "turn": Vector3(-16.0, -20.0, -14.0), "size": 0.9},
	{"part": MannequinSpec.Part.ARM_RIGHT, "at": Vector3(0.2, 1.12, -0.12), "turn": Vector3(70.0, 0.0, 26.0), "size": 0.85},
	{"part": MannequinSpec.Part.HEAD, "at": Vector3(0.25, 1.46, 0.08), "turn": Vector3(-4.0, -26.0, -42.0), "size": 0.9},
	{"part": MannequinSpec.Part.ARM_LEFT, "at": Vector3(-0.12, 1.55, 0.3), "turn": Vector3(-128.0, 0.0, -18.0), "size": 1.2},
	{"part": MannequinSpec.Part.ARM_RIGHT, "at": Vector3(0.1, 1.5, 0.32), "turn": Vector3(-112.0, 0.0, 30.0), "size": 1.2},
]
## The middle of a chest, neck or shoulder, around which a piece turns.
const _JOINTS: Dictionary = {
	MannequinSpec.Part.CHEST: Vector3(0.0, 1.27, 0.0),
	MannequinSpec.Part.HEAD: Vector3(0.0, 1.52, 0.0),
	MannequinSpec.Part.ARM_LEFT: Vector3(-0.31, 1.45, 0.0),
	MannequinSpec.Part.ARM_RIGHT: Vector3(0.31, 1.45, 0.0),
}
const _FIRST_PIECES: int = 3
const _PER_PART: int = 4
const _SEW_TIME: float = 0.35
const _SWAY: float = 0.22
## How far the arms are flung down with a blow, in radians.
const _BLOW_SWING: float = 1.1
const _BURIED: float = 2.05

var summon: Summon

var _batches: Dictionary = {}
var _written: Dictionary = {}
## How far each piece has grown in, from 0 to 1.
var _sewn: PackedFloat32Array = PackedFloat32Array()
var _first_size: float = 1.0
var _age: float = 0.0
var _light: OmniLight3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_first_size = preload("res://resources/summons/abomination.tres").body_scale
	_sewn.resize(_SEWN.size())
	for part: int in _JOINTS:
		var parts: Array[int] = [part]
		_batches[part] = PooledBatch.add_to(self, MannequinMesh.build(parts), ArmyRenderer.make_material(SummonLooks.Look.ABOMINATION), _PER_PART, true)
	for child in get_children():
		(child as Node3D).top_level = true
	_light = OmniLight3D.new()
	_light.light_color = BloodLook.LIGHT
	_light.light_energy = 0.25
	add_child(_light)
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	var place: Vector3 = summon.previous_position.lerp(summon.position, Engine.get_physics_interpolation_fraction())
	place.y -= summon.get_depth() * _BURIED * summon.size
	global_position = place
	_light.position = Vector3.UP * 1.3 * summon.size
	_light.omni_range = 2.6 * summon.size
	var body: Transform3D = Transform3D(Basis(Vector3.UP, summon.yaw).scaled(Vector3.ONE * summon.size), place)
	var growth: float = summon.size / _first_size
	var wanted: int = _FIRST_PIECES + int((growth - 1.0) * (_SEWN.size() - _FIRST_PIECES) + 0.01)
	var flash: float = clampf(summon.flash_left / MannequinSpec.FLASH_TIME, 0.0, 1.0)
	for part: int in _batches:
		_written[part] = 0
	for n in _SEWN.size():
		_sewn[n] = move_toward(_sewn[n], 1.0 if n < wanted else 0.0, delta / _SEW_TIME)
		if _sewn[n] > 0.0:
			_write(n, body, flash)
	for part: int in _batches:
		(_batches[part] as MultiMesh).visible_instance_count = _written[part]


func _write(n: int, body: Transform3D, flash: float) -> void:
	var piece: Dictionary = _SEWN[n]
	var part: int = piece["part"]
	var slot: int = _written[part]
	_written[part] = slot + 1
	var turn: Vector3 = piece["turn"] * (PI / 180.0)
	if part == MannequinSpec.Part.ARM_LEFT or part == MannequinSpec.Part.ARM_RIGHT:
		turn.x += _SWAY * sin(_age * 3.1 + n * 2.3) + _BLOW_SWING * _get_blow()
		turn.z += _SWAY * 0.6 * sin(_age * 2.3 + n)
	elif part == MannequinSpec.Part.HEAD:
		turn.y += _SWAY * sin(_age * 1.7 + n)
	# It pops out a little too far and settles.
	var size: float = piece["size"] * (_sewn[n] + 0.25 * sin(_sewn[n] * PI))
	var joint: Transform3D = Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE * size), piece["at"])
	var batch: MultiMesh = _batches[part]
	batch.set_instance_transform(slot, body * joint * Transform3D(Basis.IDENTITY, -_JOINTS[part]))
	batch.set_instance_color(slot, summon.type.tint.srgb_to_linear())
	batch.set_instance_custom_data(slot, Color(0.0, 0.0, flash, 0.0))


## 0 at rest, 1 when a blow lands.
func _get_blow() -> float:
	if summon.strike_age < 0.0:
		return 0.0
	return sin(clampf(summon.strike_age / (summon.type.wind_up + Summon.FOLLOW_THROUGH), 0.0, 1.0) * PI)
