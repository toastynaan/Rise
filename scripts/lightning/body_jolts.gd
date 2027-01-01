class_name BodyJolts
extends RefCounted
## Makes living bodies jerk while a current runs through them: the limbs fly
## about, the body twists and leans. Owned by ShockRules, see jolt() there.
## Visual only.

## Ticks that a plain hit makes a body jerk.
const SHORT: int = 16
## Most bodies that jerk at once.
const _MOST: int = 70
const _HELPLESS: int = HordeBodies.Flag.HELPLESS | HordeBodies.Flag.FELLED
## A numb body hangs forward.
const _SLUMP: float = -0.3

var _sim: HordeSim
## The tick until which each body jerks, by serial.
var _ends: Dictionary = {}


func _init(sim: HordeSim) -> void:
	_sim = sim


func add(index: int, ticks: int) -> void:
	var serial: int = _sim.agents.serials[index]
	if _ends.has(serial) or _ends.size() < _MOST:
		_ends[serial] = maxi(int(_ends.get(serial, 0)), Engine.get_physics_frames() + ticks)


func step() -> void:
	var now: int = Engine.get_physics_frames()
	var agents: HordeAgents = _sim.agents
	for serial: int in _ends.keys():
		var index: int = agents.find(serial)
		if index == -1 or now >= int(_ends[serial]):
			_ends.erase(serial)
			continue
		if agents.body_flags[index] & _HELPLESS or _sim.status.ice.is_frozen(index):
			continue
		agents.walk_phases[index] += randf_range(1.2, 5.0)
		if (now + serial) % 3 != 0:
			continue
		agents.yaws[index] += randf_range(-0.4, 0.4)
		var slump: float = _SLUMP if _sim.status.shock.is_numb(index) else 0.0
		agents.tilts[index] = slump + randf_range(-0.22, 0.22)
		# HordeBodies lets the lean spring back.
		agents.body_flags[index] |= HordeBodies.Flag.LEANING
