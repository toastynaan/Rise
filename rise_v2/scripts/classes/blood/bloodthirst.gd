extends TraitRule
## Bloodthirst (Blood Reaper, Common). Every enemy that bursts heals the
## player.

const _HEAL_SHARE: float = 0.012


func _on_horde_ready() -> void:
	horde.wounds.enemy_burst.connect(_on_burst)


func _on_burst(place: Vector3, _count: int) -> void:
	player.blood.heal_share(_HEAL_SHARE)
	BloodFx.draw_in(self, place + Vector3.UP, player, 0.17)
