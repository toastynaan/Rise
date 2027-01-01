extends TraitRule
## Carried on the Wind (Bladedancer, Uncommon). Running past an enemy with
## a status picks that status up. The next three enemies passed get it.
## At most one is picked up each second.

const _CARRY_COUNT: int = 3
const _PAUSE: float = 1.0
const _BEAM_WIDTH: float = 0.05

var _passed: PassedEnemies = PassedEnemies.new()
var _pause_left: float = 0.0
var _left_to_give: int = 0
var _kind: int = Status.Kind.NONE
var _time: float = 0.0
var _power: float = 0.0


func _step(delta: float) -> void:
	_pause_left -= delta
	_passed.step(player)
	for index in _passed.fresh:
		if _left_to_give > 0 and not horde.status.has(index, _kind):
			_give(index)
		elif _left_to_give <= 0 and _pause_left <= 0.0 and horde.agents.status_flags[index] != 0:
			_pick_up(index)


func _pick_up(index: int) -> void:
	for kind in Status.SHOW_ORDER:
		if horde.status.has(index, kind):
			var slot: int = index * Status.COUNT + kind
			_kind = kind
			_time = horde.agents.status_times[slot]
			_power = horde.agents.status_powers[slot]
			_left_to_give = _CARRY_COUNT
			_pause_left = _PAUSE
			return


func _give(index: int) -> void:
	_left_to_give -= 1
	horde.status.apply(index, _kind, _time, _power)
	var from: Vector3 = player.global_position + Vector3.UP
	var to: Vector3 = horde.get_agent_position(index) + Vector3.UP
	BeamFlash.spawn(Level.of(self), from, to, Status.COLORS[_kind], _BEAM_WIDTH)
