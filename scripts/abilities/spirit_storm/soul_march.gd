class_name SoulMarch
extends Node3D
## One Last March: standing souls walk the way the player aimed. Each strikes
## everyone it walks through once, and stands for three more seconds where
## it stops. Nobody is struck by more than three souls of one march.
##
## Class steps:
##   line_hit  a current then runs through all of them, from the player on,
##             and strikes everyone in between (Open Line)
##   sky_hit   then each standing soul calls a bolt from the sky on the
##             toughest enemy near it. Whoever dies Marked calls one too
##             (Voice of the Silent Sky)
##
## Made by the skill: set the values, call take(), add it to the level.

const _PACE: float = 9.5
const _HALF_WIDTH: float = 0.95
const _STRIKE_TICKS: int = 3
const _MOST_EACH: int = 3
const _MOST_TICKS: int = 150
const _LINE_WIDTH: float = 1.1
const _LINE_TICKS: int = 2
const _SKY_TICKS: int = 6
const _SKY_REACH: float = 4.0
const _SKY_RADIUS: float = 1.5
const _SKY_MOST: int = 30

var hit: HitInfo
var line_hit: HitInfo
var sky_hit: HitInfo
## Counted for tests.
var bolt_count: int = 0

var _souls: StandingSouls
var _walkers: Array[StandingSoul] = []
var _passed: Dictionary = {}
var _struck: Dictionary = {}
var _tick: int = 0
var _start: Vector3
var _way: Vector3
var _has_stopped: bool = false
## The souls that the current has still to reach, and where it is.
var _line: Array[StandingSoul] = []
var _at: Vector3
var _line_struck: Dictionary = {}
var _called: Dictionary = {}


func take(souls: StandingSouls, from: Vector3, way: Vector3, distance: float) -> void:
	_souls = souls
	_start = from
	_way = way
	for soul in souls.all:
		if soul.is_carried:
			continue
		soul.goal = soul.place + way * distance
		soul.pace = _PACE
		soul.is_kept = true
		soul.is_tied = false
		soul.glow = 1.0
		_walkers.append(soul)
		_passed[soul.id] = {}


func get_walkers() -> Array[StandingSoul]:
	return _walkers


func _physics_process(_delta: float) -> void:
	_tick += 1
	if not is_instance_valid(_souls):
		queue_free()
		return
	if not _has_stopped:
		_march()
	elif not _line.is_empty():
		if _tick % _LINE_TICKS == 0:
			_run_line()
	elif sky_hit == null or bolt_count >= _SKY_MOST:
		queue_free()
	elif _tick % _SKY_TICKS == 0 and not _call_sky():
		queue_free()


func _march() -> void:
	var is_walking: bool = false
	for n in _walkers.size():
		var soul: StandingSoul = _walkers[n]
		if not _souls.has(soul):
			continue
		if (_tick + n) % _STRIKE_TICKS == 0:
			_strike(soul)
		is_walking = is_walking or soul.is_walking()
	if is_walking and _tick < _MOST_TICKS:
		return
	_has_stopped = true
	for soul in _walkers:
		soul.goal = Vector3.INF
		soul.left = StandingSouls.STAND_TIME
	if line_hit != null:
		_line = _walkers.filter(_souls.has)
		_at = _start


func _strike(soul: StandingSoul) -> void:
	var tail: Vector3 = soul.place - _way * _PACE * _STRIKE_TICKS / Engine.physics_ticks_per_second
	var marks: MarkRules = MarkRules.find(self)
	for foe in LightningTargets.along(self, tail, soul.place, _HALF_WIDTH, _passed[soul.id]):
		var key: int = foe.get_key()
		if int(_struck.get(key, 0)) >= _MOST_EACH:
			continue
		_struck[key] = int(_struck.get(key, 0)) + 1
		marks.mark_foe(foe)
		foe.strike(hit, _way)
		LightningFx.sparks(self, foe.get_position() + Vector3.UP)


## Open Line: one leap to the nearest soul it has not reached.
func _run_line() -> void:
	var best: StandingSoul = _line[0]
	for soul in _line:
		if _at.distance_squared_to(soul.place) < _at.distance_squared_to(best.place):
			best = soul
	_line.erase(best)
	if not _souls.has(best):
		return
	var chest: Vector3 = Vector3.UP * 1.15
	LightningBolts.draw(self, _at + chest, best.place + chest, 0.5, 0.3, 0.6, StandingSouls.TINT)
	_souls.light(best)
	for foe in LightningTargets.along(self, _at, best.place, _LINE_WIDTH, _line_struck):
		foe.strike(line_hit, _way)
	_at = best.place
	LightningFx.sparks(self, _at + chest)
	LightningFx.flash(self, _at, 6.0, 0.7)
	if _line.size() % 3 == 0:
		Sfx.play(&"bolt", -8.0)


## The next soul calls its bolt. False when every soul has called.
func _call_sky() -> bool:
	for soul in _souls.all:
		if _called.has(soul.id) or soul.is_carried:
			continue
		_called[soul.id] = true
		var foe: Foe = LightningTargets.toughest(self, soul.place, _SKY_REACH)
		if foe == null:
			continue
		bolt_count += 1
		var place: Vector3 = foe.get_position()
		LightningBolts.draw(self, soul.place + Vector3.UP * 1.9, place + Vector3.UP * 1.4, 0.16, 0.24, 0.2, StandingSouls.TINT)
		_souls.light(soul)
		Hits.circle(self, place, _SKY_RADIUS, sky_hit)
		LightningFx.strike(self, place, _SKY_RADIUS)
		Sfx.play(&"bolt", -7.0)
		return true
	return false
