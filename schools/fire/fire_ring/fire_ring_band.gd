class_name FireRingBand
extends Node3D
## One ring of fire that stands around the player, turns, and goes where they
## go. Whoever touches it burns on a beat and is pushed out of it.
##
## Made in code by fire_ring.gd: set the values and call stand(). renew() keeps
## it alight. At the end it dies down, or falls outward (Colosseum).

const _BEAT: float = 0.45
const _HALF_WIDTH: float = 0.4
## Enemies this much outside the flames burn too.
const _MARGIN: float = 0.35
const _GROWS_IN: float = 0.3
const _DIES_IN: float = 0.35
## How fast it turns, in m/s at the ring.
const _TURN_SPEED: float = 5.5
## Fire Spin. Its arms turn faster than the ring, in radians a second. An arm is
## bent like a whip, so it is hit along this many short lines.
const _ARM_TURN_SPEED: float = 3.0
const _ARM_PARTS: int = 3
const _ARM_WIDTH: float = 0.9
const _ARM_BEAT: float = 0.1
const _ARM_AGAIN: float = 0.55
## Colosseum: how fast it falls outward, how far, and the gap between its rows.
const _FALL_SPEED: float = 13.0
const _FALL_REACH: float = 2.0
const _FALL_GAP: float = 1.25

var player: Node3D
var radius: float = 3.2
## The ring nearest to the player is a thick one. Those further out are thin.
var is_thin: bool = false
## 1 or -1: which way it turns.
var way: float = 1.0
var hit: HitInfo
## Fire Spin: how many arms reach out of it, how far, and what they do.
var arms: int = 0
var arm_reach: float = 0.0
var arm_hit: HitInfo
## Colosseum: what it does to those it falls on.
var fall_hit: HitInfo

var _time_left: float = 0.0
var _age: float = 0.0
var _turn: float = 0.0
var _arm_turn: float = 0.0
## The burst that opens it has just hit everyone, so it waits a beat.
var _wait: float = _BEAT
var _arm_wait: float = 0.0
var _is_falling: bool = false
var _fallen: float = 0.0
var _next_row: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _arm_cuts: CutOnce = CutOnce.new()
var _fall_cuts: CutOnce = CutOnce.new()
var _look: FlameCircle


func stand(source: Node, seconds: float) -> void:
	_time_left = seconds
	Level.of(source).add_child(self)
	global_position = player.global_position


## Keeps it alight for `seconds` more. It takes the values set since.
func renew(seconds: float) -> void:
	_time_left = maxf(_time_left, seconds)


## True while it stands and may be renewed.
func is_standing() -> bool:
	return not _is_falling and _time_left > _DIES_IN


## It is over: it falls outward, or it dies down.
func end() -> void:
	if fall_hit != null and not _is_falling and is_inside_tree():
		_is_falling = true
		_fallen = radius
		_next_row = radius
		Sfx.play(&"blast", -6.0)
		BurntGround.burn_ring(self, global_position, radius * _FALL_REACH, 0.5)
	else:
		_time_left = minf(_time_left, _DIES_IN)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cuts.again_after = _BEAT * 0.9
	_arm_cuts.again_after = _ARM_AGAIN
	_look = FlameCircle.new()
	if is_thin:
		_look.rows = 1
		_look.gap = 0.55
		_look.height = 0.8
		_look.sparks_a_second = 8.0
	add_child(_look)


func _physics_process(delta: float) -> void:
	if _is_falling:
		_fall(delta)
		return
	_age += delta
	_time_left -= delta
	if not is_instance_valid(player) or _time_left <= 0.0:
		queue_free()
		return
	if fall_hit != null and _time_left <= _DIES_IN:
		end()
		return
	global_position = player.global_position
	_turn = wrapf(_turn + way * _TURN_SPEED / maxf(radius, 1.0) * delta, 0.0, TAU)
	_arm_turn = wrapf(_arm_turn + way * _ARM_TURN_SPEED * delta, 0.0, TAU)
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BEAT
		_cuts.ring(self, global_position, maxf(radius - _HALF_WIDTH - _MARGIN, 0.0), radius + _HALF_WIDTH + _MARGIN, hit)
	_arm_wait -= delta
	if arms > 0 and _arm_wait <= 0.0:
		_arm_wait = _ARM_BEAT
		_swing_arms()


func _process(_delta: float) -> void:
	if _is_falling:
		# The ring that stood burns down while the first rows rise.
		_look.burnt = clampf((_fallen - radius) / (_FALL_SPEED * _DIES_IN), 0.0, 1.0)
		_look.visible = _look.burnt < 1.0
		_look.show_at(global_position)
		return
	if not is_instance_valid(player):
		return
	_look.radius = radius
	_look.turn = _turn
	_look.way = way
	_look.arms = arms
	_look.arm_turn = _arm_turn
	_look.arm_reach = arm_reach
	_look.lit = clampf(_age / _GROWS_IN, 0.0, 1.0)
	_look.burnt = 1.0 - clampf(_time_left / _DIES_IN, 0.0, 1.0)
	_look.show_at(player.get_global_transform_interpolated().origin)


func _swing_arms() -> void:
	for n in arms:
		var from: Vector3 = _get_arm_point(n, 0.0)
		for part in _ARM_PARTS:
			var to: Vector3 = _get_arm_point(n, (part + 1.0) / _ARM_PARTS)
			var out: Vector3 = (to - global_position).normalized()
			var onward: Vector3 = out.rotated(Vector3.DOWN, way * PI * 0.5)
			_arm_cuts.strip(self, from, to, _ARM_WIDTH, arm_hit, (onward + out * 0.4).normalized())
			from = to


## A place on arm `n`, from 0 at the ring to 1 at its tip. The shader bends
## the arms the same way.
func _get_arm_point(n: int, along: float) -> Vector3:
	var angle: float = _arm_turn + TAU * n / arms - way * FlameCircle.ARM_BEND * along
	return global_position + Vector3.RIGHT.rotated(Vector3.DOWN, angle) * lerpf(radius, arm_reach, along)


## Colosseum. The flames topple away from the player, row after row.
func _fall(delta: float) -> void:
	var before: float = _fallen
	_fallen = minf(_fallen + _FALL_SPEED * delta, radius * _FALL_REACH)
	_fall_cuts.ring(self, global_position, maxf(before - _MARGIN, 0.0), _fallen + _MARGIN, fall_hit)
	while _next_row <= _fallen:
		FlameCircle.lay_row(self, global_position, _next_row, 1.0 - 0.5 * (_next_row - radius) / maxf(radius * (_FALL_REACH - 1.0), 0.1))
		_next_row += _FALL_GAP
	if _fallen >= radius * _FALL_REACH:
		queue_free()
