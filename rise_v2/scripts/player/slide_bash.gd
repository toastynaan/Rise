class_name SlideBash
extends Node
## What a fast slide does to whatever is in the way. Small enemies are knocked
## aside, trees and weak walls break. Each one costs speed.
##
## Add to player_tech.tscn as a child of Tech, named "Bash". PlayerSlide calls
## it. The speeds it takes are in MovementFeel.

const _SOURCE: StringName = &"slide"
const _REACH: float = 1.25
## Enemies this far above or below the player are left alone, in meters.
const _HEIGHT_REACH: float = 1.4
const _DAMAGE: float = 4.0
const _DAMAGE_PER_SPEED: float = 0.4
const _LIFT: float = 0.4
## The share of the speed that is left after one enemy, and after a tree.
const _KEEP_LIGHT: float = 0.985
const _KEEP_HEAVY: float = 0.85
const _KEEP_BREAK: float = 0.7
const _SHAKE: float = 0.35

var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _slide: PlayerSlide = _player.get_node("Slide")
@onready var _crowd: PlayerCrowdPush = _player.get_node("CrowdPush")


## While this is on, the crowd neither pushes nor slows the player.
func slip_through_crowd(is_fast: bool) -> void:
	if is_fast:
		_crowd.ignored_by[_SOURCE] = true
	else:
		_crowd.ignored_by.erase(_SOURCE)


## Knocks small enemies out of the way. Heavy ones cost more speed.
func hit_crowd() -> void:
	var speed: float = _slide.get_speed()
	if speed < _feel.bash_speed or Engine.get_physics_frames() % 2 == 1:
		return
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var way: Vector3 = _slide.get_flat_velocity().normalized()
	var place: Vector3 = _player.global_position
	for index in horde.query_circle(place + way * 0.6, _REACH):
		var gap: Vector3 = horde.get_agent_position(index) - place
		if absf(gap.y) > _HEIGHT_REACH:
			continue
		if horde.is_agent_heavy(index):
			_slide.keep(_KEEP_HEAVY)
		else:
			_slide.keep(_KEEP_LIGHT)
		horde.damage_agent(index, _make_hit(speed), (gap.slide(Vector3.UP).normalized() + way * 0.8).normalized())


## Slides through a tree or a weak wall. False if it holds.
func break_through() -> bool:
	var speed: float = _slide.get_speed()
	if speed < _feel.break_speed:
		return false
	var way: Vector3 = _slide.get_flat_velocity().normalized()
	if Destruction.blast(get_tree(), _player.global_position + way * 0.5 + Vector3.UP * 0.6, 1.0, speed) == 0:
		return false
	_slide.keep(_KEEP_BREAK)
	GameEvents.camera_shake_requested.emit(_SHAKE)
	return true


## The blow for each enemy, at this speed in m/s.
func _make_hit(speed: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.BLUNT
	hit.damage = _DAMAGE + speed * _DAMAGE_PER_SPEED
	hit.force = speed
	hit.lift = _LIFT
	hit.is_secondary = true
	hit.source = _SOURCE
	return hit
