class_name MoveMoments
extends RefCounted
## Knows when each move would help the player right now. SlideTip asks, to
## teach a move at the moment it is useful.
##
## Each function answers for one move. A new move needs a new function here
## and a line in SlideTip.

## Steeper than this counts as a slope. 1 is flat ground.
const _STEEP: float = 0.965
const _LEVEL: float = 0.985
## At least this share of the running speed is running.
const _RUNNING: float = 0.9
## Faster than running by this much is fast, in m/s.
const _FAST: float = 3.0
const _FALLING: float = -2.0
const _WORLD_LAYER: int = 1
## Nobody this close and nothing ahead: open ground, in meters.
const _ALONE: float = 6.0
const _AHEAD: float = 9.0

var _player: PlayerController
var _walk: PlayerWalk
var _air: AirMoves


func _init(player: PlayerController) -> void:
	_player = player
	_walk = player.get_node("Walk") as PlayerWalk
	_air = player.get_node("Tech/AirMoves") as AirMoves


## Standing on a slope.
func can_slide() -> bool:
	return _player.is_on_floor() and _player.get_floor_normal().y < _STEEP


## In a slide with speed worth keeping.
func can_slide_hop() -> bool:
	return _player.slide.is_sliding and _player.is_on_floor() and _is_fast()


## Coming down after a slide, with speed left.
func can_land_clean() -> bool:
	return _player.slide.is_coasting() and _is_falling() and _is_fast()


## Falling with a head right below.
func can_head_hop() -> bool:
	return _is_falling() and _air.has_head()


## Flying at running speed or faster with a trunk or a wall in reach.
func can_kick_off() -> bool:
	return _player.get_horizontal_speed() > _walk.run_speed * _RUNNING and _air.has_wall()


## Running over open ground with a dash to spend.
func can_dash_slide() -> bool:
	if not _player.is_on_floor() or _player.slide.is_sliding or _player.get_floor_normal().y < _LEVEL:
		return false
	if _player.get_horizontal_speed() < _walk.run_speed * _RUNNING or not _has_dash():
		return false
	var horde: HordeSim = HordeSim.find(_player)
	if horde != null and not horde.query_circle(_player.global_position, _ALONE).is_empty():
		return false
	return not _is_solid(_player.velocity.slide(Vector3.UP).normalized() * _AHEAD)


func _is_fast() -> bool:
	return _player.get_horizontal_speed() > _walk.run_speed + _FAST


func _is_falling() -> bool:
	return not _player.is_on_floor() and _player.velocity.y < _FALLING


func _has_dash() -> bool:
	var skill: ManualSkill = _player.skills.get_skill(SkillSlots.Slot.MOVEMENT)
	return skill != null and skill.definition.id == &"dash" and skill.is_ready()


## True if a trunk or a wall stands in this direction, at chest height.
func _is_solid(reach: Vector3) -> bool:
	var chest: Vector3 = _player.global_position + Vector3.UP
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(chest, chest + reach, _WORLD_LAYER | ForestTrees.LAYER)
	var hit: Dictionary = _player.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and absf(hit["normal"].y) < 0.5
