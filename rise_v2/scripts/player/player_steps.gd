class_name PlayerSteps
extends Node
## Low things do not stop the player. A curb, a stair or a flat stone up to
## `step_height` (MovementFeel) is stepped onto at full speed. In the air the
## same helps a jump that comes up a little short.
##
## A child of Tech in the player, named "Steps". PlayerController calls climb()
## when the move has ended at a wall, and soften() when the feet have followed
## the ground. The body moves at once, and what is seen of it follows softly.
## See RisenBody.catch_up().

const _LEAST_SPEED: float = 1.0
## The body must fit this far onto the step, in meters. Its own radius is 0.4 and
## its foot is round, so it then stands on the edge and walks on by itself.
const _ONTO: float = 0.2
## Less than this is no step but rough ground.
const _LEAST_RISE: float = 0.03
## The feet have taken a step if they went up or down by this much more than on
## a slope of 45 degrees, in meters.
const _LEAST_STEP: float = 0.08
## Rising faster than this in m/s, the jump gets there by itself.
const _RISING: float = 2.0

## This far past the edge the feet stand on the step, in meters.
const _PAST_EDGE: float = 0.45

## Where the player last stepped onto something.
var _edge: Vector3 = Vector3.INF
var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _body: RisenBody = _player.get_node("VisualRoot/Body") as RisenBody


## Steps onto what the player ran into. `wanted` is the speed over the ground
## before the move. False if it is too high, or if nothing is there.
func climb(wanted: Vector3) -> bool:
	if wanted.length() < _LEAST_SPEED or not _player.is_on_wall() or _player.velocity.y > _RISING or _will_break(wanted):
		return false
	var up: Vector3 = Vector3.UP * _feel.step_height
	var onto: Vector3 = wanted.normalized() * _ONTO
	var here: Transform3D = _player.global_transform
	if _player.test_move(here, up) or _player.test_move(here.translated(up), onto):
		return false
	var ground: KinematicCollision3D = KinematicCollision3D.new()
	if not _player.test_move(here.translated(up + onto), -up, ground):
		return false
	var rise: float = _feel.step_height - ground.get_travel().length()
	if rise < _LEAST_RISE or ground.get_angle() > _player.floor_max_angle:
		return false
	_player.global_position += onto + Vector3.UP * rise
	_player.velocity = Vector3(wanted.x, 0.0, wanted.z)
	_player.floor_snap_length = GroundGrip.SNAP
	_player.apply_floor_snap()
	_edge = _player.global_position
	_body.catch_up(onto + Vector3.UP * rise)
	return true


## Which way the ground faces that the player slides on. On the edge of a step
## the round foot touches a corner, which looks like a steep hill but is none.
func get_ground_normal() -> Vector3:
	if (_player.global_position - _edge).slide(Vector3.UP).length() < _PAST_EDGE:
		return Vector3.UP
	return _player.get_floor_normal()


## Call after a move on the ground from `before`. A step down is softened too.
func soften(before: Vector3) -> void:
	var way: Vector3 = _player.global_position - before
	if absf(way.y) > _LEAST_STEP + way.slide(Vector3.UP).length():
		_body.catch_up(Vector3.UP * way.y)


## A slide this fast goes through what can break, and not over it.
func _will_break(wanted: Vector3) -> bool:
	if not _player.slide.is_sliding or wanted.length() < _feel.break_speed:
		return false
	var body: Node = _player.get_last_slide_collision().get_collider() as Node
	return body != null and body.is_in_group(BreakableWall.WALL_GROUP)
