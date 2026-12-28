class_name SlideBash
extends Node
## What a fast slide does to whatever is in the way. Small enemies are knocked
## aside, trees and weak walls break. Each one costs speed.
##
## Its blows grow with the player's level and hit damage, so that a slide is
## worth something on every floor. SchoolSlides may change each blow, and what
## it costs.
##
## Add to player_tech.tscn as a child of Tech, named "Bash". PlayerSlide calls
## it. The speeds it takes and the damage are in MovementFeel.

const _SOURCE: StringName = &"slide"
const _REACH: float = 1.25
## Enemies this far above or below the player are left alone, in meters.
const _HEIGHT_REACH: float = 1.4
## The speed that MovementFeel.bash_damage is meant for, in m/s.
const _DAMAGE_SPEED: float = 15.0
const _LIFT: float = 0.4
## The share of the speed that is left after one enemy, and after a tree.
const _KEEP_LIGHT: float = 0.985
const _KEEP_HEAVY: float = 0.85
const _KEEP_BREAK: float = 0.7
const _SHAKE: float = 0.35

## How much harder and wider the slide hits, as a share. Set by the Snowball.
var snowball: float = 0.0

var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _slide: PlayerSlide = _player.get_node("Slide")
@onready var _crowd: PlayerCrowdPush = _player.get_node("CrowdPush")
@onready var _schools: SchoolSlides = $"../SchoolSlides"


## While this is on, the crowd neither pushes nor slows the player.
func slip_through_crowd(is_fast: bool) -> void:
	if is_fast:
		_crowd.ignored_by[_SOURCE] = true
	else:
		_crowd.ignored_by.erase(_SOURCE)


## True while the player slides fast enough to knock enemies aside.
func is_fast_enough() -> bool:
	return _slide.is_sliding and _slide.get_speed() >= _feel.bash_speed


## How far from the player a slide hits, in meters.
func get_reach() -> float:
	return _REACH * _get_width()


## The damage of one blow at this speed in m/s, before what the player's stats
## add.
func get_damage(speed: float) -> float:
	var level: int = _player.experience.level
	var damage: float = _feel.bash_damage + _feel.bash_damage_per_level * level + _feel.bash_damage_growth * level * level
	return damage * speed / _DAMAGE_SPEED * (1.0 + snowball)


## Knocks small enemies out of the way. Heavy ones cost more speed.
func hit_crowd() -> void:
	if not is_fast_enough() or Engine.get_physics_frames() % 2 == 1:
		return
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var way: Vector3 = _slide.get_flat_velocity().normalized()
	var place: Vector3 = _player.global_position
	var speed: float = _slide.get_speed()
	# A wide slide touches more of them. Each one then costs less, or a
	# Snowball would only be a brake.
	var cost: float = _schools.get_enemy_cost() / _get_width()
	for index in horde.query_circle(place + way * 0.6, get_reach()):
		var gap: Vector3 = horde.get_agent_position(index) - place
		if absf(gap.y) > _HEIGHT_REACH or _schools.is_spared(index):
			continue
		if horde.is_agent_heavy(index):
			_slide.keep(pow(_KEEP_HEAVY, cost))
		else:
			_slide.keep(pow(_KEEP_LIGHT, cost))
		var hit: HitInfo = _make_hit(speed)
		_schools.change_blow(hit, index)
		horde.damage_agent(index, hit, (gap.slide(Vector3.UP).normalized() + way * 0.8).normalized())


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


## Times the normal width. It grows as every size does: see StatFormulas.
func _get_width() -> float:
	return minf(StatFormulas.get_length_scale(snowball), _feel.widest_bash)


## The blow for one enemy, at this speed in m/s.
func _make_hit(speed: float) -> HitInfo:
	var hit: HitInfo = _player.offense.make_hit(HitInfo.Kind.BLUNT, get_damage(speed), speed)
	# Might does not throw them farther. Out of the way they are struck fewer
	# times, and a slide would get weaker with it.
	hit.force = speed
	hit.lift = _LIFT
	hit.is_secondary = true
	hit.source = _SOURCE
	return hit
