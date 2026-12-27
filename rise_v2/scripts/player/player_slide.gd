class_name PlayerSlide
extends Node
## Sliding, and the speed it leaves behind.
##
## Add as a child of Player, named "Slide".
##
## Hold the slide key to drop into a slide. It has no speed of its own, only
## what the ground gives: downhill it speeds up, uphill and on the flat it
## slows down. Going fast over the top of a hill throws the player into the
## air, and landing on another slope with the key held turns the fall into
## speed again. That is how slides are chained.
##
## After a slide the player coasts. In the air the speed stays. On their feet
## it is gone after a moment, back to running speed.
##
## At high speed the player knocks small enemies aside and breaks trees and
## weak walls. Each one costs speed.
##
## PlayerController asks is_active() every physics tick. While it is true,
## get_next_velocity() decides the whole movement.

@export_group("Slide")
@export var gravity: float = 28.0
## Lost every second to the ground, in m/s.
@export var friction: float = 2.4
## Grows with the square of the speed. It sets the top speed of a long slope.
@export var air_drag: float = 0.011
## Slower than this a slide cannot start, or ends.
@export var least_speed: float = 3.0
## A little speed for dropping into a slide at a run.
@export var first_push: float = 1.6
@export var push_pause: float = 1.6
## How fast the direction can turn, in radians a second. Less at high speed.
@export var turn_rate: float = 2.6
## Lost every second while steering against the slide, in m/s.
@export var brake: float = 9.0

@export_group("Coasting")
## Lost every second on foot, in m/s, until the player only runs.
@export var foot_loss: float = 15.0
@export var air_loss: float = 0.8

@export_group("Crashing")
## Faster than this the player knocks small enemies aside.
@export var bash_speed: float = 10.0
## Faster than this the player breaks what they slide into.
@export var break_speed: float = 13.0

const _PUSH_KEY: StringName = &"slide"
const _BASH_REACH: float = 1.25
const _BASH_DAMAGE: float = 4.0
const _KEEP_LIGHT: float = 0.985
const _KEEP_HEAVY: float = 0.85
const _KEEP_BREAK: float = 0.7
const _DUST_EVERY_TICKS: int = 5
## How far the body leans back, in radians.
const _LEAN: float = 0.95

## True while the slide key is held.
var is_held: bool = false
var is_sliding: bool = false
## True once the player has slid. See SlideTip.
var has_slid: bool = false

var _velocity: Vector3 = Vector3.ZERO
var _coasts: bool = false
var _push_wait: float = 0.0

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _walk: PlayerWalk = $"../Walk"
@onready var _jump: PlayerJump = $"../Jump"
@onready var _crowd: PlayerCrowdPush = $"../CrowdPush"
@onready var _look: Node3D = $"../VisualRoot"


func press() -> void:
	is_held = true


func release() -> void:
	is_held = false


## True while this node moves the player. `current` is the player's velocity.
func is_active(current: Vector3, on_floor: bool, delta: float) -> bool:
	_push_wait = maxf(_push_wait - delta, 0.0)
	var speed: float = _get_flat_speed(current)
	if _coasts:
		speed = _get_flat_speed(_velocity)
	if is_sliding and (not is_held or speed < least_speed):
		is_sliding = false
	elif not is_sliding and is_held and on_floor and speed >= least_speed:
		_start(current)
	if not is_sliding and speed <= _walk.run_speed:
		_coasts = false
	_crowd_slips(is_sliding and speed > bash_speed)
	return _coasts


## The whole velocity for this tick, the fall included.
func get_next_velocity(steering: Vector3, on_floor: bool, can_jump: bool, delta: float) -> Vector3:
	var normal: Vector3 = Vector3.UP
	if on_floor:
		normal = _player.get_floor_normal()
		_velocity = _velocity.slide(normal)
	if is_sliding and on_floor:
		_velocity += (Vector3.DOWN * gravity).slide(normal) * delta
		_slow_down((friction + air_drag * _velocity.length_squared()) * delta)
		_steer(steering, delta)
	elif on_floor:
		_slow_down(foot_loss * delta)
		_steer(steering, delta)
	else:
		_coast_in_air(steering, delta)

	var fall: float = _jump.get_next_vertical_speed(_velocity.y, on_floor, can_jump, delta)
	var has_jumped: bool = on_floor and fall != _velocity.y
	if has_jumped:
		# Jumping off a rising slope goes higher.
		_velocity.y = fall + maxf(_velocity.y, 0.0)
		return _velocity
	_velocity.y = fall
	if not on_floor:
		return _velocity
	# Held to the ground by gravity alone, so a sharp enough edge lets go.
	return _velocity - normal * gravity * normal.y * delta


