class_name KickOff
extends RefCounted
## Kicking off trees and walls: which one is close enough, where the kick
## sends the player, and how high.
##
## Used by AirMoves. The numbers are in MovementFeel.
##
## The player has often just hit the wall and lost their speed. So the best
## speed of the last moment is remembered, and the kick gives it back in the
## new direction. It never adds any, except up to running speed.

## A wall must reach at least this far above the feet, in meters.
const _HIP: float = 0.9
const _BODY_RADIUS: float = 0.4
## Walls are looked for in this many directions. Then the nearest point of
## the wall that was found is closed in on, in this many steps.
const _DIRECTIONS: int = 24
const _CLOSER_STEPS: int = 3
## A wall that lies the way the player moves or steers may be this much
## further away than another one, in meters.
const _PREFERENCE: float = 0.4
## The share of a kick that always goes straight away from the wall. 0.35 is
## an angle of 20 degrees.
const _LEAST_OFF: float = 0.35
## Steering along the wall counts, and this little bit into it.
const _MOST_INTO: float = 0.2

## Kicks since the player was last on the ground.
var _count: int = 0
var _ground_height: float = 0.0
## The wall of the last kick, and the way it faces.
var _last_wall: int = 0
var _last_off: Vector3 = Vector3.ZERO
## The speed over the ground in each of the last ticks, the newest at the end.
var _flights: Array[Vector3] = []
## The way of the last kick, and for how long steering back does not count.
var _way: Vector3 = Vector3.ZERO
var _hold_left: float = 0.0
var _feel: MovementFeel = MovementFeel.get_feel()
var _player: PlayerController


func _init(player: PlayerController) -> void:
	_player = player


## Call in every tick with the speed over the ground.
func note_flight(flat: Vector3) -> void:
	_flights.append(flat)
	if _flights.size() > roundi(_feel.kick_memory * Engine.physics_ticks_per_second):
		_flights.pop_front()


func touch_ground() -> void:
	_count = 0
	_last_wall = 0
	_hold_left = 0.0
	_ground_height = _player.global_position.y


## The wall a kick would use, as intersect_ray() describes it. Empty if there
## is none.
func find_wall(steering: Vector3) -> Dictionary:
	if _count >= _feel.kick_shares.size():
		return {}
	var flight: Vector3 = _get_best_flight()
	var first: Vector3 = Vector3.FORWARD
	if flight.length() > 0.1:
		first = flight.normalized()
	var best_way: Vector3 = Vector3.ZERO
	var best: Dictionary = {}
	var least: float = INF
	for n in _DIRECTIONS:
		var way: Vector3 = first.rotated(Vector3.UP, TAU * n / _DIRECTIONS)
		var wall: Dictionary = _look(way)
		if wall.is_empty():
			continue
		var liking: float = maxf(way.dot(first), way.dot(steering))
		var score: float = _get_distance(wall) - maxf(liking, 0.0) * _PREFERENCE
		if score < least:
			least = score
			best = wall
			best_way = way
	if best.is_empty():
		return {}
	return _get_nearest_point(best, best_way)


## Meters the next kick goes up. Less with every kick, and never far above
## the ground the player last stood on, so that two walls are no ladder.
func get_height(jump_height: float) -> float:
	var most: float = _ground_height + _feel.kick_ceiling - _player.global_position.y
	return clampf(jump_height * _feel.kick_shares[_count], 0.0, maxf(most, 0.0))


## Returns the speed over the ground after the kick.
func kick(wall: Dictionary, steering: Vector3, run_speed: float) -> Vector3:
	var flight: Vector3 = _get_best_flight()
	_count += 1
	_last_wall = wall["collider_id"]
	_last_off = _get_off(wall)
	_way = _choose_way(_last_off, flight, steering)
	_hold_left = _feel.kick_hold
	_flights.clear()
	return _way * maxf(flight.length(), run_speed)


func hold_way(steering: Vector3, delta: float) -> Vector3:
	if _hold_left <= 0.0:
		return steering
	_hold_left -= delta
	if steering.dot(_last_off) >= _LEAST_OFF:
		return steering
	return _way


## Where the player steers, if that is not into the wall. If it is, the way
## they came, mirrored.
func _choose_way(off: Vector3, flight: Vector3, steering: Vector3) -> Vector3:
	var way: Vector3 = steering.normalized()
	if way == Vector3.ZERO or way.dot(off) < -_MOST_INTO:
		way = flight.normalized()
		if way.dot(off) < 0.0:
			way = way.bounce(off)
	if way.dot(off) >= _LEAST_OFF:
		return way
	# Too close along the wall. Turned a little away from it.
	var along: Vector3 = way.slide(off).normalized()
	return (along * sqrt(1.0 - _LEAST_OFF * _LEAST_OFF) + off * _LEAST_OFF).normalized()


func _get_best_flight() -> Vector3:
	var best: Vector3 = Vector3.ZERO
	for flight in _flights:
		if flight.length_squared() >= best.length_squared():
			best = flight
	return best


## A direction that is a little off finds a point on the side of a trunk. The
## nearest point is the one that faces the player.
func _get_nearest_point(wall: Dictionary, way: Vector3) -> Dictionary:
	var turn: float = TAU / _DIRECTIONS
	for step in _CLOSER_STEPS:
		turn *= 0.5
		var middle: Vector3 = way
		for side: float in [-turn, turn]:
			var other_way: Vector3 = middle.rotated(Vector3.UP, side)
			var other: Dictionary = _look(other_way)
			if not other.is_empty() and _get_distance(other) < _get_distance(wall):
				wall = other
				way = other_way
	return wall


## The wall in this direction, if it can be kicked now.
func _look(way: Vector3) -> Dictionary:
	var hip: Vector3 = _player.global_position + Vector3.UP * _HIP
	var end: Vector3 = hip + way * (_BODY_RADIUS + _feel.kick_reach)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(hip, end, _player.collision_mask, [_player.get_rid()])
	var hit: Dictionary = _player.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or absf(hit["normal"].y) >= cos(_player.floor_max_angle):
		return {}
	# Never the same one twice in a row. The other side of a room may be a part
	# of the same body, and is another wall.
	if hit["collider_id"] == _last_wall and _get_off(hit).dot(_last_off) > 0.0:
		return {}
	return hit


func _get_distance(wall: Dictionary) -> float:
	return (wall["position"] - _player.global_position).slide(Vector3.UP).length()


## Straight away from the wall, flat.
func _get_off(wall: Dictionary) -> Vector3:
	return (wall["normal"] as Vector3).slide(Vector3.UP).normalized()
