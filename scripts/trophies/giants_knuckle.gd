extends TrophyPower
## Giant's Knuckle. A hit has a small chance to deal many times its damage.
## HitBonus rolls it for every enemy a hit lands on.

const _CHANCE: float = 0.02


func _ready() -> void:
	_apply.call_deferred()


func _on_count_changed() -> void:
	_apply()


func _apply() -> void:
	var horde: HordeSim = HordeSim.find(player)
	if horde != null:
		horde.hit_bonus.giant_chance = _CHANCE * count
