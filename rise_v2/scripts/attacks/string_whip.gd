class_name StringWhip
extends Node3D
## Up to eight Bleeding enemies strung on one line from the player's hand,
## and whipped around through the crowd (Red Strings). What they hit is
## thrown and starts to bleed. At the end the string is let go and they fly
## on.
##
## Made in code by Telekinetic Grasp: set the values below, then add it to
## the level.

const _GATHER_TIME: float = 0.28
const _SWING_TIME: float = 0.6
const _TURN: float = 4.4
const _FIRST: float = 2.0
const _GAP: float = 0.95
## How far each body trails behind the one before it, in radians.
const _LAG: float = 0.13
const _HEIGHT: float = 0.45
const _HAND: float = 1.35
const _CARRY_SPEED: float = 75.0
const _HIT_REACH: float = 1.25
const _MOST_HITS: int = 60
const _RELEASE_THROW: float = 6.0
const _STRING_WIDTH: float = 0.07

var player: PlayerController
## Serials of the bodies, nearest first.
var bodies: Array[int] = []
## Built by the ability. Dealt once to each enemy a body meets.
var hit: HitInfo
var landing_damage: float = 0.0
## The direction the middle of the swing goes, in radians.
var aim: float = 0.0
## Enemies hit so far.
var hit_count: int = 0

var _time: float = 0.0
var _side: float = 1.0
var _horde: HordeSim
var _struck: Dictionary = {}


func _ready() -> void:
	_horde = HordeSim.find(self)
	if randf() < 0.5:
		_side = -1.0
	for serial in bodies:
		_struck[serial] = true
	hit.throws = true
	hit.lift = 0.45


func _physics_process(delta: float) -> void:
	_time += delta
	var swing: float = clampf((_time - _GATHER_TIME) / _SWING_TIME, 0.0, 1.0)
	if swing >= 1.0:
		_let_go()
		return
	# It starts slowly, like a whip.
	var angle: float = aim + _side * _TURN * (pow(swing, 1.5) - 0.5)
	var strings: RedStrings = RedStrings.of(self)
	var from: Vector3 = player.global_position + Vector3.UP * _HAND
	for n in bodies.size():
		var index: int = _horde.agents.find(bodies[n])
		if index == -1:
			continue
		var spot: Vector3 = _get_spot(n, angle - _side * _LAG * n * minf(swing * 4.0, 1.0))
		_horde.bodies.carry(index, spot, _CARRY_SPEED if swing > 0.0 else _CARRY_SPEED * 0.4)
		var place: Vector3 = _horde.get_agent_position(index)
		strings.draw(from, place + Vector3.UP, _STRING_WIDTH)
		from = place + Vector3.UP
		if swing > 0.0:
			_strike(place, _get_way(angle))


## The place of body `n` on the line. A wall pulls it in.
func _get_spot(n: int, angle: float) -> Vector3:
	var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	var origin: Vector3 = player.global_position
	var reach: float = _FIRST + _GAP * n
	var clear: float = 1.0
	while clear < reach and _horde.nav.is_walkable_at(origin + outward * (clear + 0.6)):
		clear += 0.6
	var spot: Vector3 = origin + outward * minf(reach, clear)
	spot.y = _horde.nav.height_at(spot) + _HEIGHT
	return spot


## The way the bodies are going.
func _get_way(angle: float) -> Vector3:
	return Vector3(-sin(angle) + cos(angle) * 0.4 * _side, 0.0, cos(angle) + sin(angle) * 0.4 * _side).normalized() * _side


func _strike(place: Vector3, way: Vector3) -> void:
	for index in _horde.query_circle(place, _HIT_REACH):
		var serial: int = _horde.agents.serials[index]
		if _struck.has(serial) or hit_count >= _MOST_HITS:
			continue
		_count_hit(serial)
		_horde.damage_agent(index, hit, way)
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if not _struck.has(key) and enemy.get_flat_distance_to(place) <= _HIT_REACH + enemy.radius:
			_count_hit(key)
			enemy.take_hit(hit, way)


func _count_hit(key: int) -> void:
	_struck[key] = true
	hit_count += 1
	if hit_count % 3 == 1:
		Sfx.play(&"impact", -8.0)


func _let_go() -> void:
	var angle: float = aim + _side * _TURN * 0.5
	for n in bodies.size():
		var index: int = _horde.agents.find(bodies[n])
		if index == -1:
			continue
		var place: Vector3 = _horde.get_agent_position(index)
		var target: Vector3 = place + _get_way(angle - _side * _LAG * n) * _RELEASE_THROW
		target.y = _horde.nav.height_at(place)
		_horde.bodies.force.lob(index, target, landing_damage, 1.6, hit.source)
	GameEvents.camera_shake_requested.emit(0.2)
	queue_free()
