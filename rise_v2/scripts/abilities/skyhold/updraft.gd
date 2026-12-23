class_name Updraft
extends Node3D
## Updraft: a Kinetic Explosion that throws the crowd straight up. The light
## ones hang over the player for a moment, Shocked, and strike whoever runs
## into the gap. Then they drop.
##
##   Updraft.raise(self, player, center, radius, 1.5, damage, source)

const MOST: int = 15
const _SPEED: float = 16.0
const _LOW: float = 4.6
const _HIGH: float = 5.8
const _RING: float = 2.4
## A little away from the camera, so nobody hangs in front of it.
const _AHEAD: float = 1.6
const _FOLLOW: float = 5.0

var _player: PlayerController
var _offset: Vector3
var _bodies: LiftedBodies
var _time_left: float
var _damage: float
var _source: StringName


## Returns how many went up.
static func raise(source: Node, player: PlayerController, center: Vector3, radius: float, seconds: float, damage: float, cause: StringName) -> int:
	var updraft: Updraft = Updraft.new()
	Level.of(source).add_child(updraft)
	updraft.global_position = center
	updraft._player = player
	updraft._offset = center - player.global_position
	updraft._bodies = LiftedBodies.new(updraft)
	updraft._time_left = seconds
	updraft._damage = damage
	updraft._source = cause
	var count: int = updraft._bodies.take(center, radius, MOST)
	if count == 0:
		updraft.queue_free()
	return count


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0 or not is_instance_valid(_player):
		_bodies.drop(_damage, _source)
		Sfx.play(&"grasp", -4.0)
		queue_free()
		return
	var goal: Vector3 = _player.global_position + _offset + SkillAim.get_flat_direction(_player) * _AHEAD
	global_position = global_position.lerp(goal, minf(_FOLLOW * delta, 1.0))
	_bodies.carry(_find_slot, _SPEED)


func _find_slot(n: int, total: int) -> Vector3:
	var angle: float = n * 2.4 + _time_left * 0.8
	var out: float = _RING * sqrt((n + 0.5) / total)
	return global_position + Vector3(cos(angle) * out, lerpf(_LOW, _HIGH, fmod(n * 0.37, 1.0)), sin(angle) * out)
