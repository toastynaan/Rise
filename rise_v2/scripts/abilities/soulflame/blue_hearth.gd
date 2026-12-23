class_name BlueHearth
extends Node3D
## Blue Hearth, Inferno with the Soulflame Fusion. Wisps born in one fire of
## Inferno wait in it, up to `most`. They rise together and hunt when the
## player runs through. If the player never comes, they join them when the
## fire has been out for a while.
##
## Made by Inferno: set the values and add it to the level.

const _AFTER: float = 3.0
const _MARGIN: float = 0.6
const _GOLDEN_ANGLE: float = 2.39996

var patch: FirePatch
var player: PlayerController
var most: int = 18

var _held: Array[BlueWisps.Wisp] = []
var _rule: SoulflameRule
var _wisps: BlueWisps
var _left: float = _AFTER
var _born: int = 0


func _ready() -> void:
	_rule = SoulflameRule.find(self)
	_wisps = BlueWisps.of(self)
	if _rule == null:
		queue_free()
		return
	_rule.take_wisp.append(_take)


func _exit_tree() -> void:
	if is_instance_valid(_rule):
		_rule.take_wisp.erase(_take)


func _take(place: Vector3) -> bool:
	if not patch.is_burning() or not patch.covers(place, _MARGIN):
		return false
	if _held.size() >= most:
		return true
	_born += 1
	var turn: float = _born * _GOLDEN_ANGLE
	var out: float = patch.radius * 0.85 * sqrt(fmod(_born * 0.618, 1.0))
	var stand: Vector3 = patch.position + Vector3(cos(turn), 0.0, sin(turn)) * out
	_held.append(_wisps.wait_at(stand + Vector3.UP * randf_range(0.1, 0.9)))
	BlueFire.of(self).rise(stand, 0.8, 2.2, 0.5)
	return true


func _physics_process(delta: float) -> void:
	# The great wisp may have eaten some.
	for n in range(_held.size() - 1, -1, -1):
		if _held[n] not in _wisps.waiting:
			_held.remove_at(n)
	if patch.covers(player.global_position) and not _held.is_empty():
		_rise()
	if patch.is_burning():
		return
	_left -= delta
	if _left > 0.0 and not _held.is_empty():
		return
	for wisp in _held:
		_wisps.waiting.erase(wisp)
		_wisps.born(wisp.place + Vector3.DOWN)
	queue_free()


func _rise() -> void:
	var count: int = _held.size()
	_wisps.send(_held)
	_held.clear()
	SoulFx.ring(self, patch.position, patch.radius * 1.3)
	BlueFire.of(self).flash(patch.position, 5.0 + count * 0.3)
	for n in mini(count, 8):
		var way: Vector3 = Vector3(cos(n * TAU / 8.0), 0.0, sin(n * TAU / 8.0))
		BlueFire.of(self).rise(patch.position + way * patch.radius * 0.7, 1.0, 3.0, 0.5)
	if count >= 6:
		GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"spell", -3.0)
