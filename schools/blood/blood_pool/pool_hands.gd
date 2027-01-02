class_name PoolHands
extends Node3D
## Red Hands: hands of blood that pull enemies near the edge into a Blood Pool.
##
## A child of the BloodPoolZone, which adds it. The arms are drawn by PoolLook.

const _REACH: float = 2.8
const _GAP: float = 0.35
const _AT_ONCE: int = 5
const _SPEED: float = 13.0

var _wait: float = 0.0
var _zone: BloodPoolZone
var _horde: HordeSim


func _ready() -> void:
	_zone = get_parent() as BloodPoolZone
	_horde = HordeSim.find(self)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and _zone.is_open():
		_wait = _GAP
		_reach_out()


func _reach_out() -> void:
	var agents: HordeAgents = _horde.agents
	var caught: int = 0
	for index in _horde.query_circle(global_position, _zone.radius + _REACH):
		var gap: Vector3 = (global_position - agents.positions[index]).slide(Vector3.UP)
		if gap.length() <= _zone.radius * 0.9:
			continue
		var speed: float = _SPEED * _horde.enemy_types[agents.type_ids[index]].knockback_scale
		agents.knock_x[index] = gap.normalized().x * speed
		agents.knock_z[index] = gap.normalized().z * speed
		var edge: Vector3 = global_position - gap.normalized() * _zone.radius * 0.85
		BloodFx.tendril(self, agents.positions[index] + Vector3.UP * 0.9, edge + Vector3.UP * 0.1, 0.16)
		caught += 1
		if caught >= _AT_ONCE:
			return
