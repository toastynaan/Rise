class_name KiTrips
extends Node
## Fallen enemies trip the ones that run up behind them. A tripped enemy trips
## nobody, and cannot be tripped again for three seconds after it stands up.
##
##   trips.watch(foe, 1.0)   it lies there for one second

const _REACH: float = 1.0
const _DOWN_TIME: float = 0.8
const _AGAIN: float = 3.0
const _EVERY: int = 4
const _MOST_WATCHED: int = 40
const _MOST_AT_ONCE: int = 8

## Seconds each fallen enemy still lies there, by Foe.
var _fallen: Dictionary = {}
## The tick from which each can be tripped again, by serial.
var _guards: Dictionary = {}
var _count: int = 0


## How many have been tripped so far.
func get_count() -> int:
	return _count


func watch(foe: Foe, seconds: float) -> void:
	if _fallen.size() < _MOST_WATCHED:
		_fallen[foe] = seconds


func _physics_process(delta: float) -> void:
	if _fallen.is_empty():
		return
	for foe: Foe in _fallen.keys():
		_fallen[foe] -= delta
		if float(_fallen[foe]) <= 0.0 or not foe.is_alive():
			_fallen.erase(foe)
	if Engine.get_physics_frames() % _EVERY == 0:
		_trip()


func _trip() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var now: int = Engine.get_physics_frames()
	var lying: Dictionary = {}
	for foe: Foe in _fallen:
		lying[foe.get_key()] = true
	var tripped: int = 0
	for foe: Foe in _fallen:
		for index in horde.query_circle(foe.get_position(), _REACH):
			var serial: int = horde.agents.serials[index]
			if tripped >= _MOST_AT_ONCE:
				return
			if lying.has(serial) or now < int(_guards.get(serial, 0)):
				continue
			if KiFloor.knock_down(horde, index, _DOWN_TIME):
				_guards[serial] = now + roundi((_DOWN_TIME + _AGAIN) * Engine.physics_ticks_per_second)
				tripped += 1
				_count += 1
	if now % 240 == 0:
		for serial: int in _guards.keys():
			if now > int(_guards[serial]):
				_guards.erase(serial)
