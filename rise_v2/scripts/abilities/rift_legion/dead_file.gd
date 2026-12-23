class_name DeadFile
extends Node3D
## The single file of The Long March. Made by long_march.gd: set the values,
## then add it to the level.
##
## It leads the dead itself, so nothing can stop or hurt them. Each tramples
## whoever is in its way once and takes hold of up to two normal enemies.
## Those are killed as they are pulled through the far wall.

const _SPEED: float = 6.5
const _GAP: float = 0.26
const _HOLDS: int = 2
const _REACH: float = 1.35
const _HALF_WIDTH: float = 0.85
const _TEAR: float = 2.9
const _CHEST: Vector3 = Vector3(0.0, 1.3, 0.0)
const _LONGEST: float = 12.0
const _HOLD_HEIGHT: float = 0.35


class Walker:
	var summon: Summon
	var way: float
	var held: Array[int] = []


var army: ArmySim
var from: Vector3
var to: Vector3
var count: int = 8
var hit: HitInfo

## Enemies that left with them.
var taken_count: int = 0

var _age: float = 0.0
var _direction: Vector3
var _length: float
var _walkers: Array[Walker] = []
var _tramples: Array[CutOnce] = []


func _ready() -> void:
	_direction = RiftSpots.flat(to - from).normalized()
	_length = RiftSpots.flat_distance(from, to)
	var seconds: float = _length / _SPEED + _GAP * count
	SpaceTear.open(self, from + _CHEST, _direction, _TEAR, _GAP * count + 0.2)
	SpaceTear.open(self, to + _CHEST, -_direction, _TEAR, seconds + 0.2)
	for n in count:
		var summon: Summon = army.raise_passing(from, _LONGEST, &"the_long_march")
		if summon == null:
			break
		summon.is_led = true
		summon.set_state(Summon.State.HIDDEN)
		var walker: Walker = Walker.new()
		walker.summon = summon
		walker.way = -_GAP * _SPEED * n
		_walkers.append(walker)
		_tramples.append(CutOnce.new())
	Sfx.play(&"raise", -2.0)
	Sfx.play(&"well", -8.0)


func _exit_tree() -> void:
	for walker in _walkers:
		_let_go(walker)
		if is_instance_valid(army):
			army.dismiss(walker.summon)


func _physics_process(delta: float) -> void:
	_age += delta
	for n in range(_walkers.size() - 1, -1, -1):
		if not _walk(_walkers[n], _tramples[n], delta):
			_walkers.remove_at(n)
			_tramples.remove_at(n)
	if _walkers.is_empty() or _age > _LONGEST:
		queue_free()


## False once it has left the room.
func _walk(walker: Walker, trample: CutOnce, delta: float) -> bool:
	var summon: Summon = walker.summon
	if summon not in army.summons:
		_let_go(walker)
		return false
	walker.way += _SPEED * delta
	if walker.way < 0.0:
		return true
	if summon.state == Summon.State.HIDDEN:
		summon.set_state(Summon.State.STANDING)
		summon.previous_position = from
	var before: Vector3 = summon.position
	summon.position = RiftSpots.on_floor(army.horde, from + _direction * minf(walker.way, _length))
	summon.goal = summon.position
	summon.face(_direction)
	summon.walk_phase += _SPEED * delta * 2.4
	summon.arms = 0.6 if not walker.held.is_empty() else 0.0
	if walker.way >= _length:
		_leave(walker)
		return false
	trample.strip(self, before, summon.position, _HALF_WIDTH, hit, _direction)
	_grab(walker)
	_drag(walker)
	return true


func _grab(walker: Walker) -> void:
	if walker.held.size() >= _HOLDS:
		return
	var horde: HordeSim = army.horde
	for index in horde.query_circle(walker.summon.position, _REACH):
		if horde.status.rift.can_fold(index):
			walker.held.append(horde.agents.serials[index])
			horde.bodies.set_on_floor(index)
			if walker.held.size() >= _HOLDS:
				return


## One on each side, off its feet.
func _drag(walker: Walker) -> void:
	var side: Vector3 = _direction.cross(Vector3.UP)
	for n in range(walker.held.size() - 1, -1, -1):
		var index: int = army.horde.agents.find(walker.held[n])
		if index == -1:
			walker.held.remove_at(n)
			continue
		var place: Vector3 = walker.summon.position + side * (0.62 if n == 0 else -0.62) - _direction * 0.1
		if not army.horde.nav.is_walkable_at(place):
			place = walker.summon.position
		army.horde.bodies.carry(index, place + Vector3.UP * _HOLD_HEIGHT, 30.0)


func _leave(walker: Walker) -> void:
	var last: HitInfo = PortalShots.copy_hit(hit, 1.0)
	last.execute_below = 1.0
	last.force = 0.0
	for serial in walker.held:
		var index: int = army.horde.agents.find(serial)
		if index != -1:
			army.horde.damage_agent(index, last, _direction)
			taken_count += 1
	walker.held.clear()
	army.dismiss(walker.summon)
	RiftHoles.open(self, to, 0.7, 0.1)


func _let_go(walker: Walker) -> void:
	if not is_instance_valid(army) or not is_instance_valid(army.horde):
		return
	for serial in walker.held:
		var index: int = army.horde.agents.find(serial)
		if index != -1:
			army.horde.bodies.set_on_floor(index)
	walker.held.clear()
