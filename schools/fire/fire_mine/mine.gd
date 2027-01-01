class_name Mine
extends Node3D
## One Fire Mine. It lies still until an enemy steps on it, clicks, and goes off.
## When its time is up it goes off by itself.
##
## Made in code by fire_mine.gd: set the values, add it, and call lie_at().

const _GROUP: String = "fire_mines"
const _ARMS_IN: float = 0.45
const _TRIGGER: float = 1.05
## From the click to the blast. A Bounding mine jumps in this time.
const _FUSE: float = 0.14
const _BOUND_FUSE: float = 0.26
const _BOUND_HEIGHT: float = 1.5
const _BOUND_SIZE: float = 1.35
## It looks for feet only every so many ticks.
const _LOOK_TICKS: int = 3
## Patient Mine: the most it can grow in strength, and how much of that it
## grows in size.
const _MOST_RIPE: float = 1.5
const _RIPE_SIZE: float = 0.3
## Dominoes: how far a blast sets off others, how soon, and the most it gains.
const _CHAIN_REACH: float = 6.5
const _CHAIN_AFTER: float = 0.11
const _MOST_CHAINED: float = 1.5

## How big the ball of its blast may look. The ring shows how far it reaches.
const _MOST_SHELL: float = 1.15
const _JET_WIDTH: float = 0.75
const _JET_HEIGHT: float = 2.4
const _MOST_CRATER: float = 1.3

var hit: HitInfo
var radius: float = 2.0
var size: float = 1.0
var time_left: float = 12.0
var ripens: float = 0.0
var bounds: bool = false
var chains: float = 0.0
var smoulder_time: float = 0.0
var smoulder_hit: HitInfo

var _age: float = 0.0
## Seconds until it goes off, once it is set off.
var _fuse: float = INF
var _fuse_time: float = _FUSE
## What the blasts before it in a row add to it.
var _chained: float = 0.0
var _look: MineLook


func _ready() -> void:
	add_to_group(_GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = MineLook.new()
	add_child(_look)


func lie_at(place: Vector3) -> void:
	global_position = place
	GroundTilt.lay(self)
	_look.start(size, _TRIGGER * size)
	for n in 8:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 8.0)
		FireShed.of(self).flecks.add(place + Vector3.UP * 0.15, out * 2.5 + Vector3.UP * 2.0, randf_range(0.03, 0.06))


## True until somebody has set it off.
func is_lying() -> bool:
	return _fuse == INF


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_lying():
		_fuse -= delta
		var share: float = clampf(1.0 - _fuse / _fuse_time, 0.0, 1.0)
		_look.heat = 1.0
		if bounds:
			_look.position.y = _BOUND_HEIGHT * sin(share * PI * 0.5)
		if _fuse <= 0.0:
			_go_off()
		return
	_look.heat = clampf(_get_ripeness() / _MOST_RIPE, 0.0, 1.0) * 0.8
	time_left -= delta
	if time_left <= 0.0 or (_age >= _ARMS_IN and (get_index() + Engine.get_physics_frames()) % _LOOK_TICKS == 0 and _is_stepped_on()):
		set_off(0.0, 0.0)


## It goes off in a moment. `gain` is what the blast before it in a row adds.
func set_off(delay: float, gain: float) -> void:
	if not is_lying():
		return
	_chained = gain
	_fuse_time = (_BOUND_FUSE if bounds else _FUSE) + delay
	_fuse = _fuse_time
	Sfx.play(&"kick_off", -12.0)


func _get_ripeness() -> float:
	return minf(ripens * _age, _MOST_RIPE)


func _is_stepped_on() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and not horde.query_circle(global_position, _TRIGGER * size).is_empty():
		return true
	return Hits.get_big_enemies(self).any(func(boss: BigEnemy) -> bool: return boss.get_flat_distance_to(global_position) <= _TRIGGER * size + boss.radius)


func _go_off() -> void:
	var reach: float = radius * (1.0 + _get_ripeness() * _RIPE_SIZE) * (1.0 + _chained * 0.25)
	hit.damage *= (1.0 + _get_ripeness()) * (1.0 + _chained)
	if bounds:
		reach *= _BOUND_SIZE
		hit.throws = true
		hit.impact_damage = hit.damage * 0.3
	Hits.circle(self, global_position, reach, hit)
	FireBlast.play(self, global_position + Vector3.UP * (_look.position.y + 0.35), Vector3.ZERO, minf(reach, _MOST_SHELL))
	FireJet.shoot(self, global_position, _JET_WIDTH * size, _JET_HEIGHT * size, 0.12)
	FireFx.ring(self, global_position, reach)
	if smoulder_hit != null:
		FirePatches.light(self, global_position, minf(reach * 0.5, _MOST_CRATER), smoulder_time, smoulder_hit)
	if chains > 0.0:
		_pass_on()
	GameEvents.camera_shake_requested.emit(0.07)
	Sfx.play(&"blast", -8.0)
	queue_free()


## Dominoes. Every mine in reach goes off next, the far ones later.
func _pass_on() -> void:
	for node in get_tree().get_nodes_in_group(_GROUP):
		var other: Mine = node as Mine
		var far: float = other.global_position.distance_to(global_position)
		if other != self and far <= _CHAIN_REACH:
			other.set_off(_CHAIN_AFTER * (0.5 + far / _CHAIN_REACH), minf(_chained + chains, _MOST_CHAINED))
