class_name RisenSpear
extends Node3D
## A spear of bone that shoots up out of the ground under one enemy, stands there for a
## moment and breaks. From Below, the Legendary form of Bone Spear.
##
##   RisenSpear.call_up(self, foe, hit)

const _SIZE: float = 1.35
const _WAIT: float = 0.16
const _RISE: float = 0.08
const _STAND: float = 0.45
## How deep it begins, and how high its middle ends, in meters.
const _DEEP: float = -1.4
const _HIGH: float = 0.62

var _foe: Foe
var _hit: HitInfo
var _look: MeshInstance3D
var _age: float = 0.0
var _has_struck: bool = false


static func call_up(source: Node, foe: Foe, hit: HitInfo) -> void:
	var spear: RisenSpear = RisenSpear.new()
	spear._foe = foe
	spear._hit = hit
	Level.of(source).add_child(spear)
	spear.global_position = foe.get_position()


func _ready() -> void:
	_look = BoneProps.make(&"bone_spear", _SIZE)
	_look.rotation = Vector3(PI * 0.5 + randf_range(-0.2, 0.2), randf() * TAU, 0.0)
	_look.position.y = _DEEP
	_look.set_instance_shader_parameter("heat", 0.3)
	_look.visible = false
	add_child(_look)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _WAIT:
		if _foe.is_alive():
			global_position = _foe.get_position()
		return
	_look.visible = true
	_look.position.y = lerpf(_DEEP, _HIGH, minf((_age - _WAIT) / _RISE, 1.0))
	if not _has_struck:
		_has_struck = true
		_foe.strike(_hit, Vector3.ZERO)
		NecroFx.rise(self, global_position, 1.0)
		_throw_earth()
		Sfx.play(&"grave_burst", -12.0)
	elif _age > _WAIT + _STAND:
		NecroFx.bones(self, global_position + Vector3.UP, 4, Vector3.UP * 2.0, 0.6)
		queue_free()


func _throw_earth() -> void:
	var army: ArmySim = ArmySim.find(self)
	if army != null:
		army.bones.dirt(global_position, 5, 3.5, 0.3)
