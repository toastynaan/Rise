class_name TwoCircles
extends RefCounted
## Two Circles: every blade of Blade Orbit makes half a turn around the
## player, on the side of the toughest enemy near. Then it vanishes, makes
## half a turn behind that enemy and comes back. Owned by blade_orbit.gd.
##
##   _circles.step(delta)
##   var center: Vector3 = _circles.get_center(n, angle, home, radius)

const _REACH: float = 15.0
const _LOOK_EVERY: float = 0.4

var target: Foe

var _player: PlayerController
var _wait: float = 0.0
## Which blades were with the target on the last tick.
var _is_away: Dictionary = {}


func _init(player: PlayerController) -> void:
	_player = player


## Looks for the toughest enemy. A living target close enough is kept while
## blades are around it.
func step(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 and target != null and target.is_alive():
		return
	_wait = _LOOK_EVERY
	if target != null and target.is_alive() and _is_near(target):
		if target.get_boss() != null or HordeSim.find(_player).is_agent_heavy(target.get_index()):
			return
	target = LightningTargets.toughest(_player, _player.global_position, _REACH)


## The middle of the circle that blade `n` rides at `angle`.
func get_center(n: int, angle: float, home: Vector3, radius: float) -> Vector3:
	if target == null or not target.is_alive():
		_is_away[n] = false
		return home
	var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * radius
	# The half beside the player lies toward the target, the other half
	# behind it.
	var is_away: bool = out.dot(target.get_position() - home) < 0.0
	var center: Vector3 = target.get_position() if is_away else home
	if is_away != _is_away.get(n, false):
		_is_away[n] = is_away
		VoidFx.blink(_player, home + out, target.get_position() + out)
	return center


func _is_near(foe: Foe) -> bool:
	return RiftSpots.flat_distance(foe.get_position(), _player.global_position) <= _REACH
