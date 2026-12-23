class_name HoveringCourt
extends RefCounted
## Blade Orbit's Sword Dominion form. The blades hang at the player's
## shoulders, points forward, and fly one after another at whoever lies on
## the floor. With nobody down they go for a boss in reach.
##
## Made by blade_orbit.gd, which calls step() on every tick that the blades
## are neither at a well nor in a Steel Blossom.

## One cut of a blade that flies out replaces several of a circling one.
const DAMAGE_SCALE: float = 2.6
const _SIDE: float = 0.62
const _SIDE_STEP: float = 0.2
const _HEIGHT: float = 1.6
const _RISE_STEP: float = 0.27
const _BEHIND: float = 0.25
const _BEHIND_STEP: float = 0.14
## Blades in one fan at a shoulder. More blades start another fan behind it.
const _FAN: int = 4
const _FAN_SIDE: float = 0.32
const _FAN_BEHIND: float = 0.3
## Reach at the smallest circle size, and what each further meter adds.
const _RANGE: float = 9.0
const _RANGE_PER_RADIUS: float = 2.0
const _START_RADIUS: float = 2.2
## A blade leaves this often at a spin of 1.
const _LAUNCH_GAP: float = 0.9
const _LOOK_AGAIN: float = 0.1
## Nobody is sent a second blade within this time.
const _SAME_TARGET_TICKS: int = 45

var _player: PlayerController
var _launch_wait: float = 0.0
## The tick each enemy was last sent a blade on, by serial.
var _sent: Dictionary = {}
var _time: float = 0.0


func _init(player: PlayerController) -> void:
	_player = player


func step(blades: Array[OrbitBlade], spin: float, radius: float, delta: float) -> void:
	_time += delta
	for n in blades.size():
		blades[n].rest(_get_slot(n), delta)
	_launch_wait -= delta
	if _launch_wait > 0.0:
		return
	_launch_wait = _LOOK_AGAIN
	for blade in blades:
		if blade.is_riding():
			var target: Vector3 = _find_target(_RANGE + (radius - _START_RADIUS) * _RANGE_PER_RADIUS)
			if Targeting.found(target):
				_launch_wait = _LAUNCH_GAP / maxf(spin, 1.0)
				blade.fly_to(target)
				_player.offense.report_cut((target - _player.global_position).slide(Vector3.UP).normalized())
				Sfx.play(&"slash", -8.0)
			return


## The place of blade `n`: left and right in turn, each pair higher in its fan.
func _get_slot(n: int) -> Transform3D:
	var forward: Vector3 = _player.get_facing_direction()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var side: float = 1.0 if n % 2 == 0 else -1.0
	var row: int = (n / 2) % _FAN
	var fan: int = (n / 2) / _FAN
	var place: Vector3 = _player.global_position - forward * (_BEHIND + row * _BEHIND_STEP + fan * _FAN_BEHIND)
	place += right * side * (_SIDE + _SIDE_STEP * row + _FAN_SIDE * fan)
	place.y += _HEIGHT + _RISE_STEP * row + 0.05 * sin(_time * 3.0 + n)
	return Transform3D(Basis.looking_at(forward, (Vector3.UP + right * side * 0.8).normalized()), place)


func _find_target(reach: float) -> Vector3:
	var origin: Vector3 = _player.global_position
	var horde: HordeSim = HordeSim.find(_player)
	var tick: int = Engine.get_physics_frames()
	var best: int = -1
	var best_distance: float = INF
	if horde != null:
		for index in horde.query_circle(origin, reach):
			if not horde.bodies.has(index, HordeBodies.Flag.DOWN) or tick - int(_sent.get(horde.agents.serials[index], -1000)) < _SAME_TARGET_TICKS:
				continue
			var distance: float = origin.distance_squared_to(horde.get_agent_position(index))
			if distance < best_distance:
				best_distance = distance
				best = index
	if best != -1:
		if _sent.size() > 200:
			_sent.clear()
		_sent[horde.agents.serials[best]] = tick
		return horde.get_agent_position(best) + Vector3.UP * 0.5
	for enemy in Hits.get_big_enemies(_player):
		if enemy.get_flat_distance_to(origin) <= reach + enemy.radius:
			return enemy.global_position + Vector3.UP * 1.2
	return Targeting.NONE
