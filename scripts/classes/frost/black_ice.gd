extends TraitRule
## Black Ice, a Frost passive. When the player cuts to the side, Chilled
## enemies close behind slip and fall, and trip those beside them. Made by
## FrostRules.

const _REACH: float = 6.0
const _BETTER_REACH: float = 9.0
const _TRIP_REACH: float = 1.1
const _MAX_DOWN: int = 15
const _AGAIN_AFTER: float = 4.0
const _DOWN_TIME: float = 1.4
const _BETTER_DOWN_TIME: float = 2.6
const _STUMBLE_TIME: float = 0.4
const _SLIDE_SPEED: float = 5.0
## A turn this sharp within _MEMORY seconds counts, as a cosine.
const _TURN: float = 0.45
const _MEMORY: float = 0.22
const _PAUSE: float = 0.5
const _RUN_SPEED: float = 3.0

## The way the player ran, newest last, one for each tick.
var _ways: Array[Vector3] = []
var _pause: float = 0.0
## The tick each enemy last slipped on, by serial.
var _slipped: Dictionary = {}


func _step(delta: float) -> void:
	_pause -= delta
	var way: Vector3 = player.get_move_direction()
	if way.length() < 0.3 or player.get_horizontal_speed() < _RUN_SPEED:
		_ways.clear()
		return
	way = way.normalized()
	_ways.append(way)
	if _ways.size() > ceili(_MEMORY * Engine.physics_ticks_per_second):
		_ways.pop_front()
	if _pause <= 0.0 and _ways[0].dot(way) < _TURN:
		_pause = _PAUSE
		_slip(_ways[0], way)
		_ways.clear()


## `old_way` is the way the player ran before the turn.
func _slip(old_way: Vector3, new_way: Vector3) -> void:
	_forget_old()
	var agents: HordeAgents = horde.agents
	var ice: IceRules = horde.status.ice
	var room: int = _MAX_DOWN - _count_down()
	for index in ice.find_chilled_near(player.global_position, grade(_REACH, _BETTER_REACH)):
		if room <= 0:
			return
		var offset: Vector3 = agents.positions[index] - player.global_position
		if offset.dot(new_way) > 0.6 or not _fell(index, old_way):
			continue
		room -= 1
		for other in horde.query_circle(agents.positions[index], _TRIP_REACH):
			if room > 0 and other != index and not ice.is_iced(other) and _fell(other, old_way):
				room -= 1


## Puts one enemy on its back. False if it keeps its feet.
func _fell(index: int, way: Vector3) -> bool:
	var agents: HordeAgents = horde.agents
	var serial: int = agents.serials[index]
	if _slipped.has(serial) or horde.status.ice.is_frozen(index) or agents.healths[index] <= 0.0:
		return false
	if horde.is_agent_heavy(index):
		if horde.bodies.hold(index, _STUMBLE_TIME):
			_slipped[serial] = Engine.get_physics_frames()
		return false
	if not horde.bodies.put_down(index, grade(_DOWN_TIME, _BETTER_DOWN_TIME)):
		return false
	_slipped[serial] = Engine.get_physics_frames()
	agents.knock_x[index] += way.x * _SLIDE_SPEED
	agents.knock_z[index] += way.z * _SLIDE_SPEED
	FrostFx.chips(self, agents.positions[index] + Vector3.UP * 0.2)
	return true


func _count_down() -> int:
	var total: int = 0
	for serial: int in _slipped:
		var index: int = horde.agents.find(serial)
		if index != -1 and horde.bodies.has(index, HordeBodies.Flag.DOWN):
			total += 1
	return total


func _forget_old() -> void:
	var before: int = Engine.get_physics_frames() - roundi(_AGAIN_AFTER * Engine.physics_ticks_per_second)
	for serial: int in _slipped.keys():
		if int(_slipped[serial]) < before:
			_slipped.erase(serial)
