class_name PoolTwitch
extends Node3D
## Twitching Pool, what Blood Pool becomes with Live Blood. Each time
## lightning strikes in the pool, everything in it jerks toward the middle.
## The pool also counts as spilled blood, so it carries strikes.
##
## A child of the BloodPoolZone, which adds it.

const _REST: float = 0.4
const _MOST: int = 40
const _DRAWN: int = 9
const _LEAST_SPEED: float = 4.0
const _MOST_SPEED: float = 12.0
const _WET_GAP: float = 2.0
const _JOLT_TICKS: int = 16

## Counted for tests.
var jerk_count: int = 0

var _zone: BloodPoolZone
var _horde: HordeSim
var _is_struck: bool = false
var _rest: float = 0.0
var _wet_wait: float = 0.0


func _ready() -> void:
	_zone = get_parent() as BloodPoolZone
	_horde = HordeSim.find(self)
	_horde.status.shock.struck.connect(func(place: Vector3, _hit: HitInfo) -> void: _note(place))
	_horde.status.shock.landed.connect(_note)


func _note(place: Vector3) -> void:
	_is_struck = _is_struck or (place - global_position).slide(Vector3.UP).length() <= _zone.radius


func _physics_process(delta: float) -> void:
	_rest -= delta
	_wet_wait -= delta
	if _wet_wait <= 0.0 and _zone.radius > 0.5:
		_wet_wait = _WET_GAP
		SpilledBlood.of(self).spill(global_position, _zone.radius * 0.9)
	if _is_struck and _rest <= 0.0:
		_rest = _REST
		_jerk()
	_is_struck = false


func _jerk() -> void:
	jerk_count += 1
	var agents: HordeAgents = _horde.agents
	var done: int = 0
	for index in _horde.query_circle(global_position, _zone.radius + 0.3):
		if done >= _MOST:
			break
		done += 1
		var inward: Vector3 = (global_position - agents.positions[index]).slide(Vector3.UP)
		var speed: float = clampf(inward.length() * 5.0, _LEAST_SPEED, _MOST_SPEED) * _horde.enemy_types[agents.type_ids[index]].knockback_scale
		agents.knock_x[index] = inward.normalized().x * speed
		agents.knock_z[index] = inward.normalized().z * speed
		_horde.status.shock.jolt(index, _JOLT_TICKS)
	for n in _DRAWN:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _DRAWN + randf_range(-0.3, 0.3)) * _zone.radius
		LightningBolts.draw(self, global_position + out + Vector3.UP * 0.2, global_position + out * 0.12 + Vector3.UP * 0.25, 0.36, 0.28, 0.7, BloodCurrent.TINT)
	BloodFx.ring(self, global_position, _zone.radius * 0.8)
	LightningFx.flash(self, global_position, _zone.radius + 3.0, 0.7)
	Sfx.play(&"bolt", -8.0)
