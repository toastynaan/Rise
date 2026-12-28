class_name AirMoves
extends Node
## What a press of the jump key does in the air. The first of these that is
## possible: kick off a wall, hop off a head, an extra jump.
##
## A child of Tech in the player, named "AirMoves". PlayerController calls
## step() in every physics tick, before anything else moves the player. The
## walls are in KickOff and the heads in HeadHop. The numbers are in
## MovementFeel.
##
## If nothing is possible the press waits in PlayerJump, so one that comes a
## moment too early still counts. Kicks and hops are tech: everyone has them,
## and they never add speed. Extra jumps are growth. Kicks and extra jumps
## start over when the feet touch the ground. Hops need a little longer there.

## An extra jump turns a running player who steers this far another way, in
## radians.
const _OTHER_WAY: float = 0.5
const _LEAST_STEERING: float = 0.3
## Faster than running by this much, a player is too fast to be turned.
const _TOO_FAST: float = 1.0

var _jumps_used: int = 0
var _kick_off: KickOff
var _head_hop: HeadHop
var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _walk: PlayerWalk = _player.get_node("Walk")
@onready var _jump: PlayerJump = _player.get_node("Jump")
@onready var _slide: PlayerSlide = _player.get_node("Slide")


func _ready() -> void:
	_kick_off = KickOff.new(_player)
	_head_hop = HeadHop.new(_player)


## Returns the speed over the ground the player goes on with. `flat` is what
## they have now. `steering` is where they steer, up to a length of 1.
func step(flat: Vector3, steering: Vector3, on_floor: bool, can_jump: bool) -> Vector3:
	_kick_off.note_flight(_get_lasting(flat))
	if on_floor:
		_touch_ground()
	elif can_jump and _jump.is_waiting():
		return _do_first_possible(flat, steering)
	return flat


## Where the player steers. For a moment after a kick, steering back into the
## wall does not count.
func hold_way(steering: Vector3, delta: float) -> Vector3:
	return _kick_off.hold_way(steering, delta)


## True if a press would kick off something right now. For SlideTip.
func has_wall() -> bool:
	return not _player.is_on_floor() and not _kick_off.find_wall(_player.get_move_direction()).is_empty()


## True if a press would hop off someone right now. For SlideTip.
func has_head() -> bool:
	return not _player.is_on_floor() and _head_hop.find_head(_player.velocity.slide(Vector3.UP)) != null


func _do_first_possible(flat: Vector3, steering: Vector3) -> Vector3:
	var wall: Dictionary = _kick_off.find_wall(steering)
	if not wall.is_empty():
		return _kick(wall, steering)
	var head: Foe = _head_hop.find_head(flat)
	if head != null:
		return _hop(head, flat)
	if _jumps_used < _jump.extra_jumps and not _is_about_to_land(flat):
		return _jump_again(flat, steering)
	return flat


func _kick(wall: Dictionary, steering: Vector3) -> Vector3:
	_jump.spring(_kick_off.get_height(_jump.jump_height))
	var flat: Vector3 = _kick_off.kick(wall, steering, _walk.run_speed)
	return _fly_on(PlayerTech.Move.KICK_OFF, wall["position"], flat)


func _hop(head: Foe, flat: Vector3) -> Vector3:
	_jump.spring(_head_hop.get_height(_jump.jump_height))
	var place: Vector3 = _head_hop.hop(head, flat)
	return _fly_on(PlayerTech.Move.HEAD_HOP, place, flat)


func _jump_again(flat: Vector3, steering: Vector3) -> Vector3:
	_jumps_used += 1
	_jump.spring(_jump.jump_height)
	return _fly_on(PlayerTech.Move.AIR_JUMP, _player.global_position, _turn(flat, steering))


## At running speed an extra jump goes where the player steers now.
func _turn(flat: Vector3, steering: Vector3) -> Vector3:
	if steering.length() < _LEAST_STEERING or flat.length() > _walk.run_speed + _TOO_FAST:
		return flat
	if flat.angle_to(steering) < _OTHER_WAY:
		return flat
	return steering.normalized() * flat.length()


func _fly_on(move: PlayerTech.Move, place: Vector3, flat: Vector3) -> Vector3:
	if _slide.is_coasting() or (move == PlayerTech.Move.KICK_OFF and flat.length() > _walk.run_speed):
		_slide.carry(flat)
	_player.tech.report(move, place, flat.normalized())
	return flat


func _touch_ground() -> void:
	_jumps_used = 0
	_kick_off.touch_ground()
	_head_hop.stand(get_physics_process_delta_time())


## The speed that is the player's own. What a dash gives for a moment does
## not count.
func _get_lasting(flat: Vector3) -> Vector3:
	if _slide.is_coasting():
		return flat
	return flat.limit_length(_walk.run_speed)


## True if the feet touch the ground while the press still waits. Then it
## becomes a normal jump, and no extra jump is spent.
func _is_about_to_land(flat: Vector3) -> bool:
	var fall: float = -_player.velocity.y
	if fall <= 0.0:
		return false
	var seconds: float = _jump.get_wait_left() - get_physics_process_delta_time()
	var way: Vector3 = flat * seconds + Vector3.DOWN * (fall + _feel.gravity * seconds * 0.5) * seconds
	var hit: KinematicCollision3D = KinematicCollision3D.new()
	return _player.test_move(_player.global_transform, way, hit) and hit.get_angle() <= _player.floor_max_angle
