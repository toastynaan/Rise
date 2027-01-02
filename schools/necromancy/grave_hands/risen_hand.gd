class_name RisenHand
extends Node3D
## One black hand that bursts out of the ground, closes around an enemy, holds it and
## sinks back. It does no damage itself: it calls `on_grab` when the fingers close and
## `on_release` when they let go, both with the enemy.
##
## Made in code by grave_hands.gd: set the values, add it to the level, then place it on
## the ground.

const _RISE: float = 0.11
const _CLOSE: float = 0.09
const _SINK: float = 0.24
## How deep it starts, for size 1, and how far behind its enemy it stands.
const _DEEP: float = -1.35
const _BEHIND: float = 0.34
## How far the fingers are bent: before they close, around a body, and as a fist.
const _OPEN: float = -0.75
const _CLOSED: float = 0.55
const _FIST: float = 1.0
## Before it lets go it squeezes for this long.
const _SQUEEZE: float = 0.14

## Whom it grabs. Null for a hand that grabs at nobody.
var foe: Foe
var delay: float = 0.0
var hold: float = 0.9
var size: float = 1.7
## Which way its fingers point, as an angle around the y axis.
var turn: float = 0.0
var on_grab: Callable
var on_release: Callable

var _age: float = 0.0
var _look: MeshInstance3D
var _has_come: bool = false
var _has_grabbed: bool = false
var _has_let_go: bool = false


func _ready() -> void:
	_age = -delay
	rotation.y = turn
	_look = BoneProps.make(&"grave_hand", size)
	_look.rotation = Vector3(randf_range(-0.12, 0.06), 0.0, randf_range(-0.14, 0.14))
	_look.set_instance_shader_parameter("heat", 0.16)
	_look.visible = false
	add_child(_look)
	_place(0.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < 0.0:
		return
	if not _has_come:
		_come()
	var closed_at: float = _RISE + _CLOSE
	if foe != null and foe.is_alive() and not _has_let_go:
		global_position = foe.get_position()
	if not _has_grabbed and _age >= closed_at:
		_has_grabbed = true
		if on_grab.is_valid():
			on_grab.call(foe)
	if not _has_let_go and _age >= closed_at + hold:
		_has_let_go = true
		if on_release.is_valid():
			on_release.call(foe)
	_move(closed_at)
	if _age > closed_at + hold + _SINK:
		queue_free()


func _come() -> void:
	_has_come = true
	_look.visible = true
	NecroFx.rise(self, global_position, 0.55 * size)
	var army: ArmySim = ArmySim.find(self)
	if army != null:
		army.bones.dirt(global_position, 2, 3.0 * sqrt(size), 0.3 * size)


func _move(closed_at: float) -> void:
	var sunk: float = clampf((_age - closed_at - hold) / _SINK, 0.0, 1.0)
	# It comes out a little too far and settles.
	var risen: float = ease(clampf(_age / _RISE, 0.0, 1.0), 0.4)
	risen += 0.10 * sin(clampf((_age - _RISE) / 0.16, 0.0, 1.0) * PI)
	_place(risen * (1.0 - sunk * sunk))
	var grip: float = lerpf(_OPEN, _CLOSED, clampf((_age - _RISE) / _CLOSE, 0.0, 1.0))
	grip = lerpf(grip, _FIST, clampf((_age - closed_at - hold + _SQUEEZE) / _SQUEEZE, 0.0, 1.0))
	if _has_grabbed and not _has_let_go:
		# It strains against whoever wants to get away.
		grip += sin(_age * 34.0) * 0.05
	_look.set_instance_shader_parameter("grip", grip)


func _place(risen: float) -> void:
	_look.position = Vector3(0.0, _DEEP * size * (1.0 - risen), _BEHIND * size)
