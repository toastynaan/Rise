class_name SpearPin
extends RefCounted
## Impale: a spear that has gone through the toughest enemy and holds it, on the
## floor or against a wall close behind it. Used by spear_shot.gd.
##
##   var pin: SpearPin = SpearPin.new()
##   pin.start(shot, prey, flat_direction)
##   if not pin.hold(delta): it is over

const TIME: float = 2.0
## A body is driven into a wall no further behind it than this.
const _WALL_REACH: float = 3.0
const _KNOCK_FRICTION: float = 5.0
const _LEAN: float = 0.4

var _shot: Node3D
var _prey: Prey
var _way: Vector3
var _time: float = 0.0
var _horde: HordeSim


func start(shot: Node3D, prey: Prey, way: Vector3) -> void:
	_shot = shot
	_prey = prey
	_way = way
	_horde = HordeSim.find(shot)
	var index: int = prey.get_index()
	if index != -1 and _horde.bodies.hold(index, TIME):
		var push: float = _find_wall(prey.get_place()) * _KNOCK_FRICTION
		_horde.agents.knock_x[index] = way.x * push
		_horde.agents.knock_z[index] = way.z * push
	BloodSplash.hit(shot, prey.get_place() + Vector3.UP * prey.get_size(), way, 1.6)
	BloodFx.ring(shot, prey.get_place(), 1.2)
	Sfx.play(&"impact", -6.0)


## The spear stands slanted through the body, which leans back from it. Returns
## false once the time is up or the enemy is dead.
func hold(delta: float) -> bool:
	_time += delta
	if _time >= TIME or not _prey.is_alive():
		return false
	var place: Vector3 = _prey.get_place() + Vector3.UP * 0.8 * _prey.get_size()
	_shot.look_at_from_position(place, place + _way + Vector3.DOWN * 0.9)
	var index: int = _prey.get_index()
	if index != -1 and _horde.bodies.has(index, HordeBodies.Flag.HELD):
		_horde.agents.tilts[index] = _LEAN
	return true


## Meters to a wall right behind the prey. 0 when there is none.
func _find_wall(place: Vector3) -> float:
	var distance: float = 0.5
	while distance <= _WALL_REACH:
		if not _horde.nav.is_walkable_at(place + _way * distance):
			return distance + 0.5
		distance += 0.5
	return 0.0
