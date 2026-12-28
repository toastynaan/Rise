class_name PlayerLanding
extends Node
## Clean landings: press slide just as the feet touch the ground, and the
## slide starts with a push.
##
## A child of Tech in the player, named "Landing". PlayerController calls
## after_move() every physics tick. The numbers are in MovementFeel.
##
## Only a press counts, a little before or after the landing. Holding the key
## down does not. In a row the pushes get smaller, so that hopping over flat
## ground never keeps the speed up. The row starts over when the player lands
## or stands with no speed left from a slide.
##
## Every landing also costs a share of the speed above running speed, clean or
## not, so that hopping always fades. Not where the ground falls away: a hill
## gives speed.

## A shorter time in the air is a bump in the ground, in seconds.
const _LEAST_AIR: float = 0.2
## Ground that falls away by this much along the way is a hill, in meters for
## each meter. 0.05 is an angle of 3 degrees.
const _DOWNHILL: float = 0.05

var _air_time: float = 0.0
var _since_landing: float = 0.0
var _since_press: float = 0.0
## True from a landing until it was clean, or until it is too late for that.
var _is_open: bool = false
var _in_a_row: int = 0
var _feel: MovementFeel = MovementFeel.get_feel()

@onready var _player: PlayerController = $"../.." as PlayerController
@onready var _slide: PlayerSlide = _player.get_node("Slide")
@onready var _walk: PlayerWalk = _player.get_node("Walk")


func _ready() -> void:
	# No press yet, so the first landing is not clean by accident.
	_since_press = _feel.clean_landing_window * 2.0
	_slide.pressed.connect(func() -> void: _since_press = 0.0)


## Call after the body has moved.
func after_move(delta: float) -> void:
	_since_press += delta
	_since_landing += delta
	if _player.is_on_floor():
		_touch_ground()
	else:
		_air_time += delta
	if not _is_open:
		return
	if _slide.is_sliding and absf(_since_press - _since_landing) <= _feel.clean_landing_window:
		_push()
	elif _since_landing > _feel.clean_landing_window + delta:
		_is_open = false


func _touch_ground() -> void:
	if _air_time > _LEAST_AIR:
		_since_landing = 0.0
		_is_open = true
		_lose_speed()
	_air_time = 0.0
	if not _slide.is_coasting():
		_in_a_row = 0


func _lose_speed() -> void:
	var surplus: float = _slide.get_speed() - _walk.run_speed
	if not _slide.is_coasting() or surplus <= 0.0:
		return
	if _player.get_floor_normal().dot(_slide.get_flat_velocity().normalized()) < _DOWNHILL:
		_slide.push(-surplus * _feel.landing_loss)


func _push() -> void:
	_is_open = false
	var step: int = mini(_in_a_row, _feel.clean_landing_shares.size() - 1)
	_in_a_row += 1
	_slide.push(_feel.clean_landing_push * _feel.clean_landing_shares[step])
	_player.tech.report(PlayerTech.Move.CLEAN_LANDING, _player.global_position, _slide.get_flat_velocity().normalized())
