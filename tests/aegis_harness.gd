extends "res://tests/void_harness.gd"
## What the two Aegis test files share: test_aegis.gd and test_aegis_classes.gd.

const AEGIS_LEFTOVERS: Array[String] = ["ThrownShield", "BastionRing", "FallingKeep", "TheSentence", "AegisReflections", "AegisHammers"]
const AEGIS_PASSIVES: Array[StringName] = [&"friendly_fire", &"first_blow", &"out_through_the_gap"]

var aegis: AegisRules
var barrier: AegisBarrier
var _breaks: Array[BarrierBreak] = []
var _landed: Array[AegisBlow] = []


func _listen() -> void:
	aegis = AegisRules.find(self)
	barrier = player.barrier
	barrier.broke.connect(func(broken: BarrierBreak) -> void: _breaks.append(broken))
	barrier.struck.connect(func(blow: AegisBlow) -> void: _landed.append(blow))


## A clean start, as a class if one is named.
func _begin(id: StringName = &"", tier: int = 0) -> void:
	await _reset()
	for kind in AEGIS_LEFTOVERS:
		for node in _find_all(kind):
			node.free()
	for passive in AEGIS_PASSIVES:
		player.traits.remove(passive)
	if id != &"":
		TrainingBuild.set_class(player, id, tier)
	health.invulnerable = false
	await frames(3)
	_fresh_barrier()
	health.heal(100000.0)
	_open_player()
	_breaks.clear()
	_landed.clear()


## A full barrier, whatever happened to it before.
func _fresh_barrier() -> void:
	barrier.set("_is_active", false)
	barrier.call("_refresh")


## Ends the short time without harm that follows a blow.
func _open_player() -> void:
	health.set("_safe_until_tick", 0)
	health.set("_blocked_until_tick", 0)


## One blow, as if enemy `index` had struck. -1 is nobody.
func _blow(index: int, amount: float = 6.0, style: EnemyAttacks.Style = EnemyAttacks.Style.TOUCH) -> bool:
	horde.strikes.last_striker = Foe.from_swarm(horde, index) if index != -1 else null
	_open_player()
	EnemyAttacks.style = style
	var has_hurt: bool = health.take_damage(amount)
	EnemyAttacks.style = EnemyAttacks.Style.TOUCH
	_open_player()
	return has_hurt


## One tough enemy that stays where it is. Returns its index.
func _stand(offset: Vector3) -> int:
	var index: int = spawn_tough(player.global_position + offset)
	horde.bodies.hold(index, 9.0)
	return index


func _lost(index: int) -> float:
	return horde.agents.max_healths[index] - horde.agents.healths[index]


func _count_hurt() -> int:
	var count: int = 0
	for index in horde.get_count():
		if _lost(index) > 0.0:
			count += 1
	return count


func _count_branded() -> int:
	var count: int = 0
	for index in horde.get_count():
		if horde.status.has(index, Status.Kind.BRANDED):
			count += 1
	return count


func _brand(index: int) -> void:
	AegisBrand.put(horde, Foe.from_swarm(horde, index))
