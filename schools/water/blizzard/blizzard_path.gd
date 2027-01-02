class_name BlizzardPath
extends RefCounted
## Where a Blizzard blows. It crosses the player's view from one side to the other,
## through the nearest enemies. At the end of its line the wind dies down, and then it
## blows back. It can also be called to the player, and then it turns around them.
##
##   path.start(player, reach)
##   path.step(delta, is_called)     every tick
##   path.place, path.way, path.strength

## How fast the storm crosses, and how far it goes to each side, in meters.
const _PACE: float = 7.0
const HALF_LENGTH: float = 6.0
## Meters before the end in which the wind dies down.
const _DIES_OVER: float = 1.4
## The line is never nearer to the player than this.
const _NEAREST: float = 3.0
const _WITHOUT_ENEMIES: float = 5.0
## How fast the line follows the enemies, in m/s, and how far to the side.
const _FOLLOWS: float = 10.0
const _MOST_ASIDE: float = 4.0
const _CALLED_PACE: float = 14.0
const _LOOK_GAP: float = 0.2
## How fast the wind may rise and fall, in shares a second.
const _SWELLS: float = 5.0

## The middle of the storm, on the height of the player.
var place: Vector3 = Vector3.ZERO
## Where the wind blows to.
var way: Vector3 = Vector3.RIGHT
## 0 to 1. At 0 nothing of it is seen.
var strength: float = 0.0
## It turns around the player, who stands in its eye.
var is_closed: bool = false
## Meters further off than the nearest enemies. For small storms beside a big one.
var deeper: float = 0.0

var _player: PlayerController
var _reach: float = 16.0
var _middle: Vector3 = Vector3.ZERO
## Away from the camera. It only changes between two gusts.
var _out: Vector3 = Vector3.FORWARD
var _goal: Vector3 = Vector3.ZERO
var _along: float = -HALF_LENGTH
var _side: float = 1.0
var _look_wait: float = 0.0


func start(player: PlayerController, reach: float, from_left: bool) -> void:
	_player = player
	_reach = reach
	_side = 1.0 if from_left else -1.0
	_along = -HALF_LENGTH * _side
	_out = SkillAim.get_flat_direction(player)
	_find_goal()
	_middle = _goal
	_cross(0.0)


func step(delta: float, is_called: bool) -> void:
	if is_called:
		_come(delta)
		return
	if is_closed:
		_leave_player()
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = _LOOK_GAP
		_find_goal()
	_middle = _middle.move_toward(_goal, maxf(_FOLLOWS, _middle.distance_to(_goal) * 2.0) * delta)
	_cross(delta)


func _cross(delta: float) -> void:
	_along += _side * _PACE * delta
	if _along * _side >= HALF_LENGTH:
		_side = -_side
		_out = SkillAim.get_flat_direction(_player)
	var across: Vector3 = _out.cross(Vector3.UP)
	place = _middle + _out * deeper + across * _along
	way = across * _side
	_swell(smoothstep(0.0, _DIES_OVER, HALF_LENGTH - absf(_along)), delta)


## It lets go of its line and closes around the player.
func _come(delta: float) -> void:
	place = place.move_toward(_player.global_position, _CALLED_PACE * delta)
	is_closed = place.distance_to(_player.global_position) < 0.5
	_swell(1.0 if is_closed else 0.3, delta)


func _leave_player() -> void:
	is_closed = false
	strength = 0.0
	_along = -HALF_LENGTH * _side


func _swell(goal: float, delta: float) -> void:
	strength = move_toward(strength, goal, _SWELLS * delta)


func _find_goal() -> void:
	var from: Vector3 = _player.global_position
	var target: Vector3 = Targeting.nearest(_player, from, _reach)
	var far: float = _WITHOUT_ENEMIES
	var aside: float = 0.0
	var across: Vector3 = _out.cross(Vector3.UP)
	if Targeting.found(target):
		far = (target - from).dot(_out)
		aside = clampf((target - from).dot(across), -_MOST_ASIDE, _MOST_ASIDE)
		# Enemies at the player's side are still in it: the storm is wider than that.
		if absf(far) < _NEAREST:
			far = _NEAREST if far > -0.5 else -_NEAREST
	_goal = from + _out * far + across * aside
