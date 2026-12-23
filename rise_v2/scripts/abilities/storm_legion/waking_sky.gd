class_name WakingSky
extends Node3D
## The Storm That Wakes the Dead, the Storm Legion's Mythic class step. For
## some seconds a storm goes with the player. Every half second a bolt
## strikes an enemy near, and the normal ones it kills sit up as Galvanized
## passing dead. Made by Breath of Life. Frees itself.

const _REACH: float = 11.0
const _BEAT: float = 0.5
const _RADIUS: float = 1.7
const _MOST_RISEN: int = 14
const _SECONDS: float = 8.0

var player: PlayerController
var hit: HitInfo
var time_left: float = 8.0

var _wait: float = 0.6
var _risen: int = 0
var _look: StormLook


func _ready() -> void:
	_look = StormLook.new()
	_look.radius = _REACH * 0.7
	add_child(_look)


func _physics_process(delta: float) -> void:
	global_position = player.global_position
	time_left -= delta
	if time_left <= 0.0:
		_look.leave_behind()
		queue_free()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _BEAT
	var near: Array[Foe] = LightningTargets.around(self, global_position, _REACH)
	if near.is_empty():
		return
	# The thicker of a few random places.
	var best: Vector3 = Vector3.ZERO
	var most: int = -1
	for n in 4:
		var place: Vector3 = (near.pick_random() as Foe).get_position()
		var count: int = HordeSim.find(self).query_circle(place, _RADIUS).size()
		if count > most:
			most = count
			best = place
	LightningFx.strike(self, best, _RADIUS)
	_risen += Breath.strike(self, best, _RADIUS, hit, mini(3, _MOST_RISEN - _risen), _SECONDS)
	Sfx.play(&"bolt", -6.0)
