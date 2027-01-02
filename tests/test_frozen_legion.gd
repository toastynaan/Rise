extends "res://tests/test_harness.gd"
## Tests the Frozen Legion Fusion (Frost + Necromancy): plates of ice, the
## three transformations, The Ice Opens, Cold Embrace and the class line.
## Run with: tests/run_all.sh frozen_legion

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1

var ice: IceRules
var plates: IcePlates


func _run_tests() -> void:
	ice = IceRules.find(self)
	await _test_plates()
	await _test_strikers()
	await _test_cold_muster()
	await _test_glacier_colossus()
	await _test_march_in_white()
	await _test_ice_opens()
	await _test_cold_embrace()
	await _test_class_line()


func _test_plates() -> void:
	section("Plates of ice")
	await _reset()
	check("the Fusion turns the rule on", plates != null)
	var near: Summon = await _raise(Vector3(0.0, 0.0, 0.0))
	var far: Summon = await _raise(Vector3(0.0, 0.0, 14.0))
	_kill(Vector3(0.0, 0.0, -3.0), false)
	check("one that dies unfrozen gives nothing", plates.count() == 0)
	_kill(Vector3(0.0, 0.0, -3.0), true)
	check("the ice of a Frozen one flies onto the nearest summon", plates.has(near) and not plates.has(far))
	_kill(Vector3(0.0, 0.0, -3.0), true)
	check("one plate for each, and only within 6 m", plates.count() == 1)
	var health: float = near.health
	army.hurt(near, 30.0)
	check("the next hit breaks it and does no damage", near.health == health and not plates.has(near))
	army.hurt(near, 5.0)
	check("the one after that hurts", near.health < health)
	plates.wear(near)
	near.life_left = 100.0
	await frames(60 * 14)
	check("it lasts a while", plates.has(near))
	await frames(80)
	check("and melts after 15 seconds", not plates.has(near))


func _test_strikers() -> void:
	section("Whatever strikes it freezes")
	await _reset()
	var guard: Summon = await _raise(Vector3(0.0, 0.0, -2.0))
	guard.max_health = 9999.0
	guard.health = 9999.0
	plates.wear(guard)
	for n in 3:
		_spawn_still(guard.position + Vector3(cos(n * 2.0), 0.0, sin(n * 2.0)) * 0.6)
	await _until(func() -> bool: return plates.broken_count > 0, 200)
	check("a normal enemy that struck it is Frozen", ice.count_frozen() == 1, "%d Frozen" % ice.count_frozen())
	await _reset()
	guard = await _raise(Vector3(0.0, 0.0, -2.0))
	var other: Summon = await _raise(Vector3(1.0, 0.0, -2.0))
	plates.wear(guard)
	plates.wear(other)
	var knight: BigEnemy = _add_knight(Vector3(0.0, 0.0, -6.0))
	var brain: Node = knight.get_node("AI")
	brain.set_physics_process(false)
	EnemyAttacks.hit_circle(brain, guard.position, 3.0, 20.0)
	check("a boss turns Brittle, whether it broke one or two", plates.count() == 0 and ice.get_boss_ice(knight) != null)
	knight.free()
	guard = await _raise(Vector3(0.0, 0.0, -2.0))
	plates.wear(guard)
	var brute: int = _spawn_still(Vector3(0.0, 0.0, -4.0), BRUTE)
	army.hurt(guard, 5.0, Foe.from_swarm(horde, brute))
	check("so does a heavy enemy", ice.is_brittle(brute))


func _test_cold_muster() -> void:
	section("Cold Muster")
	await _reset()
	var guard: Summon = await _raise(Vector3(0.0, 0.0, -9.0))
	guard.is_led = true
	plates.wear(guard)
	_spawn_still(OPEN_GROUND + Vector3(1.0, 0.0, 0.0))
	var beside: int = _spawn_still(Vector3(1.2, 0.0, -9.0))
	_take(&"water_pulse", 3)
	await _until(func() -> bool: return ice.is_frozen(beside), 300)
	check("the ring also comes from a summon in a plate", ice.is_frozen(beside))
	check("which keeps it", plates.has(guard))
	remove_abilities()


