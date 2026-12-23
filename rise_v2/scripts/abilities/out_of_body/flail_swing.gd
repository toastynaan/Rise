class_name FlailSwing
extends Node3D
## One swing of the Soul Flail: a gripped soul goes round its own body, and
## throws whoever it strikes outward. The body itself is not struck. Set the
## values and add it to the level.

const _SPIN_UP: float = 0.45
const _TURN: float = 8.5
const _REACH: float = 1.0
const _STRIKE_TICKS: int = 2
## Ticks before the soul can strike the same enemy again.
const _AGAIN: int = 34
const _CHAIN_WIDTH: float = 0.24
const _HEIGHT: float = 1.3

var soul: LooseSoul
var hit: HitInfo
var cord: float = 4.0
var seconds: float = 3.0
## Blows struck. For tests.
var strikes: int = 0

var _angle: float = 0.0
var _age: float = 0.0
var _tick: int = 0
var _struck: Dictionary = {}
var _last: Vector3


func _ready() -> void:
	_angle = atan2(soul.way.x, soul.way.z)
	_last = soul.place


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	if not soul.foe.is_alive() or _age >= seconds or soul.leg == LooseSoul.Leg.HOME:
		queue_free()
		return
	var share: float = minf(_age / _SPIN_UP, 1.0)
	_angle += _TURN * (0.35 + 0.65 * share) * delta
	var center: Vector3 = soul.foe.get_position()
	var arm: Vector3 = Vector3(sin(_angle), 0.0, cos(_angle))
	soul.way = arm
	soul.hold(center + arm * cord * share)
	soul.held_time = 0.0
	SoulThreads.of(self).draw(get_instance_id(), center + Vector3.UP * _HEIGHT * soul.size, soul.place + Vector3.UP * _HEIGHT * soul.size, _CHAIN_WIDTH, true)
	if _tick % _STRIKE_TICKS == 0:
		_strike(center)
	if _tick % 22 == 0:
		SoulFx.sweep(self, center, arm, cord + _REACH, PI * 0.8, 0.3)
		Sfx.play(&"dash", -9.0)


func _strike(center: Vector3) -> void:
	for key: int in _struck.keys():
		if _tick - int(_struck[key]) > _AGAIN:
			_struck.erase(key)
	var skip: Dictionary = _struck.duplicate()
	skip[soul.foe.get_key()] = true
	# From the body to a little past the soul, so that the cord cuts too.
	var tip: Vector3 = soul.place + soul.way * _REACH
	for foe in LightningTargets.along(self, center.lerp(tip, 0.35), tip, _REACH, skip):
		_struck[foe.get_key()] = _tick
		strikes += 1
		foe.strike(hit, RiftSpots.flat(foe.get_position() - center).normalized())
