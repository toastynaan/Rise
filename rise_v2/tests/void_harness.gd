extends "res://tests/test_harness.gd"
## What the two Void test files share: test_void.gd and test_portals.gd.

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const FAR_AWAY: Vector3 = Vector3(-30.0, 0.0, 30.0)
## A closed room. Nothing may ever land in it.
const VAULT: Rect2 = Rect2(-33.0, -30.0, 12.0, 12.75)
const PASSIVES: Array[StringName] = [&"unravel", &"lost", &"tears"]
const BIG_ENEMY: PackedScene = preload("res://scenes/enemies/knight.tscn")
const PRIMARY: int = SkillSlots.Slot.PRIMARY
const MOVEMENT: int = SkillSlots.Slot.MOVEMENT
const _LEFTOVERS: Array[String] = ["VoidOrbShot", "RiftSeam", "Collapse", "RiftCell", "CrushLater", "DeadStar", "WellField", "Portals", "BoltShot", "SlashWave"]

var rift: RiftRules


func _use(id: StringName, tier: int, form: int, rank: int) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, rank)
	ability.set("_cooldown_left", 0.03)
	return ability


func _reset() -> void:
	release_all()
	remove_abilities()
	TrainingBuild.clear_class(player)
	for passive in PASSIVES:
		player.traits.remove(passive)
	for kind in _LEFTOVERS:
		for node in _find_all(kind):
			node.free()
	await frames(2)
	for slot in [SkillSlots.Slot.PRIMARY, SkillSlots.Slot.MOVEMENT]:
		if player.skills.get_skill(slot) != null:
			player.skills.get_skill(slot).make_ready()
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(15)
	rift = RiftRules.find(self)


func _find_all(kind: String) -> Array[Node]:
	return get_tree().root.find_children("*", kind, true, false)


## Polls until `is_done` returns true. Returns false after `limit` ticks.
func _wait_for(is_done: Callable, limit: int) -> bool:
	for n in limit:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _make_hit(damage: float, school: int = Schools.School.BLADE) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	hit.school = school
	hit.source = &"test"
	return hit


func _around(n: int, total: int, radius: float) -> Vector3:
	var angle: float = TAU * n / total
	return Vector3(cos(angle), 0.0, sin(angle)) * radius


func _spawn_brute(at: Vector3) -> int:
	horde.spawn(1, at)
	var index: int = horde.get_count() - 1
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	return index


## Tough enemies around a place that stay where they are.
func _hold_crowd(center: Vector3, count: int, radius: float) -> void:
	for n in count:
		horde.bodies.hold(spawn_tough(center + _around(n, count, radius)), 9.0)
	await frames(2)


func _add_boss(position: Vector3) -> BigEnemy:
	var enemy: BigEnemy = BIG_ENEMY.instantiate()
	arena.add_child(enemy)
	enemy.global_position = position
	return enemy


## How many enemies stand within `radius` of a place.
func _count_at(place: Vector3, radius: float) -> int:
	return horde.query_circle(place, radius).size()


## True if everybody is on walkable floor, outside the closed vault, at a
## height the floor has, and with a way to the player.
func _is_everybody_safe() -> bool:
	for index in horde.get_count():
		if horde.agents.healths[index] <= 0.0:
			continue
		var place: Vector3 = horde.get_agent_position(index)
		var is_flying: bool = horde.agents.body_flags[index] & HordeSteering.IN_AIR != 0
		if not horde.nav.is_walkable_at(place) or not place.is_finite() or VAULT.has_point(Vector2(place.x, place.z)):
			info("lost at %s" % place)
			return false
		if not is_flying and absf(place.y - horde.nav.height_at(place)) > 2.1:
			info("off the floor at %s" % place)
			return false
		if not horde.is_reachable(place):
			info("cut off at %s" % place)
			return false
	return true
