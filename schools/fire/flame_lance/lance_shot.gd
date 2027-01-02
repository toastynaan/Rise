class_name LanceShot
extends BoltShot
## One Flame Lance in flight. It goes through `pierce` enemies, each once, and then it
## is spent. A wall, a rock or the end of its range stop it sooner.
##
## Made in code by flame_lance.gd: set the values of BoltShot and these, then
## call launch() and aim_at().

const _LENGTH: float = 24.0
## White Point: it hits at most this many times as hard as at first.
const _MOST_GROWTH: float = 2.0
## Seared ground: meters between two fires, and how wide they are.
const _SEAR_GAP: float = 1.3
const _SEAR_WIDTH: float = 0.5
const _SEAR_HEIGHT: float = 0.55
## Meters of scorched ground that are laid at once.
const _SCORCH_GAP: float = 2.2
const _SCORCH_WIDTH: float = 0.24
## It only marks ground that it flies this close over.
const _SCORCH_HEIGHT: float = 2.4
const _SPARK_GAP: float = 0.32
const _MOST_SHELL: float = 1.2

var half_width: float = 0.7
## How many enemies it hits.
var pierce: int = 1
var grows: float = 0.0
## How far it is to the enemy it is thrown at.
var target_distance: float = 0.0
var sear_time: float = 0.0
var sear_hit: HitInfo
## Given: it bursts out of its target, and flies on.
var break_hit: HitInfo
var break_radius: float = 2.3

var _look: FireStreak
var _cuts: CutOnce = CutOnce.new()
var _first_damage: float = 0.0
var _passed: int = 0
var _next_sear: float = 1.5
var _next_scorch: float = 0.6
var _next_spark: float = 0.0
var _scorch_from: Vector3
var _has_broken: bool = false


func launch(origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	super(origin, direction, hit)
	_first_damage = hit.damage
	_scorch_from = origin
	for n in 16:
		FireShed.of(self).flecks.add(origin, direction * randf_range(6.0, 24.0) + _get_aside() * randf_range(0.5, 4.0), randf_range(0.03, 0.08))


func fly(delta: float) -> void:
	super(delta)
	_look.fly(get_velocity())
	_passed += _cuts.strip(self, _place_before, global_position, half_width, _hit, _direction, pierce - _passed)
	if grows > 0.0:
		_hit.damage = _first_damage * minf(1.0 + grows * _passed, _MOST_GROWTH)
	if break_hit != null and not _has_broken and (_travelled >= target_distance or _passed >= pierce):
		_has_broken = true
		Hits.circle(self, global_position, break_radius, break_hit)
		FireBlast.play(self, global_position, get_velocity() * 0.5, minf(break_radius, _MOST_SHELL))
		FireFx.ring(self, global_position, break_radius)
		Sfx.play(&"blast", -8.0)
	_shed()
	_mark_ground()


func _shed() -> void:
	var shed: FireShed = FireShed.of(self)
	while _next_spark <= _travelled:
		_next_spark += _SPARK_GAP
		var aside: Vector3 = _get_aside()
		var place: Vector3 = global_position - get_velocity().normalized() * (_travelled - _next_spark + _SPARK_GAP)
		shed.flecks.add(place, aside * randf_range(1.0, 4.0) + get_velocity() * 0.12, randf_range(0.03, 0.06))
		if randf() < 0.3:
			shed.ropes.add(place, aside * randf_range(1.0, 3.0) + get_velocity() * 0.2, randf_range(0.04, 0.07))


func _mark_ground() -> void:
	if _horde == null or not _horde.nav.is_walkable_at(global_position) or _horde.nav.get_height_over(global_position) > _SCORCH_HEIGHT:
		_scorch_from = global_position
		return
	if _travelled >= _next_scorch:
		_next_scorch = _travelled + _SCORCH_GAP
		BurntGround.burn_line(self, _scorch_from, global_position, _SCORCH_WIDTH, 0.3)
		_scorch_from = global_position
	while sear_hit != null and _next_sear <= _travelled:
		var patch: FirePatch = FirePatches.light(self, global_position - _direction * (_travelled - _next_sear), _SEAR_WIDTH, sear_time, sear_hit)
		if patch != null:
			patch.flame_height = _SEAR_HEIGHT
		_next_sear += _SEAR_GAP


func _has_reached_enemy() -> bool:
	return _passed >= pierce


## It is spent, or has run into something solid.
func _burst() -> void:
	BurntGround.burn_line(self, _scorch_from, global_position, _SCORCH_WIDTH, 0.3)
	var shed: FireShed = FireShed.of(self)
	for n in 14:
		shed.flecks.add(global_position, _get_aside() * randf_range(2.0, 7.0) - _direction * randf_range(1.0, 5.0), randf_range(0.04, 0.09))
	FireFx.ring(self, global_position, 1.0)


func _add_visual() -> void:
	_look = FireStreak.make(visual_radius, visual_radius * _LENGTH, 1.0)
	add_child(_look)
	_look.fly(get_velocity())


func _process(_delta: float) -> void:
	FireLights.offer(self, global_position, 1.6)


func _get_aside() -> Vector3:
	return _direction.cross(Vector3.UP).normalized().rotated(_direction, randf() * TAU)
