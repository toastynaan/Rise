class_name AbyssFalls
extends RefCounted
## The enemies that are falling into the hole. Each sinks for a moment, is
## pulled to the middle and is then executed, so nobody is ever left below
## the floor. Owned by AbyssRule.

const DEPTH: float = 2.6
const _TIME: float = 0.42
const _PULL: float = 3.4

var _horde: HordeSim
var _source: StringName
## By serial: [age, where it is pulled].
var _falling: Dictionary = {}


func _init(horde: HordeSim, source: StringName) -> void:
	_horde = horde
	_source = source


func count() -> int:
	return _falling.size()


func can_fall(index: int) -> bool:
	return _horde.status.marks.is_fading(index) and not _horde.is_agent_heavy(index) and not _falling.has(_horde.agents.serials[index])


func start(index: int, middle: Vector3) -> void:
	_falling[_horde.agents.serials[index]] = [0.0, middle]
	_horde.bodies.hang(index, -DEPTH, 1.0)
	_horde.agents.spins[index] = randf_range(-1.2, 1.2)
	_horde.status.marks.mark(index)


func step(delta: float) -> void:
	var agents: HordeAgents = _horde.agents
	for serial: int in _falling.keys():
		var index: int = agents.find(serial)
		if index == -1 or agents.healths[index] <= 0.0:
			_falling.erase(serial)
			continue
		var entry: Array = _falling[serial]
		entry[0] += delta
		var way: Vector3 = RiftSpots.flat(entry[1] - agents.positions[index]).limit_length(1.0) * _PULL
		agents.knock_x[index] = way.x
		agents.knock_z[index] = way.z
		if entry[0] >= _TIME:
			_falling.erase(serial)
			_end(index)


## Nobody falls any further. They stand on the floor again.
func give_up() -> void:
	for serial: int in _falling:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.bodies.set_on_floor(index)
	_falling.clear()


func _end(index: int) -> void:
	# What it drops and its soul belong on the floor, not under it.
	_horde.agents.positions[index].y = _horde.nav.height_at(_horde.agents.positions[index])
	var marks: MarkRules = _horde.status.marks
	if not marks.execute(index, _source, Vector3.ZERO, 0.0, true):
		marks.kill(index, _source, Vector3.ZERO, 0.0, true)
