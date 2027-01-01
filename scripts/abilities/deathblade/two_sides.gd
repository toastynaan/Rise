class_name TwoSides
extends RefCounted
## Part of the Deathblade rule: a normal enemy cut from two sides within
## half a second loses its next limb, whatever its health. First an arm,
## then a leg. Each enemy pays this way once every three seconds.
##
## DeathbladeRule puts one of these in `horde.bodies.two_sides`, and
## HordeBodies calls note() for every cut a normal enemy survives.

const _WINDOW: float = 0.5
const _AGAIN_AFTER: float = 3.0
## Two cuts come from two sides when their directions are this far from
## the same. -1 is exactly opposite, 0 a right angle.
const _OPPOSED: float = -0.3
## Seconds between two clean-ups of what is no longer needed.
const _CLEAN_EVERY: float = 2.0
## The most crossed cuts shown in one tick.
const _MAX_SHOWN: int = 4

var _sim: HordeSim
## By serial: when each enemy was last cut, and which way.
var _cut_ticks: Dictionary = {}
var _cut_ways: Dictionary = {}
## By serial: when each enemy last lost a limb to this.
var _paid_ticks: Dictionary = {}
var _clean_wait: float = _CLEAN_EVERY
var _shown: int = 0


func _init(sim: HordeSim) -> void:
	_sim = sim


func step(delta: float) -> void:
	_shown = 0
	_clean_wait -= delta
	if _clean_wait > 0.0:
		return
	_clean_wait = _CLEAN_EVERY
	for serial: int in _cut_ticks.keys():
		if not _is_within(_cut_ticks[serial], _WINDOW):
			_cut_ticks.erase(serial)
			_cut_ways.erase(serial)
	for serial: int in _paid_ticks.keys():
		if not _is_within(_paid_ticks[serial], _AGAIN_AFTER):
			_paid_ticks.erase(serial)


## A cut landed on a normal enemy that is still alive.
func note(index: int, hit: HitInfo, direction: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	if hit.is_secondary or agents.body_flags[index] & HordeBodies.Flag.FELLED:
		return
	var way: Vector3 = hit.cut_way if hit.cut_way != Vector3.ZERO else direction
	var serial: int = agents.serials[index]
	var is_crossed: bool = _cut_ticks.has(serial) and _is_within(_cut_ticks[serial], _WINDOW) and way.dot(_cut_ways[serial]) < _OPPOSED
	_cut_ticks[serial] = Engine.get_physics_frames()
	_cut_ways[serial] = way
	if is_crossed and not (_paid_ticks.has(serial) and _is_within(_paid_ticks[serial], _AGAIN_AFTER)):
		_paid_ticks[serial] = Engine.get_physics_frames()
		_take_limb(index, way)


func _take_limb(index: int, way: Vector3) -> void:
	if _sim.bodies.has(index, HordeBodies.Flag.MAIMED):
		_sim.bodies.fell(index, way)
	else:
		_sim.bodies.maim(index, way)
	if _shown < _MAX_SHOWN:
		_shown += 1
		ShadowCut.spawn(Level.of(_sim), _sim.agents.positions[index] + Vector3.UP * 1.1, way, 1.4)


func _is_within(tick: int, seconds: float) -> bool:
	return Engine.get_physics_frames() - tick <= seconds * Engine.physics_ticks_per_second
