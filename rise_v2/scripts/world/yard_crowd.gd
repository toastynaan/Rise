class_name YardCrowd
extends Node
## Enemies that stand where they are put and never attack: something to hop
## over and to slide through. For the movement yard.
##
## Add to the level as a Node and fill `spots`. It expects a HordeSim.
##
## Each one is held in place with HordeBodies.hold(), like a grappled enemy,
## so it can still be hit, thrown and killed. One that was killed, hurt for
## good or moved from its spot is replaced after a few seconds.

## The Crawler, the smallest enemy. See EnemyRoster.
const _TYPE: int = 0
## Held for this long in seconds, which is for ever. The guard takes the
## time back, so one that was thrown can be held again at once.
const _HOLD: float = 36000.0
## Further from its spot than this it is replaced, in meters.
const _LOOSE: float = 0.6
## Nobody appears this close to the player.
const _CLEAR: float = 2.5
## What is left of a wait that is over.
const _DUE: float = 0.01
const _BROKEN: int = HordeBodies.Flag.MAIMED | HordeBodies.Flag.FELLED | HordeBodies.Flag.FLYING | HordeBodies.Flag.HANGING

@export var spots: PackedVector3Array = PackedVector3Array()
## They look toward this place.
@export var looks_at: Vector3 = Vector3.ZERO
## Seconds until a missing one is back, at least and at most.
@export var least_wait: float = 3.0
@export var most_wait: float = 5.0

## Who stands on each spot, as a number that never changes. See HordeAgents.
var _serials: PackedInt32Array = PackedInt32Array()
## Seconds until each spot is filled again. 0 while all is well.
var _waits: PackedFloat32Array = PackedFloat32Array()
var _horde: HordeSim


func _ready() -> void:
	_serials.resize(spots.size())
	_waits.resize(spots.size())


func _physics_process(delta: float) -> void:
	if _horde == null:
		_horde = HordeSim.find(self)
	if not _horde.is_running():
		return
	if _serials.count(0) == spots.size():
		_fill_all()
	for spot in spots.size():
		_look_after(spot, delta)


func _fill_all() -> void:
	for spot in spots.size():
		_fill(spot)


func _look_after(spot: int, delta: float) -> void:
	var index: int = _horde.agents.find(_serials[spot])
	if index != -1:
		_hold(index)
		if _is_fine(index, spot):
			_waits[spot] = 0.0
			return
	if _waits[spot] == 0.0:
		_waits[spot] = randf_range(least_wait, most_wait)
	_waits[spot] = maxf(_waits[spot] - delta, _DUE)
	if _waits[spot] > _DUE or _is_player_near(spots[spot]):
		return
	if index != -1:
		_horde.take_out(index)
	_fill(spot)
	DustClouds.puff(self, spots[spot] + Vector3.UP * 0.6, 0.5)


func _fill(spot: int) -> void:
	_waits[spot] = 0.0
	if not _horde.spawn(_TYPE, spots[spot]):
		return
	var index: int = _horde.get_count() - 1
	var way: Vector3 = looks_at - spots[spot]
	_horde.agents.yaws[index] = atan2(-way.x, -way.z) + randf_range(-0.5, 0.5)
	# Both feet on the ground, not halfway through a step.
	_horde.agents.walk_phases[index] = 0.0
	_serials[spot] = _horde.agents.serials[index]
	_hold(index)


func _hold(index: int) -> void:
	if not _horde.bodies.has(index, HordeBodies.Flag.HELD):
		_horde.bodies.hold(index, _HOLD, -_HOLD)


func _is_fine(index: int, spot: int) -> bool:
	if _horde.agents.body_flags[index] & _BROKEN:
		return false
	return _horde.get_agent_position(index).distance_to(spots[spot]) < _LOOSE


func _is_player_near(place: Vector3) -> bool:
	return PlayerController.find(self).global_position.distance_to(place) < _CLEAR
