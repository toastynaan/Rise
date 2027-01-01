extends "res://tests/test_harness.gd"
## What test_blade.gd and test_blade_moves.gd share.

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)


## Every ability, tier and form must hurt a crowd the player runs through.
func _test_every_tier(ids: Array[StringName]) -> void:
	section("Every tier and form")
	for id in ids:
		var top: int = player.ability_pool.find(id).get_next_tier(AbilityTier.Tier.LEGENDARY, [])
		var idle: PackedStringArray = PackedStringArray()
		for tier in AbilityTier.COUNT:
			if tier == AbilityTier.Tier.MYTHIC and top == -1:
				continue
			for form in 2:
				if tier < AbilityTier.Tier.RARE and form == 1:
					continue
				if await _get_damage_done(id, tier, form) <= 0.0:
					idle.append("%s form %d" % [AbilityTier.NAMES[tier], form])
		check("%s deals damage at every tier" % id, idle.is_empty(), ", ".join(idle))


func _get_damage_done(id: StringName, tier: int, form: int) -> float:
	await _reset()
	for n in 24:
		spawn_tough(Vector3(-2.4 + 1.6 * (n % 4), 0.0, -0.5 - 1.1 * floorf(n / 4.0)))
	horde.spawn(1, Vector3(2.0, 0.0, -2.0))
	TrainingBuild.set_ability(player, id, tier, form)
	_run_forward()
	await frames(80)
	var total: float = 0.0
	for index in horde.get_count():
		total += horde.agents.max_healths[index] - horde.get_agent_health(index)
	release_all()
	remove_abilities()
	return total


func _run_forward() -> void:
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.3)
	Input.action_press("move_forward")


func _reset() -> void:
	release_all()
	await clear_horde()
	await place(OPEN_GROUND)


func _count_flag(flag: int) -> int:
	var count: int = 0
	for index in horde.get_count():
		if horde.agents.body_flags[index] & flag:
			count += 1
	return count


func _count_hurt() -> int:
	var count: int = 0
	for index in horde.get_count():
		if horde.get_agent_health(index) < TOUGH:
			count += 1
	return count


func _count_bits(bits: int) -> int:
	var count: int = 0
	for n in 4:
		if bits & (1 << n):
			count += 1
	return count
