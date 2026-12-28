class_name CarryBack
extends Node
## Carries the player back to dry ground in one arc, after a fall into water,
## acid or a hole. The view follows it, so they always see where they are.
##
## CarryBack.start(player, place). It is one of the `movers` of SkillSlots until
## it is over. The harm and the splash are up to the caller.

## How fast it goes, in m/s, and how long it takes at least and at most.
const _PACE: float = 11.0
const _LEAST: float = 0.3
const _MOST: float = 0.7
## The top of the arc above the straight line, in meters.
const _TOP: float = 1.3

var _player: PlayerController
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _seconds: float = 0.0
var _age: float = 0.0
var _mask: int = 0


static func start(player: PlayerController, place: Vector3) -> void:
	if is_on(player):
		return
	var back: CarryBack = CarryBack.new()
	back._player = player
	back._from = player.global_position
	back._to = place
	back._seconds = clampf(player.global_position.distance_to(place) / _PACE, _LEAST, _MOST)
	player.add_child(back)


static func is_on(player: PlayerController) -> bool:
	return player.skills.movers.any(func(mover: Node) -> bool: return mover is CarryBack)


func _ready() -> void:
	# Or a fast slide would carry them straight back in.
	_player.slide.cancel()
	_player.velocity = Vector3.ZERO
	_player.health.block_damage_for(_seconds)
	# The way back may lead through the bank.
	_mask = _player.collision_mask
	_player.collision_mask = 0
	_player.skills.movers.append(self)


func _exit_tree() -> void:
	_player.collision_mask = _mask
	_player.skills.movers.erase(self)


## SkillSlots asks these four while the player is on the way.
func adjust_velocity(_velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	_age = minf(_age + delta, _seconds)
	var share: float = _age / _seconds
	var place: Vector3 = _from.lerp(_to, share) + Vector3.UP * _TOP * 4.0 * share * (1.0 - share)
	return (place - _player.global_position) / delta


func after_move(_on_floor: bool) -> void:
	if _age < _seconds:
		return
	_player.velocity = Vector3.ZERO
	queue_free()


func blocks_jump() -> bool:
	return true


func ignores_crowd() -> bool:
	return false
