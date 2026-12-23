class_name WolfTrail
extends RefCounted
## Finds where the Spirit of Winter runs: to and fro on the opposite side of
## the nearest crowd from the player, at most FURTHEST meters away. It runs
## round the player, never through the camera's view of them.

const FURTHEST: float = 14.5
const _CROWD_REACH: float = 12.0
const _CROWD_RADIUS: float = 3.0
const _LOOK_EVERY: float = 0.3
const _BEYOND: float = 2.4
const _SWING: float = 4.6
const _SWING_SPEED: float = 1.5
const _NO_CROWD_GAP: float = 9.0
const _SPEED: float = 12.5
const _LEAST_SPEED: float = 6.0

var _player: PlayerController
var _horde: HordeSim
var _crowd: Vector3 = Vector3.INF
var _look_wait: float = 0.0
var _age: float = 0.0


func start(player: PlayerController, horde: HordeSim) -> void:
	_player = player
	_horde = horde


func get_velocity(place: Vector3, velocity: Vector3, size: float, delta: float) -> Vector3:
	_age += delta
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = _LOOK_EVERY
		_find_crowd()
	var gap: Vector3 = RiftSpots.flat(get_goal(size) - place)
	var wish: Vector3 = gap.normalized() * clampf(gap.length() * 3.0, _LEAST_SPEED, _SPEED + size)
	wish += _keep_clear(place, size)
	return velocity.lerp(wish.limit_length(_SPEED + 4.0), minf(5.0 * delta, 1.0))


## The middle of its beat, or a place to either side of it.
func get_goal(size: float) -> Vector3:
	var here: Vector3 = _player.global_position
	var away: Vector3 = _get_camera_way()
	var base: Vector3 = here + away * _NO_CROWD_GAP
	if _crowd.is_finite():
		if RiftSpots.flat_distance(_crowd, here) > 1.0:
			away = RiftSpots.flat(_crowd - here).normalized()
		base = _crowd + away * (_BEYOND + size)
	var goal: Vector3 = base + away.cross(Vector3.UP) * sin(_age * _SWING_SPEED) * _SWING
	goal = here + RiftSpots.flat(goal - here).limit_length(FURTHEST)
	# Not inside a wall: back toward the player.
	for n in 6:
		if _horde.nav.is_walkable_at(goal):
			break
		goal = goal.lerp(here, 0.2)
	return goal


## A step over the floor. It is a spirit, and pillars do not stop it.
func step(place: Vector3, velocity: Vector3, delta: float) -> Vector3:
	var next: Vector3 = place + RiftSpots.flat(velocity) * delta
	next.y = place.y
	if _horde.nav.is_walkable_at(next):
		next.y = move_toward(place.y, _horde.nav.height_at(next), 9.0 * delta)
	return next


func _find_crowd() -> void:
	var found: Vector3 = Targeting.densest(_player, _player.global_position, _CROWD_REACH, _CROWD_RADIUS)
	if not Targeting.found(found) or RiftSpots.flat_distance(found, _player.global_position) > FURTHEST:
		_crowd = Vector3.INF
	elif not _crowd.is_finite() or _crowd.distance_to(found) > 8.0:
		_crowd = found
	else:
		_crowd = _crowd.lerp(found, 0.35)


## Pushes it off the player, and off the line from the camera to them.
func _keep_clear(place: Vector3, size: float) -> Vector3:
	var here: Vector3 = _player.global_position
	var camera: Camera3D = _player.get_viewport().get_camera_3d()
	var nearest: Vector3 = here
	if camera != null:
		var flat_camera: Vector3 = Vector3(camera.global_position.x, here.y, camera.global_position.z)
		nearest = Geometry3D.get_closest_point_to_segment(Vector3(place.x, here.y, place.z), flat_camera, here)
	var away: Vector3 = RiftSpots.flat(place - nearest)
	var room: float = 2.6 + size
	if away.length() >= room or away.length() < 0.01:
		return Vector3.ZERO
	return away.normalized() * (room - away.length()) * 9.0


func _get_camera_way() -> Vector3:
	return SkillAim.get_flat_direction(_player)
