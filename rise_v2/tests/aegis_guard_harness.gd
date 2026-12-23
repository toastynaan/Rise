extends "res://tests/aegis_harness.gd"
## What the tests of Shatterguard, Recoil and Deathwatch share: a Fusion class
## with a barrier, and nothing that acts by itself.


## A clean start with the Fusion class at `tier`. An Aegis ability that never
## fires keeps the barrier up.
func _begin_pair(class_id: StringName, tier: int = 0) -> void:
	await _begin(class_id, tier)
	# The class underneath brings steps of its own.
	for definition in player.classes.catalog.classes:
		if not definition.is_fusion_class():
			for step in definition.steps:
				player.traits.remove(step.trait_name)
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	army.graves.clear()
	_stop(_use(&"shield_throw", 0, 0, 1))
	_fresh_barrier()
	await frames(2)


## An ability with its Fusion transformation, ready to fire.
func _use_form(id: StringName, rank: int = 1) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, 3, 0, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability


func _stop(ability: Ability) -> void:
	ability.set("_cooldown_left", 100000.0)


func _press() -> void:
	player.skills.get_skill(PRIMARY).make_ready()
	player.skills.press(PRIMARY)


func _stand_at(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _foe(index: int) -> Foe:
	return Foe.from_swarm(horde, index)


## The way the camera looks.
func _ahead() -> Vector3:
	return SkillAim.get_flat_direction(player)


func _raise(at: Vector3, unit: ArmySim.Unit = ArmySim.Unit.WARRIOR) -> Summon:
	var summon: Summon = army.raise(unit, at)
	summon.set_state(Summon.State.STANDING)
	return summon


## A blow that breaks the barrier and does little more.
func _break_by(index: int) -> void:
	_blow(index, barrier.get_current() + 1.0)


## Waits until the barrier is back and full.
func _mend() -> void:
	await _wait_for(func() -> bool: return barrier.is_up(), 400)
	_fresh_barrier()
	_open_player()
	health.heal(100000.0)
	await frames(2)
