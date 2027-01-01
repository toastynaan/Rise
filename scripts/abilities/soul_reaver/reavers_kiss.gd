class_name ReaversKiss
extends RefCounted
## Reaver's Kiss, Soul Drain with the Soul Reaver Fusion. A drain opens a
## wound and hurts more for each wound that is open. Blood runs along the
## thread. SoulDrain calls it once for each thread that drains.

const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)


static func give(drain: Ability, foe: Foe, hit: HitInfo, per_wound: float) -> void:
	hit.damage *= 1.0 + per_wound * get_wounds(drain, foe)
	var from: Vector3 = foe.get_position() + _CHEST
	BloodFx.tendril(drain, drain.global_position + _CHEST, from, 0.1)
	BloodFx.draw_in(drain, from, drain.player, 0.16)
	open(drain, foe, 1, hit.damage)


static func get_wounds(source: Node, foe: Foe) -> int:
	var wounds: Wounds = HordeSim.find(source).wounds
	if foe.get_index() != -1:
		return wounds.get_count(foe.get_index())
	return wounds.get_boss_count(foe.get_boss()) if foe.is_alive() else 0


static func open(source: Node, foe: Foe, amount: int, damage: float) -> void:
	var wounds: Wounds = HordeSim.find(source).wounds
	if foe.get_index() != -1:
		wounds.open(foe.get_index(), amount, damage)
	elif foe.is_alive():
		wounds.open_boss(foe.get_boss(), amount, damage)
