extends TraitRule
## Half a Beat Late, the Shadowboxer's Synergy step. Enemies that carry a
## state of another school swing late, so running past makes them miss. For a
## boss the delay is half as long. See HordeStrikes.

const _NAME: StringName = &"half_a_beat_late"
const _DELAY: float = 0.4


func _on_horde_ready() -> void:
	horde.strikes.ask(_NAME, true)
	horde.strikes.delay_of = _get_delay
	horde.strikes.boss_delay_of = _get_boss_delay


func _end() -> void:
	horde.strikes.ask(_NAME, false)
	horde.strikes.delay_of = Callable()
	horde.strikes.boss_delay_of = Callable()


func _get_delay(index: int) -> float:
	return _DELAY if KiStates.has_other(horde, index) else 0.0


func _get_boss_delay(enemy: BigEnemy) -> float:
	return _DELAY * 0.5 if KiStates.has_other_boss(enemy) else 0.0