## Call after the body has moved.
func after_move() -> void:
	if _player.is_on_wall() and not _break_through():
		var left: Vector3 = _player.velocity
		_velocity = Vector3(left.x, _velocity.y, left.z)
	if _player.is_on_ceiling():
		_velocity.y = minf(_velocity.y, 0.0)
	if is_sliding and _player.is_on_floor():
		_bash()
		if Engine.get_physics_frames() % _DUST_EVERY_TICKS == 0 and _velocity.length() > _walk.run_speed:
			DustClouds.puff(self, _player.global_position + Vector3.UP * 0.15, 0.35 + _velocity.length() * 0.02, Color(0.2, 0.17, 0.12))


## A skill has taken over the movement. The slide is over.
func cancel() -> void:
	is_sliding = false
	_coasts = false
	_crowd_slips(false)


func get_flat_velocity() -> Vector3:
	return _velocity.slide(Vector3.UP)


## The speed over the ground.
func get_speed() -> float:
	return _get_flat_speed(_velocity)


func _process(delta: float) -> void:
	var lean: float = 0.0
	if is_sliding:
		lean = _LEAN
	_look.rotation.x = lerpf(_look.rotation.x, lean, 1.0 - exp(-14.0 * delta))


func _start(current: Vector3) -> void:
	if not _coasts:
		_velocity = current
	is_sliding = true
	has_slid = true
	_coasts = true
	if _push_wait <= 0.0 and _player.is_on_floor():
		_velocity += _velocity.normalized() * first_push
		Sfx.play(&"cleave", -20.0)
	_push_wait = push_pause


## Takes `amount` off the speed. On foot it stops at running speed.
func _slow_down(amount: float) -> void:
	var speed: float = _velocity.length()
	var least: float = 0.0
	if not is_sliding:
		least = minf(speed, _walk.run_speed)
	_velocity = _velocity.limit_length(maxf(speed - amount, least))


func _steer(steering: Vector3, delta: float) -> void:
	var flat: Vector3 = _velocity.slide(Vector3.UP)
	if steering.length() < 0.1 or flat.length() < 0.1:
		return
	var angle: float = flat.signed_angle_to(steering, Vector3.UP)
	if absf(angle) > PI * 0.6:
		_velocity = _velocity.limit_length(maxf(_velocity.length() - brake * delta, 0.0))
		return
	var rate: float = turn_rate * clampf(_walk.run_speed * 1.6 / flat.length(), 0.45, 1.0)
	_velocity = _velocity.rotated(Vector3.UP, clampf(angle, -rate * delta, rate * delta))


func _coast_in_air(steering: Vector3, delta: float) -> void:
	var flat: Vector3 = _velocity.slide(Vector3.UP)
	flat = flat.limit_length(maxf(flat.length() - air_loss * delta, 0.0))
	_velocity = Vector3(flat.x, _velocity.y, flat.z)
	_steer(steering, delta)


## Knocks small enemies out of the way. Heavy ones cost more speed.
func _bash() -> void:
	var speed: float = get_speed()
	if speed < bash_speed or Engine.get_physics_frames() % 2 == 1:
		return
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var way: Vector3 = _velocity.slide(Vector3.UP).normalized()
	var place: Vector3 = _player.global_position
	for index in horde.query_circle(place + way * 0.6, _BASH_REACH):
		var gap: Vector3 = horde.get_agent_position(index) - place
		if absf(gap.y) > 1.4:
			continue
		var keep: float = _KEEP_LIGHT
		if horde.is_agent_heavy(index):
			keep = _KEEP_HEAVY
		_velocity *= keep
		horde.damage_agent(index, _make_bash(speed), (gap.slide(Vector3.UP).normalized() + way * 0.8).normalized())


func _make_bash(speed: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.BLUNT
	hit.damage = _BASH_DAMAGE + speed * 0.4
	hit.force = speed
	hit.lift = 0.4
	hit.is_secondary = true
	hit.source = _PUSH_KEY
	return hit


## Slides through a tree or a weak wall. False if it holds.
func _break_through() -> bool:
	if not is_sliding or get_speed() < break_speed:
		return false
	var way: Vector3 = _velocity.slide(Vector3.UP).normalized()
	if Destruction.blast(get_tree(), _player.global_position + way * 0.5 + Vector3.UP * 0.6, 1.0, get_speed()) == 0:
		return false
	_velocity *= _KEEP_BREAK
	GameEvents.camera_shake_requested.emit(0.35)
	return true


func _crowd_slips(is_fast: bool) -> void:
	if is_fast:
		_crowd.ignored_by[_PUSH_KEY] = true
	else:
		_crowd.ignored_by.erase(_PUSH_KEY)


func _get_flat_speed(value: Vector3) -> float:
	return Vector2(value.x, value.z).length()