func _test_glacier_colossus() -> void:
	section("Glacier Colossus")
	await _reset()
	_take(&"bone_colossus", 3)
	await _until(func() -> bool: return army.count_of(ArmySim.Unit.COLOSSUS) > 0 and army.summons[0].is_up(), 300)
	var giant: Summon = army.summons[0]
	# More than eight, because its own slam may throw some out of reach first.
	for n in 20:
		_spawn_still(giant.position + Vector3(cos(n * 0.314), 0.0, sin(n * 0.314)) * 1.3)
	for n in 20:
		ice.freeze(n, 5.0)
	var stuck: StuckBodies = _get_ability(&"bone_colossus").get("_stuck")
	await _until(func() -> bool: return stuck.get_count(giant) == StuckBodies.MOST, 180)
	check("up to eight stick to it", stuck.get_count(giant) == StuckBodies.MOST, "%d" % stuck.get_count(giant))
	await frames(330)
	var left: int = stuck.get_count(giant)
	check("they do not thaw while they stick", left > 0, "%d" % left)
	var health: float = giant.health
	army.hurt(giant, 50.0)
	army.hurt(giant, 50.0)
	await frames(2)
	check("each takes a blow for it", giant.health == health and stuck.get_count(giant) < left, "%d left" % stuck.get_count(giant))
	remove_abilities()
	await frames(3)
	check("the rest drop when it goes", not horde.bodies.has(0, HordeBodies.Flag.HANGING))


func _test_march_in_white() -> void:
	section("March in White")
	await _reset()
	var guard: Summon = await _raise(Vector3(0.0, 0.0, -2.0))
	guard.is_led = true
	var storm: BlizzardStorm = BlizzardStorm.new()
	storm.player = player
	storm.time_left = 4.0
	storm.hit = _make_hit(0.0)
	storm.hides_army = true
	storm.radius = 6.0
	storm.release(player)
	await _until(func() -> bool: return plates.is_sheltered(guard), 180)
	var health: float = guard.health
	army.hurt(guard, 10.0)
	check("inside the storm nothing hits it", plates.is_sheltered(guard) and guard.health == health)
	var knight: BigEnemy = _add_knight(Vector3(0.0, 0.0, -8.0))
	knight.get_node("AI").set_physics_process(false)
	army.hurt(guard, 10.0, Foe.from_boss(knight))
	check("except a boss", guard.health < health)
	knight.free()
	storm.time_left = 0.0
	await frames(70)
	check("it comes out in a plate", plates.has(guard))
	await _reset()
	guard = await _raise(Vector3(0.0, 0.0, -3.0))
	_spawn_still(Vector3(0.0, 0.0, -4.0))
	_take(&"blizzard", 3)
	await _until(func() -> bool: return plates.is_sheltered(guard), 300)
	check("the ability's own storm hides it", plates.is_sheltered(guard))
	remove_abilities()


func _test_ice_opens() -> void:
	section("The Ice Opens")
	await _reset()
	for n in 10:
		var index: int = _spawn_still(Vector3((n % 5) * 1.2 - 2.4, 0.0, -3.0 - floorf(n / 5.0) * 1.5))
		ice.freeze(index, 5.0)
		if n < 6:
			horde.agents.healths[index] = TOUGH * 0.3
	_take(&"the_ice_opens", 0)
	silence_abilities()
	await frames(2)
	_get_ability(&"the_ice_opens").call("_open")
	await _until(func() -> bool: return horde.get_count() == 4, 90)
	remove_abilities()
	check("Frozen ones below half health split and die", horde.get_count() == 4, "%d left" % horde.get_count())
	var soldiers: int = plates.count_soldiers(IceOpens.SOURCE)
	check("a soldier in a plate steps out of each", soldiers == 6 and plates.count() == 6, "%d soldiers, %d plates" % [soldiers, plates.count()])
	await frames(720)
	check("they fight for some seconds and crumble", plates.count_soldiers(IceOpens.SOURCE) == 0, "%d left" % plates.count_soldiers(IceOpens.SOURCE))
	await _reset()
	for n in 6:
		horde.spawn(0, Vector3(n - 3.0, 0.0, -4.0))
	_take(&"the_ice_opens", 0)
	await _until(func() -> bool: return plates.count_soldiers(IceOpens.SOURCE) > 0, 400)
	check("alone it makes its own statues", plates.count_soldiers(IceOpens.SOURCE) > 0, "%d Frozen, %d left" % [ice.count_frozen(), horde.get_count()])
	remove_abilities()


