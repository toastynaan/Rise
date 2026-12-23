extends TraitRule
## Blood Debt (passive). Health paid to a Blood ability comes back over five
## seconds, if the player kills something in the five seconds after paying.

const _TIME: float = 5.0
## The share of the price that comes back.
const _SHARE: float = 1.0
const _BETTER_SHARE: float = 1.5

## Paid, and waiting for a kill.
var _owed: float = 0.0
var _owed_time: float = 0.0
## Earned, and flowing back at `_rate` a second.
var _returning: float = 0.0
var _rate: float = 0.0


func _ready() -> void:
	player.blood.paid.connect(_on_paid)


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _step(delta: float) -> void:
	_owed_time -= delta
	if _owed_time <= 0.0:
		_owed = 0.0
	if _returning > 0.0:
		var flow: float = minf(_rate * delta, _returning)
		_returning -= flow
		player.blood.give_back(flow)


func _on_paid(amount: float) -> void:
	if amount > 0.0:
		_owed += amount
		_owed_time = _TIME


func _on_killed(_death: DeathInfo) -> void:
	if _owed <= 0.0:
		return
	_returning += _owed * grade(_SHARE, _BETTER_SHARE)
	_rate = _returning / _TIME
	_owed = 0.0
	BloodFx.draw_in(self, _death.position + Vector3.UP, player, 0.2)
