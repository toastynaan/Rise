class_name SidewaysFall
extends Node3D
## One enemy for which gravity goes sideways. It falls along the ground, faster and
## faster, and hurts whom it falls into. It lands on a wall, or drops when gravity
## turns back.
##
## Made in code by horizontal_gravity.gd. Set the values below, then add it to the level.

const _START_SPEED: float = 3.0
const _PULL: float = 34.0
const _MOST_SPEED: float = 27.0
const _HEIGHT: float = 0.9
const _REACH: float = 1.0
## The physics layers it lands on: floors, walls and rocks, and trees.
const _SOLID_LAYERS: int = 1 | 32
const _WALL_RADIUS: float = 2.5
const _RING_GAP: float = 2.2
const _TUMBLE: float = 7.0
const _LONGEST: float = 3.0

var serial: int = -1
var way: Vector3 = Vector3.FORWARD
var hit: HitInfo
var pierce: int = 1
var distance: float = 10.0
## How many times as hard a landing on a wall hurts those around it. 0 is off.
var wall_scale: float = 0.0

var _horde: HordeSim
var _speed: float = _START_SPEED
var _fallen: float = 0.0
var _since_ring: float = 0.0
var _age: float = 0.0
## Everyone it has fallen into.
var _struck: Dictionary = {}


func _ready() -> void:
	_horde = HordeSim.find(self)
	_struck[serial] = true
	var index: int = _horde.agents.find(serial)
	if index == -1:
		queue_free()
		return
	var place: Vector3 = _horde.get_agent_position(index) + Vector3.UP
	AirRings.open(self, place, way, 1.3, 0.5, 0.25)
	SlashStrokes.draw(self, place, way, 2.2, 0.06, 0.2, Schools.School.FORCE)


func _physics_process(delta: float) -> void:
	_age += delta
	var index: int = _horde.agents.find(serial)
	if index == -1 or _age > _LONGEST:
		queue_free()
		return
	var place: Vector3 = _horde.get_agent_position(index)
	_speed = minf(_speed + _PULL * delta, _MOST_SPEED)
	var step: float = _speed * delta
	if _is_blocked(place, step):
		_land_on_wall(index, place)
		return
	var goal: Vector3 = place + way * step
	goal.y = _horde.nav.height_at(goal) + _HEIGHT
	_horde.bodies.carry(index, goal, _MOST_SPEED)
	_horde.agents.spins[index] = _TUMBLE
	_fallen += step
	_since_ring += step
	if _since_ring >= _RING_GAP:
		_since_ring = 0.0
		AirRings.open(self, place + Vector3.UP, way, 0.4, 1.1, 0.3, 0.7)
	if _strike_near(place) or _fallen >= distance:
		_drop(index)


## Hurts those in its way. True once it has fallen into as many as it can.
func _strike_near(place: Vector3) -> bool:
	for other in _horde.query_circle(place, _REACH):
		var key: int = _horde.agents.serials[other]
		if _struck.has(key):
			continue
		_struck[key] = true
		pierce -= 1
		_horde.damage_agent(other, hit, way)
		AirRings.open(self, place + Vector3.UP, way, 0.3, 1.2, 0.24)
		if pierce <= 0:
			return true
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(place) <= enemy.radius + _REACH:
			enemy.take_hit(hit, way)
			return true
	return false


func _is_blocked(place: Vector3, step: float) -> bool:
	var chest: Vector3 = place + Vector3.UP * 0.6
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(chest, chest + way * (step + 0.6), _SOLID_LAYERS)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty() or not _horde.nav.is_walkable_at(place + way * (step + 0.3))


func _land_on_wall(index: int, place: Vector3) -> void:
	AirRings.open(self, place + Vector3.UP, way, 0.4, 2.0, 0.32)
	DustClouds.puff(self, place + Vector3.UP, 1.0)
	Sfx.play(&"impact", -4.0)
	_drop(index)
	if wall_scale <= 0.0:
		return
	hit.damage *= wall_scale
	Hits.circle(self, place, _WALL_RADIUS, hit)
	GameEvents.camera_shake_requested.emit(0.15)


## Gravity turns back. The fall has hurt it.
func _drop(index: int) -> void:
	_horde.bodies.let_go(index)
	_horde.damage_agent(index, hit, way)
	queue_free()
