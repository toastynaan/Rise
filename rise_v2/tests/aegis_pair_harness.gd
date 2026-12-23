extends "res://tests/aegis_harness.gd"
## What the tests of Misdirection, Afterlife and Broken Guard share. Enemies
## stand still where they are put, and blows are made by hand.

const PAIR_LEFTOVERS: Array[String] = ["GiantHand", "WrongTurnRift", "EmptySuit", "TombOfLight", "CollarHand", "SpiritFist"]

var ahead: Vector3
var side: Vector3


## An empty arena and a player with this Fusion and a full barrier. With a
## class id, that class at `tier`.
func _start(fusion: StringName, class_id: StringName = &"", tier: int = 0) -> void:
	for kind in PAIR_LEFTOVERS:
		for node in _find_all(kind):
			node.free()
	await _begin(class_id, tier)
	TrainingBuild.unlock_fusion(player, fusion)
	# A barrier needs an Aegis ability.
	_use(&"bastion", 0, 0, 1)
	silence_abilities()
	ahead = SkillAim.get_flat_direction(player)
	side = ahead.cross(Vector3.UP)
	(player.get_node("VisualRoot") as Node3D).rotation.y = atan2(-ahead.x, -ahead.z)
	horde.strikes.last_striker = null
	await frames(20)
	_fresh_barrier()
	_breaks.clear()
	_landed.clear()


## A tough enemy that does not move, this far ahead and to the side.
func _still(far: float, aside: float = 0.0) -> Foe:
	return _freeze(spawn_tough(player.global_position + ahead * far + side * aside))


func _still_brute(far: float, aside: float = 0.0) -> Foe:
	return _freeze(_spawn_brute(player.global_position + ahead * far + side * aside))


## Neither walks nor strikes.
func _freeze(index: int) -> Foe:
	horde.agents.speeds[index] = 0.0
	horde.agents.damages[index] = 0.0
	return Foe.from_swarm(horde, index)


func _still_boss(far: float) -> BigEnemy:
	var enemy: BigEnemy = _add_boss(player.global_position + ahead * far)
	enemy.get_node("AI").set_physics_process(false)
	enemy.set_physics_process(false)
	return enemy


func _hurt(foe: Foe) -> float:
	if foe.get_boss() != null:
		return foe.get_boss().health.max_health - foe.get_boss().health.get_current_health()
	return _lost(foe.get_index()) if foe.get_index() != -1 else INF


func _is_marked(foe: Foe) -> bool:
	return foe.get_index() != -1 and horde.status.marks.is_marked(foe.get_index())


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


## The player's heavy blow on these, then the ticks in which rules answer.
func _heavy(foes: Array, damage: float = 20.0) -> void:
	var hit: HitInfo = _make_hit(damage, Schools.School.KI)
	KiRules.find(self).open_blow(hit, player.global_position, ahead)
	for foe: Foe in foes:
		foe.strike(hit, ahead)
	await frames(3)
