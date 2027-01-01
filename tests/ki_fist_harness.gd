extends "res://tests/void_harness.gd"
## What the tests of Galvanic Fist, Vanishing Blow and Borrowed Strength
## share: enemies that stand still, and heavy blows made by hand.

const KI_LEFTOVERS: Array[String] = ["SpiritFist", "HeavensPalm", "KiWaveFront", "KiBeam", "KiImages", "StormCloud", "LightningBall", "FistClock", "GiantLook", "WornBody"]
const BLOW: float = 20.0

var ki: KiRules
var ahead: Vector3
var side: Vector3


## An empty arena and a player with this Fusion. With a class id, that class
## at `tier`.
func _begin(fusion: StringName, class_id: StringName = &"", tier: int = 0) -> void:
	await _reset()
	for kind in KI_LEFTOVERS:
		for node in _find_all(kind):
			node.free()
	TrainingBuild.unlock_fusion(player, fusion)
	if class_id != &"":
		TrainingBuild.set_class(player, class_id, tier)
	health.invulnerable = true
	ki = KiRules.find(self)
	(player.get_node("VisualRoot") as Node3D).rotation.y = atan2(-SkillAim.get_flat_direction(player).x, -SkillAim.get_flat_direction(player).z)
	ahead = SkillAim.get_flat_direction(player)
	side = ahead.cross(Vector3.UP)
	await frames(35)


## A tough enemy that does not move, this far ahead and to the side.
func _still(far: float, aside: float = 0.0) -> Foe:
	var index: int = spawn_tough(player.global_position + ahead * far + side * aside)
	horde.agents.speeds[index] = 0.0
	return Foe.from_swarm(horde, index)


func _still_brute(far: float, aside: float = 0.0) -> Foe:
	var index: int = _spawn_brute(player.global_position + ahead * far + side * aside)
	horde.agents.speeds[index] = 0.0
	return Foe.from_swarm(horde, index)


## An enemy of any type with this much health.
func _still_type(type_id: int, far: float, life: float) -> Foe:
	horde.spawn(type_id, player.global_position + ahead * far)
	var index: int = horde.get_count() - 1
	horde.agents.healths[index] = life
	horde.agents.max_healths[index] = life
	horde.agents.speeds[index] = 0.0
	return Foe.from_swarm(horde, index)


## The player's heavy blow on these, then the ticks in which rules answer.
func _heavy(foes: Array, damage: float = BLOW, source: StringName = &"test") -> void:
	var hit: HitInfo = _make_hit(damage, Schools.School.KI)
	hit.source = source
	ki.open_blow(hit, player.global_position, ahead)
	for foe: Foe in foes:
		foe.strike(hit, ahead)
	await frames(3)


func _lost(foe: Foe) -> float:
	if foe.get_boss() != null:
		return foe.get_boss().health.max_health - foe.get_boss().health.get_current_health()
	var index: int = foe.get_index()
	return horde.agents.max_healths[index] - horde.agents.healths[index] if index != -1 else INF


func _is_shocked(foe: Foe) -> bool:
	return horde.status.shock.is_foe_shocked(foe)


func _shock(foe: Foe) -> void:
	horde.status.shock.shock_foe(foe, 30.0, 5.0)


func _take(id: StringName, rank: int = 1) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, 3, 0, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability


## Whoever has just been put there is found only two ticks later.
func _press_skill() -> void:
	await frames(2)
	var skill: ManualSkill = player.skills.get_skill(PRIMARY)
	skill.make_ready()
	skill.press()
	skill.release()


func _type_id(type_name: String) -> int:
	for n in horde.enemy_types.size():
		if horde.enemy_types[n].resource_path.get_file() == type_name + ".tres":
			return n
	return -1
