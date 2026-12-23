class_name LiftedBodies
extends RefCounted
## Light enemies that a piece of Skyhold holds in the air. Each piece has its
## own, and moves them with carry() on every tick.
##
##   var bodies: LiftedBodies = LiftedBodies.new(self)
##   bodies.take(center, radius, 10)          within the limit of SkyholdRule
##   bodies.carry(func(n, total): return place, 14.0)
##   bodies.drop(damage, source)              or fall_on(place, ...)
##
## They stay Shocked while they hang, so they strike what is below.

const _SHOCK_TIME: float = 1.5
const _SHOCK_POWER: float = 5.0

## Their serials.
var ids: Array[int] = []

var _horde: HordeSim


func _init(source: Node) -> void:
	_horde = HordeSim.find(source)


func size() -> int:
	return ids.size()


## Takes the nearest light enemies, up to `most` more. Returns how many.
func take(center: Vector3, radius: float, most: int) -> int:
	var sky: SkyholdRule = SkyholdRule.find(_horde)
	if sky != null:
		most = mini(most, sky.room())
	if most <= 0:
		return 0
	var taken: Array[int] = _horde.bodies.force.pick_light(center, radius, most)
	ids.append_array(taken)
	if sky != null:
		sky.note_lifted(taken.size())
	return taken.size()


func has(serial: int) -> bool:
	return serial in ids


## Moves each to the place that `find_slot(n, total)` returns.
func carry(find_slot: Callable, speed: float) -> void:
	_forget_the_dead()
	for n in ids.size():
		var index: int = _horde.agents.find(ids[n])
		_horde.bodies.carry(index, find_slot.call(n, ids.size()), speed)
		_horde.status.shock.shock(index, _SHOCK_TIME, _SHOCK_POWER)


## They fall straight down. `damage` is what each landing does, to the body
## and to those it lands on.
func drop(damage: float, source: StringName) -> void:
	_forget_the_dead()
	for id in ids:
		var index: int = _horde.agents.find(id)
		_horde.agents.impact_damages[index] = damage
		_horde.agents.impact_sources[index] = source
		_horde.bodies.let_go(index)
	ids.clear()


## They fall on `target` together, `time` seconds from now. `hit` is the one
## blow that all of them deal there, for each body. Returns how many fell.
func fall_on(target: Vector3, spread: float, hit: HitInfo, radius: float, time: float) -> int:
	_forget_the_dead()
	var count: int = _horde.bodies.force.lob_group(ids, target, spread, hit.damage, hit.source, time)
	FallingSky.book_landing(_horde, target, time, hit, count, radius)
	ids.clear()
	return count


func _forget_the_dead() -> void:
	for n in range(ids.size() - 1, -1, -1):
		var index: int = _horde.agents.find(ids[n])
		if index == -1 or _horde.agents.healths[index] <= 0.0:
			ids.remove_at(n)
