class_name FrostBreath
extends Node3D
## The breath of cold that Water Splash becomes. It stays at the player and blows for a
## while. Whoever stands in it is Chilled, and Frozen if they stay in it.
##
## Made in code by water_splash.gd: set the values below and add it to the level.

const _BEAT: float = 0.16
## Beats in the cold until an enemy freezes.
const _FREEZES_AFTER: int = 4
## How fast it turns after the nearest enemy, in radians a second.
const _TURN_SPEED: float = 2.4
## A breath that goes around the player blows this much longer.
const _ROUND_TIME: float = 1.35
const _BURST_RADIUS: float = 1.7
const _MOST_BURSTS: int = 8
const _CHEST: float = 1.15

var player: PlayerController
var way: Vector3 = Vector3.FORWARD
var reach: float = 4.0
var half_angle: float = 0.6
var seconds: float = 1.3
var hit: HitInfo
var freeze_time: float = 2.0
## Turning Wind: it goes once around the player.
var turns: bool = false
## Cold Snap: whom it froze bursts at its end.
var bursts: bool = false
var burst_hit: HitInfo

var _age: float = 0.0
var _beat_wait: float = 0.0
## Beats that each enemy has stood in it, by serial. Bosses by id, made negative.
var _beats: Dictionary = {}
var _frozen: Array[int] = []
var _look: BreathLook
var _horde: HordeSim


func count_beats() -> float:
	return maxf(_get_length() / _BEAT, 1.0)


func _ready() -> void:
	_horde = HordeSim.find(self)
	global_position = player.global_position
	_look = BreathLook.make(reach, half_angle)
	add_child(_look)
	_aim()
	reset_physics_interpolation()


func _get_length() -> float:
	return seconds * _ROUND_TIME if turns else seconds


func _physics_process(delta: float) -> void:
	_age += delta
	global_position = player.global_position
	_turn(delta)
	_aim()
	if _age >= _get_length():
		_end()
		return
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat_wait += _BEAT
		_blow()


func _turn(delta: float) -> void:
	if turns:
		way = way.rotated(Vector3.UP, TAU * delta / _get_length())
		return
	var target: Vector3 = Targeting.nearest(self, global_position, reach)
	if Targeting.found(target):
		var wanted: Vector3 = (target - global_position).slide(Vector3.UP)
		if wanted.length() > 0.3:
			way = way.rotated(Vector3.UP, clampf(way.signed_angle_to(wanted, Vector3.UP), -_TURN_SPEED * delta, _TURN_SPEED * delta))


func _aim() -> void:
	_look.position = Vector3.UP * _CHEST + way * 0.4
	_look.basis = Basis.looking_at(way + Vector3.DOWN * 0.12, Vector3.UP)


func _blow() -> void:
	var ice: IceRules = _horde.status.ice
	# Serials first: a hit can kill, and then the indices move.
	var inside: Array[int] = []
	for index in _horde.query_circle(global_position, reach):
		if _is_inside(_horde.agents.positions[index]):
			inside.append(_horde.agents.serials[index])
	Hits.arc(self, global_position, way, reach, half_angle, hit)
	for serial in inside:
		_beats[serial] = _beats.get(serial, 0) + 1
		var index: int = _horde.agents.find(serial)
		if _beats[serial] >= _FREEZES_AFTER and index != -1 and ice.freeze(index, freeze_time):
			_frozen.append(serial)
			FrostFx.chips(self, _horde.agents.positions[index] + Vector3.UP)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= reach + enemy.radius and _is_inside(enemy.global_position):
			var key: int = -enemy.get_instance_id()
			_beats[key] = _beats.get(key, 0) + 1
			if _beats[key] == _FREEZES_AFTER:
				ice.freeze_boss(enemy, freeze_time)
	var spot: Vector3 = global_position + way * reach * 0.6
	IceSheets.lay(self, spot, reach * sin(minf(half_angle, 1.2)) * 0.55, 0.9, hit.source)


func _is_inside(place: Vector3) -> bool:
	var offset: Vector3 = (place - global_position).slide(Vector3.UP)
	return offset.length() < 0.8 or offset.angle_to(way) <= half_angle


func _end() -> void:
	set_physics_process(false)
	if bursts:
		_burst_frozen()
	_look.let_go()
	queue_free()


## Cold Snap. The ice on those it froze flies apart and strikes everyone near.
func _burst_frozen() -> void:
	var left: int = _MOST_BURSTS
	for serial in _frozen:
		var index: int = _horde.agents.find(serial)
		if index == -1 or left <= 0 or not _horde.status.ice.is_frozen(index):
			continue
		left -= 1
		var place: Vector3 = _horde.agents.positions[index]
		Hits.circle(self, place, _BURST_RADIUS, burst_hit)
		IceShatter.throw(self, place + Vector3.UP, 4, Vector3.UP * 3.0, 0.8)
		FrostFx.burst(self, place, _BURST_RADIUS)
	if left < _MOST_BURSTS:
		GameEvents.camera_shake_requested.emit(0.15)
		Sfx.play(&"impact", -5.0)
