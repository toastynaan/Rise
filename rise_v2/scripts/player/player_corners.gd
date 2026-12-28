class_name PlayerCorners
extends Node
## Never a dead stop. A body that hits a trunk or a corner with its edge slips
## past and keeps its speed. A flat wall hit at a shallow angle turns the
## speed along it. Only a square hit stops the player.
##
## A child of Tech in the player, named "Corners". PlayerController calls
## get_past() after the body has moved. How far off the middle still counts as
## an edge is `corner_reach` in MovementFeel.
##
## To slip past, the body goes sideways as far as it could not go forward in
## this tick. So it never moves faster than the player already does, and it
## looks like flowing round the edge.

const _LEAST_SPEED: float = 1.0
## A way past is looked for in this many steps to each side.
const _STEPS: int = 5
## The way ahead must be free this far to count as a way past.
const _LOOK: float = 0.9
## Looking happens this far above the feet, so rough ground is not a wall.
const _LIFT: float = 0.1
## The body never slips to where the ground is further below than this.
const _DROP: float = 0.7
## Up to this much of the speed going into the wall is a shallow hit. 0.6 is
## an angle of 37 degrees.
const _SHALLOW: float = 0.6
## A wall that is still there this far along it is a flat wall, not a trunk.
const _WALL_LENGTH: float = 1.0

## True if the last move ended square against something.
var is_square_hit: bool = false

var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _slide: PlayerSlide = _player.get_node("Slide")


## Returns the speed over the ground the player goes on with. `wanted` is
## what they had before the move, without the crowd's push, and `left` is what
## the walls have left of it.
func get_past(wanted: Vector3, left: Vector3, delta: float) -> Vector3:
	is_square_hit = false
	var speed: float = wanted.length()
	if speed < _LEAST_SPEED or not _player.is_on_wall():
		return left
	var way: Vector3 = wanted / speed
	var wall: Vector3 = _find_wall(way)
	if wall == Vector3.ZERO:
		return left

	var is_shallow: bool = -wall.dot(way) < _SHALLOW
	var along: Vector3 = way.slide(wall).normalized()
	if is_shallow and _is_long(way, along):
		return _go_on(along * speed)
	var aside: Vector3 = _find_way_past(way, wall)
	if aside != Vector3.ZERO:
		_slip(aside, speed * delta)
		return _go_on(wanted)
	if is_shallow:
		return _go_on(along * speed)
	is_square_hit = true
	# On foot the move has done this already, but not in a slide. See
	# floor_block_on_wall in PlayerController.
	return _go_on(left - wall * minf(left.dot(wall), 0.0))


## Everyone who reads the player's velocity sees the speed that was kept.
func _go_on(flat: Vector3) -> Vector3:
	_player.velocity = Vector3(flat.x, _player.velocity.y, flat.z)
	return flat


## The way the wall in front faces, flat. Of several, the one that stands
## most in the way. Zero if nothing is in front.
func _find_wall(way: Vector3) -> Vector3:
	var found: Vector3 = Vector3.ZERO
	var most: float = 0.0
	for n in _player.get_slide_collision_count():
		var hit: KinematicCollision3D = _player.get_slide_collision(n)
		# One hit can touch the ground and a wall at once.
		for touch in hit.get_collision_count():
			if hit.get_angle(touch) <= _player.floor_max_angle:
				continue
			var facing: Vector3 = hit.get_normal(touch).slide(Vector3.UP).normalized()
			if -facing.dot(way) > most:
				most = -facing.dot(way)
				found = facing
	return found


## True if the wall goes on along its side.
func _is_long(way: Vector3, along: Vector3) -> bool:
	return _is_blocked(_get_eye().translated(along * _WALL_LENGTH), way * _WALL_LENGTH * 0.5)


## The shortest step to the side with a free way ahead. Zero if there is none.
func _find_way_past(way: Vector3, wall: Vector3) -> Vector3:
	var side: Vector3 = way.cross(Vector3.UP)
	# Away from the middle of a trunk first.
	if wall.dot(side) < 0.0:
		side = -side
	for step in _STEPS:
		var reach: float = _get_reach() * (step + 1) / _STEPS
		for aside: Vector3 in [side * reach, side * -reach]:
			if _is_free(_follow_ground(aside), _follow_ground(way) * _LOOK):
				return aside
	return Vector3.ZERO


## Less for a slide that could break what it hit.
func _get_reach() -> float:
	if _slide.is_sliding and _slide.get_speed() >= _feel.break_speed:
		return _feel.fast_corner_reach
	return _feel.corner_reach


func _is_free(aside: Vector3, ahead: Vector3) -> bool:
	var eye: Transform3D = _get_eye()
	if _is_blocked(eye, aside) or _is_blocked(eye.translated(aside), ahead):
		return false
	return not _player.is_on_floor() or _has_ground(eye.translated(aside))


## Ground to stand on, so the body never slips off an edge.
func _has_ground(from: Transform3D) -> bool:
	var hit: KinematicCollision3D = KinematicCollision3D.new()
	return _player.test_move(from, Vector3.DOWN * _DROP, hit) and hit.get_angle() <= _player.floor_max_angle


func _slip(aside: Vector3, distance: float) -> void:
	var gone: float = _player.get_position_delta().slide(Vector3.UP).length()
	var lost: float = clampf(distance - gone, 0.0, aside.length())
	_player.move_and_collide(_follow_ground(aside).normalized() * lost)


## The same way, along the slope the player stands on.
func _follow_ground(way: Vector3) -> Vector3:
	if not _player.is_on_floor():
		return way
	return way.slide(_player.get_floor_normal())


func _get_eye() -> Transform3D:
	return _player.global_transform.translated(Vector3.UP * _LIFT)


## True if a wall is in the way. Ground that can be walked on is none.
func _is_blocked(from: Transform3D, motion: Vector3) -> bool:
	var hit: KinematicCollision3D = KinematicCollision3D.new()
	return _player.test_move(from, motion, hit) and hit.get_angle() > _player.floor_max_angle