func _test_cold_embrace() -> void:
	section("Cold Embrace")
	await _reset()
	TrainingBuild.set_class(player, &"frostgrave_summoner", 1)
	for n in 6:
		await _raise(Vector3(n - 3.0, 0.0, 1.0))
	var brute: int = _spawn_still(Vector3(0.0, 0.0, -3.0), BRUTE)
	for n in 3:
		_spawn_still(Vector3(n * 2.0 - 2.0, 0.0, -6.0))
	await _press()
	await frames(80)
	check("one for each, three on a tough one", _count_ice() == 6, "%d in ice" % _count_ice())
	check("they freeze together", ice.count_frozen() == 3 and ice.is_brittle(brute), "%d Frozen" % ice.count_frozen())
	var health: float = army.summons[0].health
	army.hurt(army.summons[0], 20.0)
	check("nothing hurts a summon in the ice", army.summons[0].health == health)
	await frames(180)
	check("the enemy is struck hard", horde.get_agent_health(1) < TOUGH and horde.get_agent_health(brute) < TOUGH)
	check("the summon steps out in a plate", plates.count() + plates.broken_count >= 6 and not army.summons[0].is_led, "%d plates, %d broken" % [plates.count(), plates.broken_count])
	await _reset()
	TrainingBuild.set_class(player, &"frostgrave_summoner", 1)
	for n in 6:
		_spawn_still(Vector3(n - 3.0, 0.0, -2.0))
	await _press()
	await frames(100)
	check("with no army four rise to do it", _count_ice() == 4, "%d" % _count_ice())
	await frames(200)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"frostgrave_summoner", 3)
	await _raise(Vector3(0.0, 0.0, 0.0))
	for n in 5:
		_spawn_still(Vector3(cos(n * 1.25), 0.0, sin(n * 1.25)) * 1.2 + Vector3(0.0, 0.0, -5.0))
	await _press()
	await _until(func() -> bool: return ice.count_frozen() >= 3, 330)
	check("Epic: the breaking ice freezes those around it", ice.count_frozen() >= 3, "%d Frozen" % ice.count_frozen())
	await _reset()
	TrainingBuild.set_class(player, &"frostgrave_summoner", 5)
	await _raise(Vector3(0.0, 0.0, 0.0))
	await _press()
	_kill(Vector3(4.0, 0.0, -4.0), true)
	_kill(Vector3(5.0, 0.0, -4.0), false)
	await frames(2)
	check("Mythic: one that dies Frozen gets up in its ice", plates.count_soldiers(IcePlates.SOURCE) == 1)
	await frames(620)
	_kill(Vector3(4.0, 0.0, -4.0), true)
	check("for ten seconds", plates.count_soldiers(IcePlates.SOURCE) == 0)
	TrainingBuild.clear_class(player)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"frozen_legion")
	await clear_horde()
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	place(OPEN_GROUND)
	await frames(4)
	plates = IcePlates.of(self)
	plates.broken_count = 0


func _raise(at: Vector3) -> Summon:
	var summon: Summon = army.raise_passing(at, 60.0, &"raise_warrior")
	summon.set_state(Summon.State.STANDING)
	await physics_frame
	return summon


func _kill(at: Vector3, is_frozen: bool) -> void:
	horde.spawn(0, at)
	var index: int = horde.get_count() - 1
	if is_frozen:
		ice.freeze(index, 4.0, true)
	horde.damage_agent(index, _make_hit(99999.0), Vector3.FORWARD)


func _make_hit(damage: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	return hit


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _get_ability(id: StringName) -> Ability:
	for ability in player.loadout.get_abilities():
		if ability.definition.id == id:
			return ability
	return null


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _count_ice() -> int:
	var total: int = 0
	for pair: ColdPair in army.find_children("*", "ColdPair", true, false):
		if pair.is_ice():
			total += 1
	return total


func _spawn_still(at: Vector3, type: int = 0) -> int:
	horde.spawn(type, at)
	var index: int = horde.get_count() - 1
	horde.agents.speeds[index] = 0.0
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	return index


func _add_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	return knight


func _until(is_done: Callable, most: int) -> void:
	for n in most:
		if is_done.call():
			return
		await physics_frame
