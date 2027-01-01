class_name SoulReaverRule
extends TraitRule
## The rule of the Soul Reaver Fusion (Blood + Soul). Runs while the player
## has the "soul_reaver" trait. See BloodRules.
##
##   Healing by Blood or Soul that finds the player at full health becomes
##   Souls: one for each hundredth of full health. Both schools keep their
##   limits, so that is at most four a second.
##
##   When a Blood ability asks for health the player cannot spare, Souls pay
##   at the same rate. Then it fires at full strength.

const PER_SOUL: float = 0.01

## Healing that has not made a whole Soul yet, as a share of full health.
var _saved: float = 0.0


func _on_horde_ready() -> void:
	player.blood.over_full = _take_healing
	player.souls.over_full = _take_healing
	player.blood.pay_instead = _pay


func _end() -> void:
	player.blood.over_full = Callable()
	player.souls.over_full = Callable()
	player.blood.pay_instead = Callable()


func _take_healing(amount: float) -> void:
	_saved += amount / player.health.max_health
	if _saved < PER_SOUL:
		return
	_saved -= PER_SOUL
	player.souls.add(1)
	BloodFx.draw_in(player, player.global_position + Vector3(randf_range(-0.8, 0.8), 0.2, randf_range(-0.8, 0.8)), player, 0.12)
	SoulFx.ring(player, player.global_position, 1.1)


func _pay(amount: float) -> bool:
	var price: int = ceili(amount / player.health.max_health / PER_SOUL)
	if not player.souls.spend(price):
		return false
	var chest: Vector3 = player.global_position + Vector3.UP * 1.1
	SoulFx.implode(player, player.global_position, 2.0)
	for n in 3:
		SoulThreads.of(player).flash(chest, chest + Vector3(cos(n * 2.1), 0.6, sin(n * 2.1)) * 1.6, 0.1, 0.25)
	return true
