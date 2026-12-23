class_name DamnedTower
extends Node3D
## The tower of Tower of the Damned. Burning dead run together and climb
## onto each other until they stand as one tower before the player. It
## topples where the player aims and explodes from its foot to its head.
## Each body makes it longer.
##
## Made in code by the skill: set the values, then call build(). The bodies
## are carried by SummonThrows, so nothing can hurt them meanwhile.

const SOURCE: StringName = &"tower_of_the_damned"
const _CLIMB_TIME: float = 0.75
## The last body starts to climb this much later than the first.
const _STAGGER: float = 0.35
const _HOLD_TIME: float = 0.15
const _FALL_TIME: float = 0.55
const _SWEEP_TIME: float = 1.0
const _BURST_TIME: float = 0.3
## Meters each body adds, and what the last one's own height adds.
const _PER_BODY: float = 0.6
const _HEAD: float = 1.5
const _GIRTH: float = 0.42
const _GOLDEN: float = 2.4
const _HALF_WIDTH: float = 1.8
const _SWEEP_WIDTH: float = 1.0
## How far the tower leans while it sweeps. A quarter turn lies flat.
const _SWEEP_LEAN: float = 1.5
const _FLAT: float = 1.53
const _STEP: float = 1.5
const _WALL_FORCE: float = 24.0
const _BODY_HEIGHT: float = 1.0
const _FIRE_TIME: float = 2.5

enum Phase { CLIMB, HOLD, SWEEP, FALL, BURST }

var bodies: Array[Summon] = []
## Asked for the way to topple, at the moment it does.
var find_way: Callable
## Dealt once to everyone along its length.
var hit: HitInfo
var ground_hit: HitInfo
## Given: it lies down first and sweeps once around the player.
var sweep_hit: HitInfo

var _army: ArmySim
var _phase: Phase = Phase.CLIMB
var _age: float = 0.0
var _lean: float = 0.0
var _way: Vector3 = Vector3.FORWARD
var _starts: Array[Vector3] = []
var _length: float = 0.0
## Everyone is hit once by the sweep and once by the explosions.
var _swept: CutOnce = CutOnce.new()
var _cut: CutOnce = CutOnce.new()
## How far the explosions have come along the tower, in meters.
var _burst_at: float = 0.0
var _is_stopped: bool = false


func build(army: ArmySim, place: Vector3) -> void:
	_army = army
	Level.of(army).add_child(self)
	global_position = Vector3(place.x, army.horde.nav.height_at(place), place.z)
	_way = find_way.call()
	_length = bodies.size() * _PER_BODY + _HEAD
	for summon in bodies:
		_starts.append(summon.position)
		# Nobody crumbles on the way up.
		summon.life_left = 10.0
	FireFx.glow(self, global_position, 1.8, 1.4)
	Sfx.play(&"boss_roar", -8.0)


func get_length() -> float:
	return _length


func _exit_tree() -> void:
	if is_instance_valid(_army):
		for summon in bodies:
			_army.dismiss(summon)


func _physics_process(delta: float) -> void:
	_age += delta
	match _phase:
		Phase.CLIMB:
			_carry()
			if _age >= _CLIMB_TIME + _STAGGER:
				_enter(Phase.HOLD)
		Phase.HOLD:
			_carry()
			if _age >= _HOLD_TIME:
				_way = find_way.call()
				_enter(Phase.FALL if sweep_hit == null else Phase.SWEEP)
				Sfx.play(&"grasp")
		Phase.SWEEP:
			_sweep(delta)
			if _age >= _SWEEP_TIME:
				_way = find_way.call()
				_enter(Phase.FALL)
		Phase.FALL:
			var from: float = _SWEEP_LEAN if sweep_hit != null else 0.0
			var share: float = minf(_age / _FALL_TIME, 1.0)
			_lean = lerpf(from, _FLAT, share * share)
			if sweep_hit != null:
				# It rears up once more before it comes down.
				_lean = lerpf(from, _FLAT, share) - sin(share * PI) * 0.8
			_carry()
			if share >= 1.0:
				_enter(Phase.BURST)
				GameEvents.camera_shake_requested.emit(0.6)
				Sfx.play(&"blast")
		Phase.BURST:
			_burst()


