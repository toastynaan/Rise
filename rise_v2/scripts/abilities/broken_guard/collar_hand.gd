class_name CollarHand
extends Node3D
## One open hand of Collar Hands (Spirit Fists with Broken Guard). It flies at
## one Branded enemy, hits it, closes on it and drags it to within reach of the
## player's punches. A heavy enemy or a boss is only hit.
##
## Made in code: set the values below, add it to the level, call launch().

const _SPEED: float = 25.0
const _PULL: float = 17.0
const _SIZE: float = 1.2
const _HOLD: float = 1.5
const _LONGEST: float = 1.6
const _LIFT: float = 0.35
const _HEIGHT: float = 1.1
const _FADE: float = 0.15

var player: PlayerController
var foe: Foe
var hit: HitInfo
var is_heavy: bool = false
var stops_attacks: bool = false
## Where it lets go: so far to the side of the middle, for the one of three.
var aside: float = 0.0

var _time: float = 0.0
var _has_hold: bool = false
var _hand: MeshInstance3D
var _arm: MeshInstance3D
var _look: ShaderMaterial
var _horde: HordeSim


func launch(from: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	global_position = from
	_look = AegisLook.ghost(0.25)
	_hand = SoulLook.show(KiLook.palm(), _look)
	_arm = SoulLook.show(KiLook.arm(), _look)
	add_child(_hand)
	add_child(_arm)
	_show(foe.get_position() - from)


func _physics_process(delta: float) -> void:
	_time += delta
	if not foe.is_alive() or _time > _LONGEST:
		_leave()
		return
	var goal: Vector3 = foe.get_position() + Vector3.UP * _HEIGHT
	if _has_hold:
		_drag()
		return
	var offset: Vector3 = goal - global_position
	if offset.length() > _SPEED * delta + 0.3:
		global_position += offset.normalized() * _SPEED * delta
		_show(offset)
		return
	global_position = goal
	_grab(RiftSpots.flat(offset).normalized())


func _grab(way: Vector3) -> void:
	var boss: BigEnemy = foe.get_boss()
	if stops_attacks and boss != null:
		boss.interrupt()
	if is_heavy:
		KiRules.find(self).open_blow(hit, player.global_position, way)
	foe.strike(hit, way)
	Sfx.play(&"grasp", -8.0)
	var index: int = foe.get_index()
	if index == -1 or _horde.is_agent_heavy(index):
		_leave()
		return
	_has_hold = true
	_time = 0.0


func _drag() -> void:
	var index: int = foe.get_index()
	var facing: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position).normalized()
	var goal: Vector3 = player.global_position + facing * _HOLD + facing.cross(Vector3.UP) * aside
	if RiftSpots.flat_distance(foe.get_position(), goal) < 0.35:
		_horde.bodies.set_on_floor(index)
		_horde.bodies.refresh(index)
		KiFx.ring(self, foe.get_position(), 0.9)
		_leave()
		return
	_horde.bodies.carry(index, goal + Vector3.UP * _LIFT, _PULL)
	global_position = foe.get_position() + Vector3.UP * _HEIGHT
	_show(facing)


func _show(way: Vector3) -> void:
	var shoulder: Vector3 = player.global_position + Vector3.UP * 1.2
	_hand.global_transform = SoulLook.aim(global_position, way, Vector3.ONE * _SIZE)
	if not _has_hold:
		# Fingers first until it closes.
		_hand.global_basis = _hand.global_basis * Basis(Vector3.RIGHT, -0.9)
	var length: float = shoulder.distance_to(global_position)
	_arm.visible = length > 0.4
	if _arm.visible:
		_arm.global_transform = SoulLook.aim(shoulder, global_position - shoulder, Vector3(0.9, 0.9, length))


func _leave() -> void:
	set_physics_process(false)
	var tween: Tween = create_tween()
	tween.tween_property(_look, "shader_parameter/single_strength", 0.0, _FADE).from(1.0)
	tween.tween_callback(queue_free)
