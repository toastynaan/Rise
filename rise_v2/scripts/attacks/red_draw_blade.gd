class_name RedDrawBlade
extends Node3D
## The great cut of Red Draw: a blade of blood held back at the player's
## side while needles gather on it, then swept through everything in reach.
##
## Made in code by red_draw.gd: set the values below, then add it to the
## level. It frees itself. Every enemy is cut once.

const _SWEEP_TIME: float = 0.2
const _FADE_TIME: float = 0.16
const _HEIGHT: float = 1.15
## Where the blade is held: behind the player, on the right.
const _HELD_ANGLE: float = -2.3
const _HELD_LENGTH: float = 2.4
const _HELD_FULL: float = 3.8
const _WIDTH: float = 0.44
## The needles stand along the held blade in this many rows.
const _ROWS: int = 4
const _HIT_STOP: float = 0.05
const _FOLLOW: float = 14.0
const _MOST_SPRAYS: int = 8

var player: PlayerController
var hit: HitInfo
var hold_time: float = 2.0
var short_length: float = 6.0
var full_length: float = 20.0
## How far round the sweep goes, in radians.
var turn: float = 3.2
## The needles it swept with. -1 until then.
var needles_used: int = -1
var cut_count: int = 0

var _time: float = 0.0
var _length: float = 6.0
var _direction: Vector3 = Vector3.FORWARD
var _swept: float = 0.0
var _done: Dictionary = {}
var _blade: Node3D
var _light: OmniLight3D
var _needles: BloodNeedles
var _sprays: int = 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_blade = CrimsonShapes.make_blade()
	add_child(_blade)
	_light = OmniLight3D.new()
	_light.light_color = BloodLook.LIGHT
	_light.light_energy = 0.8
	_light.omni_range = 5.0
	add_child(_light)
	_direction = player.get_facing_direction()
	_show_blade(0.1, _HELD_ANGLE)
	_needles = BloodNeedles.of(self)
	_needles.gather(_blade, _get_needle_place)


func _exit_tree() -> void:
	if needles_used < 0:
		_needles.take_gathered()


func _physics_process(delta: float) -> void:
	_time += delta
	if needles_used < 0:
		_hold(delta)
		return
	var share: float = minf(_time / _SWEEP_TIME, 1.0)
	var now: float = turn * share
	_cut(_swept, now)
	_swept = now
	_show_blade(_length, -turn * 0.5 + now)
	if share >= 1.0:
		set_physics_process(false)
		_fade()


func _hold(delta: float) -> void:
	var facing: Vector3 = player.get_facing_direction()
	var angle: float = _direction.signed_angle_to(facing, Vector3.UP)
	_direction = _direction.rotated(Vector3.UP, angle * (1.0 - exp(-_FOLLOW * delta))).normalized()
	var share: float = float(_needles.get_gathered()) / BloodNeedles.CAPACITY
	_light.light_energy = 0.8 + 1.2 * share
	_show_blade(lerpf(_HELD_LENGTH, _HELD_FULL, share) * smoothstep(0.0, 0.25, _time), _HELD_ANGLE)
	if _time >= hold_time:
		_release()


func _release() -> void:
	needles_used = _needles.take_gathered()
	_direction = player.get_facing_direction()
	var share: float = float(needles_used) / BloodNeedles.CAPACITY
	_length = lerpf(short_length, full_length, share) * player.stats.get_area_multiplier()
	_time = 0.0
	player.offense.report_cut(_direction)
	var center: Vector3 = player.global_position + Vector3.UP * _HEIGHT
	var right: Vector3 = _direction.cross(Vector3.UP)
	# Two arcs, so that the edge looks thick near the tip.
	for scale_now: float in [1.0, 0.86]:
		CrimsonShapes.tint_arc(BladeArc.spawn(Level.of(self), center, _direction, -right, _length * scale_now, minf(turn, TAU - 0.05)).widen(1.5))
	BloodFx.burst(self, player.global_position, 2.2)
	var facing: float = atan2(_direction.z, _direction.x)
	SearingEdgeRule.leave_arc(self, center, _length * 0.8, facing - minf(turn, 6.0) * 0.5, minf(turn, 6.0), hit)
	GameEvents.camera_shake_requested.emit(0.35 + 0.35 * share)
	HitStop.stop(_HIT_STOP)
	Sfx.play(&"judgement", -2.0)
	Sfx.play(&"cleave")


## Cuts who stands between two angles of the sweep, from right to left.
func _cut(from: float, to: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var origin: Vector3 = player.global_position
	for index in horde.query_circle(origin, _length):
		var key: int = horde.agents.serials[index]
		var place: Vector3 = horde.get_agent_position(index)
		if _done.has(key) or not _is_between(place - origin, from, to, 0.35):
			continue
		_done[key] = true
		_strike(place, origin)
		horde.damage_agent(index, hit, _get_push(place - origin))
	for enemy in Hits.get_big_enemies(self):
		var gap: Vector3 = enemy.global_position - origin
		if _done.has(-enemy.get_instance_id()) or gap.slide(Vector3.UP).length() > _length + enemy.radius or not _is_between(gap, from, to, enemy.radius):
			continue
		_done[-enemy.get_instance_id()] = true
		_strike(enemy.global_position, origin)
		enemy.take_hit(hit, _get_push(gap))


func _strike(place: Vector3, origin: Vector3) -> void:
	cut_count += 1
	_sprays += 1
	if _sprays <= _MOST_SPRAYS:
		BloodFx.spray(self, place + Vector3.UP * 1.1, _get_push(place - origin), 1.3)


func _is_between(gap: Vector3, from: float, to: float, body: float) -> bool:
	gap.y = 0.0
	var distance: float = gap.length()
	if distance <= body + 0.4:
		return true
	# 0 is where the sweep starts, on the player's right.
	var angle: float = wrapf(_direction.signed_angle_to(gap, Vector3.UP) + turn * 0.5, 0.0, TAU)
	var margin: float = body / distance
	return angle >= from - margin and angle <= to + margin


## Outward, and the way the blade goes.
func _get_push(gap: Vector3) -> Vector3:
	gap.y = 0.0
	return (gap.normalized() + Vector3.UP.cross(gap.normalized())).normalized()


## Stands the blade at `angle` from the way the player faces. Positive is
## to the left.
func _show_blade(length: float, angle: float) -> void:
	var way: Vector3 = _direction.rotated(Vector3.UP, angle)
	var hand: Vector3 = player.global_position + Vector3.UP * _HEIGHT
	_blade.global_transform = Transform3D(Basis.looking_at(way).scaled_local(Vector3(_WIDTH, 0.07, length)), hand + way * (length * 0.5 + 0.3))
	_light.global_position = hand + way * minf(length * 0.5, 3.0) + Vector3.UP * 0.4


## Needles stand around the held blade, from its hilt to its point.
func _get_needle_place(n: int) -> Vector3:
	var along: float = 0.45 - 0.85 * float(n / _ROWS) / (BloodNeedles.CAPACITY / _ROWS)
	var around: float = TAU * (n % _ROWS) / _ROWS + n * 0.3
	var turn_now: Basis = _blade.global_basis.orthonormalized()
	return _blade.to_global(Vector3(0.0, 0.0, along)) + (turn_now.x * cos(around) + turn_now.y * sin(around)) * 0.24


func _fade() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_blade, "scale", Vector3(0.01, 0.01, _blade.scale.z), _FADE_TIME)
	tween.tween_property(_light, "light_energy", 0.0, _FADE_TIME)
	tween.chain().tween_callback(queue_free)