func _enter(phase: Phase) -> void:
	_phase = phase
	_age = 0.0


## Lies low and turns once around its foot.
func _sweep(delta: float) -> void:
	var start: float = 0.2
	_lean = _SWEEP_LEAN * smoothstep(0.0, start, _age)
	_way = _way.rotated(Vector3.UP, TAU * delta / _SWEEP_TIME)
	_carry()
	if _age < start * 0.6:
		return
	var foot: Vector3 = global_position
	_swept.strip(self, foot, foot + _way * get_length(), _SWEEP_WIDTH, sweep_hit, _way.rotated(Vector3.UP, PI * 0.5))
	if Engine.get_physics_frames() % 5 == 0:
		FireFx.embers(self, foot + _way * get_length() * randf_range(0.4, 1.0) + Vector3.UP * 0.5)


## Holds every body at its place in the tower.
func _carry() -> void:
	var side: Vector3 = Vector3.UP.cross(_way).normalized()
	var tilt: Basis = Basis(side, _lean)
	for n in bodies.size():
		var summon: Summon = bodies[n]
		var angle: float = n * _GOLDEN
		var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		# Each faces inward and hangs on to those below.
		var upright: Basis = Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, 0.25 * sin(n * 1.7))
		var turn: Basis = tilt * upright
		var foot: Vector3 = global_position + tilt * (out * _GIRTH + Vector3.UP * n * _PER_BODY) + Vector3.UP * 0.35 * (_lean / _FLAT)
		var chest: Vector3 = Vector3.UP * _BODY_HEIGHT * summon.size
		# SummonThrows turns a body around its chest, from the way it faces.
		var place: Vector3 = foot - chest + turn * chest
		var yaw: Basis = Basis(Vector3.UP, summon.yaw)
		if _phase == Phase.CLIMB:
			var share: float = clampf((_age - _STAGGER * n / bodies.size()) / _CLIMB_TIME, 0.0, 1.0)
			place = _climb(_starts[n], place, share)
			turn = Basis(yaw.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), smoothstep(0.4, 1.0, share)))
			summon.walk_phase += 0.35
		_army.throws.carry(summon, place, yaw.inverse() * turn)


## First along the floor to the foot, then up.
func _climb(from: Vector3, to: Vector3, share: float) -> Vector3:
	var along: float = smoothstep(0.0, 0.6, share)
	var up: float = smoothstep(0.35, 1.0, share)
	return Vector3(lerpf(from.x, to.x, along), lerpf(from.y, to.y, up), lerpf(from.z, to.z, along))


## Runs from the foot to the head and sets everyone off.
func _burst() -> void:
	var length: float = get_length()
	var reached: float = length * minf(_age / _BURST_TIME, 1.0)
	while _burst_at < reached and not _is_stopped:
		var from: Vector3 = global_position + _way * _burst_at
		_burst_at = minf(_burst_at + _STEP, length)
		var to: Vector3 = global_position + _way * _burst_at
		Destruction.blast(get_tree(), to, _HALF_WIDTH, _WALL_FORCE)
		# What it cannot break stops it.
		if not _army.horde.nav.is_walkable_at(to):
			_is_stopped = true
			break
		to.y = _army.horde.nav.height_at(to)
		_strike(from, to)
	var left: int = ceili(_starts.size() * (1.0 - reached / length))
	while bodies.size() > left:
		var summon: Summon = bodies.pop_front()
		_army.bones.burst(summon.position + Vector3.UP * 0.4, 7, Vector3.UP * 6.0 + _way * 2.0, 1.0)
		_army.dismiss(summon)
	if _is_stopped or bodies.is_empty() or reached >= length:
		queue_free()


func _strike(from: Vector3, to: Vector3) -> void:
	_cut.strip(self, from, to, _HALF_WIDTH, hit, _way)
	FireFx.burst(self, to + Vector3.UP * 0.6, _HALF_WIDTH * 1.3)
	FirePatches.light(self, (from + to) * 0.5, _STEP * 0.75, _FIRE_TIME, ground_hit)
	DustClouds.puff(self, to + Vector3.UP * 0.3, 1.1, Color(0.14, 0.11, 0.1))
