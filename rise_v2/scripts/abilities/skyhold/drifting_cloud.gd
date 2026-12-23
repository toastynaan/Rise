class_name DriftingCloud
extends Node3D
## The cloud of Anvil Cloud. It holds its bodies high over the floor, a few
## steps behind the running player, and falls at the end. Made by the
## ability, which sets the values.
##
## It hangs above the camera's view of the player on purpose: only its
## shadow and its lightning are between the two.

const _HEIGHT: float = 6.0
const _BEHIND: float = 3.8
const _SPEED: float = 9.0
const _CARRY_SPEED: float = 18.0
const _RING: float = 1.7
const _FALL_TIME: float = 0.45
const _PUFFS: int = 9
const _PUFF_SIZE: float = 3.0

var player: PlayerController
var bodies: LiftedBodies
var hit: HitInfo
var time_left: float = 5.0
var radius: float = 3.0

var _heading: Vector3 = Vector3.ZERO


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0 or not is_instance_valid(player):
		_fall()
		return
	var horde: HordeSim = HordeSim.find(self)
	global_position = global_position.move_toward(_find_goal(horde.nav), _SPEED * delta)
	global_position.y = horde.nav.height_at(global_position)
	bodies.carry(_find_slot, _CARRY_SPEED)
	var puffs: StormPuffs = StormPuffs.of(self)
	for n in _PUFFS:
		var angle: float = n * 2.4 + time_left * 0.3
		var out: float = _RING * 1.25 * sqrt((n + 0.5) / _PUFFS)
		puffs.show_at(-(n + 2), global_position + Vector3(cos(angle) * out, _HEIGHT + 0.9 * sin(n * 1.7), sin(angle) * out), _PUFF_SIZE)


## Behind the way the player runs, or as near to it as the walls allow.
func _find_goal(nav: NavGrid) -> Vector3:
	if player.get_horizontal_speed() > 1.0 or _heading == Vector3.ZERO:
		_heading = player.get_facing_direction()
	for share: float in [1.0, 0.6, 0.3]:
		var goal: Vector3 = player.global_position - _heading * _BEHIND * share
		if nav.is_walkable_at(goal):
			return goal
	return player.global_position


func _find_slot(n: int, total: int) -> Vector3:
	var angle: float = n * 2.4 + time_left * 0.5
	var out: float = _RING * sqrt((n + 0.5) / total)
	return global_position + Vector3(cos(angle) * out, _HEIGHT + 0.8 * sin(n * 2.3), sin(angle) * out)


func _fall() -> void:
	queue_free()
	if bodies.fall_on(global_position, _RING, hit, radius, _FALL_TIME) == 0:
		return
	Telegraph.circle(Level.of(self), global_position, radius, _FALL_TIME, Schools.color_of(Schools.School.LIGHTNING))
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"grasp")
