extends "res://tests/void_harness.gd"
## What the tests of the Ki Fusions share: a clean start with one Fusion, and
## heavy blows by hand. Used by test_empty_sword.gd, test_rebound.gd and
## test_hollow_fist.gd.

const _MORE_LEFTOVERS: Array[String] = ["KiWaveFront", "KiImages", "PathCut", "DuelShadow", "BackboardPane", "WokenFloor", "StiffDead"]

var ki: KiRules


## Everything gone but the Fusion. With a class, at the tier of its steps.
func _start(fusion: StringName, class_id: StringName = &"", tier: int = 0) -> void:
	ki = KiRules.find(self)
	for id: StringName in [&"empty_sword", &"rebound", &"hollow_fist"]:
		player.traits.remove(id)
	await _reset()
	for kind in _MORE_LEFTOVERS:
		for node in _find_all(kind):
			node.free()
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	army.graves.clear()
	if class_id != &"":
		TrainingBuild.set_class(player, class_id, tier)
	player.fusions._held.clear()
	TrainingBuild.unlock_fusion(player, fusion)
	health.invulnerable = true
	await frames(20)


## One heavy blow of the player's on these enemies.
func _strike(indexes: Array[int], way: Vector3, damage: float = 1.0) -> void:
	var hit: HitInfo = _make_hit(damage, Schools.School.KI)
	hit.force = 8.0
	ki.open_blow(hit, player.global_position, way)
	for index in indexes:
		horde.damage_agent(index, hit, way)


## A tough enemy that stays where it is.
func _still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.bodies.hold(index, 60.0)
	return index


func _lost(index: int) -> float:
	return horde.agents.max_healths[index] - horde.agents.healths[index]


func _ahead() -> Vector3:
	return SkillAim.get_flat_direction(player)


func _press() -> void:
	player.skills.get_skill(PRIMARY).make_ready()
	player.skills.press(PRIMARY)


func _set_card(id: StringName) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, 3, 0, 1, true)
	ability.set("_cooldown_left", 100.0)
	return ability


## Lets the swarm really strike the player, who cannot die of it.
func _open_player() -> void:
	health.max_health = 1000000.0
	health.heal(1000000.0)
	health.invulnerable = false
