class_name LastLight
extends Node3D
## Last Light, the Mythic step of the Soulflame line. After a Vigil closes, a
## tall blue flame stands up out of every Burning enemy near, from the middle
## outward. It hurts them and those beside them, and takes the Fading ones.
##
## Made by VigilCircle, which sets the values.

const SOURCE: StringName = &"last_light"
const _REACH: float = 18.0
const _MOST: int = 40
const _WAIT: float = 0.35
const _SPREAD_SPEED: float = 24.0
const _BURST: float = 1.6
const _DAMAGE_SHARE: float = 1.4

var player: PlayerController
var hit: HitInfo

var _age: float = 0.0
## Those who still have to go up, nearest last.
var _waiting: Array[Foe] = []
var _own_hit: HitInfo


func _ready() -> void:
	_own_hit = SoulflameRule.make_hit(player, 0.0)
	_own_hit.source = SOURCE
	_own_hit.damage = hit.damage * _DAMAGE_SHARE


func _physics_process(delta: float) -> void:
	var was_waiting: bool = _age < _WAIT
	_age += delta
	if _age < _WAIT:
		return
	if was_waiting:
		_find()
	var reached: float = (_age - _WAIT) * _SPREAD_SPEED
	while not _waiting.is_empty() and RiftSpots.flat_distance(_waiting[-1].get_position(), global_position) <= reached:
		_flare(_waiting.pop_back())
	if _waiting.is_empty() or reached > _REACH * 2.0:
		queue_free()


func _find() -> void:
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.status.burn.find_near(global_position, _REACH):
		_waiting.append(Foe.from_swarm(horde, index))
	for enemy in BurnRules.get_burning_bosses(self):
		if enemy.get_flat_distance_to(global_position) <= _REACH + enemy.radius:
			_waiting.append(Foe.from_boss(enemy))
	_waiting.sort_custom(func(a: Foe, b: Foe) -> bool:
		return a.get_position().distance_squared_to(global_position) > b.get_position().distance_squared_to(global_position))
	if _waiting.size() > _MOST:
		_waiting = _waiting.slice(_waiting.size() - _MOST)
	BlueFire.of(self).flash(global_position, 16.0)
	SoulFx.ring(self, global_position, 9.0)
	if not _waiting.is_empty():
		GameEvents.camera_shake_requested.emit(0.5)
		Sfx.play(&"judgement", -2.0)


func _flare(foe: Foe) -> void:
	var place: Vector3 = foe.get_position()
	BlueFire.of(self).rise(place, 1.5, 4.6, 0.75)
	if not foe.is_alive():
		return
	var marks: MarkRules = MarkRules.find(self)
	marks.mark_foe(foe)
	if marks.execute_foe(foe, SOURCE):
		SoulFx.tear(self, place, 0.0)
	Hits.circle(self, place, _BURST, _own_hit)
