class_name CradleWave
extends Node3D
## A blow that passes from body to body through a packed crowd, like the
## balls of a Newton's cradle. Bodies along the way are knocked down. The
## last in each line is thrown across the room.
##
## Made in code by Kinetic Explosion: set `hit`, add it to the level where
## the blow starts, then call reach_out().

## Bodies this close pass the blow on, in meters.
const _LINK: float = 1.5
const _START_RADIUS: float = 3.0
const _MAX_BODIES: int = 80
## Bodies thrown one by one at once. The rest only fall.
const _MAX_THROWN: int = 12
const _STEP_TIME: float = 0.045
const _MAX_BEAMS: int = 30
const _HEIGHT: Vector3 = Vector3(0.0, 1.0, 0.0)

var hit: HitInfo

## One rank for each step the blow takes: the serials of its bodies.
var _ranks: Array[Array] = []
## Serials of the bodies with nobody behind them.
var _last: Dictionary = {}
## Where the blow came from for each body, by serial.
var _came_from: Dictionary = {}
var _next_rank: int = 0
var _wait: float = 0.0
var _beams: int = 0
var _thrown: int = 0
var _horde: HordeSim


## Works out the path of the blow. Returns false if the crowd is too thin
## to pass it on.
func reach_out() -> bool:
	_horde = HordeSim.find(self)
	if _horde == null:
		queue_free()
		return false
	var agents: HordeAgents = _horde.agents
	var front: Array = []
	for index in _horde.query_circle(global_position, _START_RADIUS):
		front.append(agents.serials[index])
		_came_from[agents.serials[index]] = global_position
	while not front.is_empty() and _came_from.size() < _MAX_BODIES:
		_ranks.append(front)
		front = _find_next(front)
	if _ranks.size() < 3:
		queue_free()
		return false
	return true


## The bodies behind `front`, further from the middle than it.
func _find_next(front: Array) -> Array:
	var agents: HordeAgents = _horde.agents
	var next: Array = []
	for serial: int in front:
		var place: Vector3 = agents.positions[agents.find(serial)]
		var distance: float = place.distance_to(global_position)
		var passed_on: bool = false
		for other in _horde.query_circle(place, _LINK):
			if agents.positions[other].distance_to(global_position) < distance + 0.3:
				continue
			passed_on = true
			var other_serial: int = agents.serials[other]
			if not _came_from.has(other_serial) and _came_from.size() < _MAX_BODIES:
				_came_from[other_serial] = place
				next.append(other_serial)
		if not passed_on:
			_last[serial] = true
	return next


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _STEP_TIME
	# The blast itself deals with the first rank.
	_next_rank += 1
	if _next_rank >= _ranks.size():
		queue_free()
		return
	for serial: int in _ranks[_next_rank]:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_strike(index, serial)
	Sfx.play(&"impact", -8.0)


func _strike(index: int, serial: int) -> void:
	var place: Vector3 = _horde.get_agent_position(index)
	var from: Vector3 = _came_from[serial]
	var away: Vector3 = place - global_position
	away.y = 0.0
	away = away.normalized()
	if _beams < _MAX_BEAMS:
		_beams += 1
		ForceFx.beam(self, from + _HEIGHT, place + _HEIGHT, 0.12)
	var flies: bool = (_last.has(serial) or _next_rank == _ranks.size() - 1) and _thrown < _MAX_THROWN
	hit.throws = flies
	var force: float = hit.force
	if not flies:
		hit.force = 2.0
	_horde.damage_agent(index, hit, away)
	hit.force = force
	if flies:
		_thrown += 1
	elif _horde.get_agent_health(index) > 0.0:
		_horde.bodies.put_down(index)
