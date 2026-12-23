class_name BloodNeedles
extends Node3D
## Every needle of blood in the level, at most 40 at once.
##
## A needle hangs in the air for a moment, then flies at the nearest enemy
## that no other needle is after, and wounds it.
##
##   var needles: BloodNeedles = BloodNeedles.of(self)
##   needles.throw(chest, 3, hit)          returns how many there was room for
##   needles.gather(node, get_place)       from now on they fly to `node`
##   needles.take_gathered()               uses those up and ends the gathering
##
## of() makes the node in the level the first time it is asked for.

enum State { FREE, HANGING, FLYING, GATHERING, GATHERED }

const CAPACITY: int = 40
const HANG_TIME: float = 0.32
const _GROUP: StringName = &"blood_needles"
const _SPEED: float = 25.0
const _GATHER_SPEED: float = 20.0
const _RANGE: float = 12.0
const _LONGEST_FLIGHT: float = 1.2
const _REACH: float = 0.45
## Needles that may look for a target in one tick.
const _LAUNCHES_PER_TICK: int = 6
const _SPRAYS_PER_TICK: int = 3
const _DRAG: float = 7.0
const _CHEST: float = 1.05
## Whoever was just struck is left out for so many ticks.
const _SPARED_TICKS: int = 30


class Needle:
	var state: State = State.FREE
	var place: Vector3
	var before: Vector3
	var way: Vector3 = Vector3.FORWARD
	var velocity: Vector3
	var time: float
	var prey: Prey
	var hit: HitInfo


var _needles: Array[Needle] = []
var _batch: MultiMesh
var _horde: HordeSim
## Where needles gather, and a function that turns a number from 0 to 39
## into a place in the level.
var _gatherer: Node3D
var _get_place: Callable
## The tick each enemy was last struck on, by key.
var _struck: Dictionary = {}


static func of(source: Node) -> BloodNeedles:
	var found: BloodNeedles = source.get_tree().get_first_node_in_group(_GROUP) as BloodNeedles
	if found == null:
		found = BloodNeedles.new()
		Level.of(source).add_child(found)
	return found


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	for n in CAPACITY:
		_needles.append(Needle.new())
	_batch = PooledBatch.add_to(self, CrimsonShapes.get_needle(), BloodLook.liquid(0.0, 0.0, 2.2), CAPACITY, false)


## Makes up to `count` needles burst out of `place`. `way` gives them a
## common direction. They hang for `hang` seconds.
func throw(place: Vector3, count: int, hit: HitInfo, way: Vector3 = Vector3.ZERO, hang: float = HANG_TIME) -> int:
	var made: int = 0
	for needle in _needles:
		if made >= count:
			break
		if needle.state != State.FREE:
			continue
		made += 1
		needle.state = State.HANGING
		needle.place = place
		needle.before = place
		needle.velocity = way * 4.0 + Vector3(randf_range(-6.0, 6.0), randf_range(3.0, 9.0), randf_range(-6.0, 6.0))
		needle.way = needle.velocity.normalized()
		needle.time = hang * randf_range(0.8, 1.4)
		needle.hit = hit
		needle.prey = null
	return made


func get_count() -> int:
	var count: int = 0
	for needle in _needles:
		count += int(needle.state != State.FREE)
	return count


func gather(gatherer: Node3D, get_place: Callable) -> void:
	_gatherer = gatherer
	_get_place = get_place


## How many have arrived at the gatherer.
func get_gathered() -> int:
	var count: int = 0
	for needle in _needles:
		count += int(needle.state == State.GATHERED)
	return count


## Takes the gathered needles, and those on their way there.
func take_gathered() -> int:
	var count: int = 0
	for needle in _needles:
		if needle.state == State.GATHERED or needle.state == State.GATHERING:
			needle.state = State.FREE
			count += 1
	_gatherer = null
	return count


func _physics_process(delta: float) -> void:
	var launches: int = 0
	var sprays: int = 0
	var is_gathering: bool = is_instance_valid(_gatherer)
	for n in CAPACITY:
		var needle: Needle = _needles[n]
		if needle.state == State.FREE:
			continue
		needle.before = needle.place
		needle.time -= delta
		match needle.state:
			State.HANGING:
				needle.velocity *= maxf(1.0 - _DRAG * delta, 0.0)
				needle.place += needle.velocity * delta
				if needle.time <= 0.0 and is_gathering:
					needle.state = State.GATHERING
				elif needle.time <= 0.0 and launches < _LAUNCHES_PER_TICK:
					launches += 1
					_launch(needle)
			State.FLYING:
				if _fly(needle, delta):
					sprays += 1
					if sprays <= _SPRAYS_PER_TICK:
						BloodFx.spray(self, needle.place, needle.way, 0.7)
			State.GATHERING, State.GATHERED:
				if not is_gathering:
					needle.state = State.HANGING
					needle.time = 0.0
					continue
				var goal: Vector3 = _get_place.call(n)
				var gap: Vector3 = goal - needle.place
				if needle.state == State.GATHERED or gap.length() <= _GATHER_SPEED * 1.5 * delta:
					needle.state = State.GATHERED
					needle.place = goal
					needle.way = -_gatherer.global_basis.z.normalized()
				else:
					needle.way = gap.normalized()
					needle.place += needle.way * _GATHER_SPEED * delta


func _process(_delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var shown: int = 0
	for needle in _needles:
		if needle.state == State.FREE:
			continue
		var length: float = 0.75
		if needle.state == State.FLYING:
			length = 1.5
		var up: Vector3 = Vector3.UP if absf(needle.way.y) < 0.98 else Vector3.RIGHT
		var turn: Basis = Basis.looking_at(needle.way, up).scaled_local(Vector3(1.0, 1.0, length))
		_batch.set_instance_transform(shown, Transform3D(turn, needle.before.lerp(needle.place, fraction)))
		_batch.set_instance_color(shown, Color.WHITE)
		shown += 1
	_batch.visible_instance_count = shown


## Finds the needle an enemy. With nobody in reach it drops to the floor.
func _launch(needle: Needle) -> void:
	var taken: Dictionary = {}
	for other in _needles:
		if other.state == State.FLYING and other.prey != null:
			taken[other.prey.key] = true
	var now: int = Engine.get_physics_frames()
	for key: int in _struck.keys():
		if now - int(_struck[key]) < _SPARED_TICKS:
			taken[key] = true
		else:
			_struck.erase(key)
	var feet: Vector3 = needle.place
	feet.y = _horde.nav.height_at(feet)
	needle.prey = Prey.nearest(self, feet, _RANGE, taken)
	if needle.prey == null:
		needle.prey = Prey.nearest(self, feet, _RANGE)
	needle.state = State.FLYING
	needle.time = _LONGEST_FLIGHT
	if needle.prey == null:
		needle.way = Vector3.DOWN


## Returns true when the needle struck somebody.
func _fly(needle: Needle, delta: float) -> bool:
	var step: float = _SPEED * delta
	if needle.prey != null and needle.prey.is_alive():
		var gap: Vector3 = needle.prey.get_place() + Vector3.UP * _CHEST * needle.prey.get_size() - needle.place
		needle.way = gap.normalized()
		if gap.length() <= step + _REACH:
			needle.place += gap
			needle.state = State.FREE
			_struck[needle.prey.key] = Engine.get_physics_frames()
			needle.prey.strike(needle.hit, needle.way.slide(Vector3.UP).normalized())
			return true
	needle.place += needle.way * step
	if needle.time <= 0.0 or needle.place.y < _horde.nav.height_at(needle.place):
		needle.state = State.FREE
	return false
