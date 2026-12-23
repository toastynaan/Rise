class_name SmashProp
extends BreakableWall
## A crate or an urn. It smashes when the player runs into it, when a
## thrown enemy hits it, or in any blast.
##
## It is a very weak, small BreakableWall. Keep it under 2.5 m high, so the
## swarm climbs over it instead of getting stuck.

## Seconds between two looks at what is touching it.
const _CHECK_GAP: float = 0.1

var _wait: float = randf() * _CHECK_GAP
var _player: PlayerController
var _horde: HordeSim


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or is_broken():
		return
	_wait = _CHECK_GAP
	if _player == null:
		_player = PlayerController.find(self)
		_horde = HordeSim.find(self)
		return
	var gap: Vector3 = _player.global_position - global_position
	var reach: float = maxf(size.x, size.z) * 0.5 + 0.75
	if absf(gap.y) < size.y and Vector2(gap.x, gap.z).length() < reach:
		var push: Vector3 = _player.get_move_direction()
		if push.dot(Vector3(-gap.x, 0.0, -gap.z).normalized()) > 0.3:
			_break_apart(global_position + gap.normalized() * reach, 8.0)
			return
	if gap.length() < 40.0:
		_check_thrown(reach)


func _check_thrown(reach: float) -> void:
	for index in _horde.query_circle(global_position, reach):
		if _horde.bodies.has(index, HordeBodies.Flag.FLYING):
			_break_apart(_horde.get_agent_position(index), 9.0)
			return
