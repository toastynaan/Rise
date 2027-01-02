extends "res://tests/test_harness.gd"
## Tests the Infernal Legion Fusion (Fire + Necromancy): the burning dead,
## the three transformations, Funeral Pyre, Tower of the Damned and the
## class line. Run with: tests/run_all.sh infernal_legion

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BURNING: int = Status.Kind.BURNING

var burning: BurningDead


func _run_tests() -> void:
	burning = BurningDead.of(army)
	await _test_rising()
	await _test_limits()
	await _test_ember_guard()
	await _test_pyre_archers()
	await _test_open_grave()
	await _test_funeral_pyre()
	await _test_tower()
	await _test_class_line()


func _test_rising() -> void:
	section("The burning dead")
	await _reset()
	_kill(Vector3(0.0, 0.0, -3.0), false)
	check("an enemy that does not burn stays down", burning.get_count() == 0)
	_kill(Vector3(0.0, 0.0, -3.0), true)
	check("one that dies Burning gets up", burning.get_count() == 1)
	var dead: Summon = burning.get_all()[0]
	check("in flames", army.get_look(dead) == SummonLooks.Look.EMBER)
	for n in 6:
		_spawn_still(Vector3(cos(n) * 0.9, 0.0, -9.0 + sin(n) * 0.9))
	await _until(func() -> bool: return burning.get_count() == 0, 400)
	check("it runs at the nearest crowd", dead.position.distance_to(Vector3(0.0, 0.0, -9.0)) < 2.6, "%.1f m from it" % dead.position.distance_to(Vector3(0.0, 0.0, -9.0)))
	check("and explodes there", _count_hurt() >= 5 and _count_burning() >= 5, "%d hurt" % _count_hurt())
	check("its damage has a name", player.damage_log.get_amount(BurningDead.SOURCE) > 0.0)
	await _reset()
	for n in 6:
		horde.spawn(0, Vector3(cos(n) * 0.8, 0.0, -9.0 + sin(n) * 0.8))
		horde.status.apply(n, BURNING, 9.0, 0.01)
		horde.agents.healths[n] = 1.0
	await frames(3)
	burning.explode(Vector3(0.0, 0.0, -9.0), 1.0)
	await frames(3)
	check("those the explosion kills do not rise", horde.get_count() == 0 and burning.get_count() == 0, "%d left, %d risen" % [horde.get_count(), burning.get_count()])
	burning.raise(Vector3(0.0, 0.0, -3.0))
	var bursts: int = burning.burst_count
	await frames(300)
	check("alone it lasts for some time", burning.get_count() == 1)
	await frames(130)
	check("but no longer than six seconds", burning.get_count() == 0 and burning.burst_count == bursts + 1)
	var knight: BigEnemy = _add_knight(Vector3(0.0, 0.0, -6.0))
	knight.get_node("AI").set_physics_process(false)
	burning.raise(Vector3(0.0, 0.0, -2.0))
	await _until(func() -> bool: return knight.health.get_ratio() < 1.0, 400)
	check("a boss is run at too", knight.health.get_ratio() < 1.0)
	knight.free()


func _test_limits() -> void:
	section("Never too many")
	await _reset()
	for n in 30:
		_kill(Vector3(n % 6 - 3.0, 0.0, -4.0 - n / 6), true)
	check("twenty at most", burning.get_count() == BurningDead.MOST, "%d" % burning.get_count())
	await _reset()
	for n in 44:
		army.raise_passing(Vector3(n % 8 - 4.0, 0.0, 6.0 + n / 8), 30.0, &"raise_warrior")
	for n in 12:
		_kill(Vector3(n % 6 - 3.0, 0.0, -4.0), true)
	check("never past the army's limit, and nobody is pushed out", army.get_count() == ArmySim.MAX_BODIES and burning.get_count() == 6, "%d burning of %d" % [burning.get_count(), army.get_count()])


func _test_ember_guard() -> void:
	section("Ember Guard")
	await _reset()
	_take(&"raise_warrior", 3)
	await _until(func() -> bool: return army.count_of(ArmySim.Unit.WARRIOR) >= 1, 120)
	await frames(60)
	var warrior: Summon = army.get_warriors()[0]
	check("warriors are in flames", army.get_look(warrior) == SummonLooks.Look.EMBER)
	for n in 6:
		_spawn_still(warrior.position + Vector3(cos(n), 0.0, sin(n)) * 1.0)
	await _until(func() -> bool: return _count_burning() > 0, 240)
	check("what they strike burns", _count_burning() > 0)
	var bursts: int = burning.burst_count
	army.hurt(warrior, 99999.0)
	await frames(4)
	check("one that falls explodes", burning.burst_count == bursts + 1)


func _test_pyre_archers() -> void:
	section("Pyre Archers")
	await _reset()
	_take(&"raise_archer", 3)
	for n in 9:
		_spawn_still(Vector3(n % 3 * 1.1 - 1.1, 0.0, -2.0 - n / 3 * 1.1))
	await _until(func() -> bool: return _count_burning() >= 1, 900)
	check("arrows burn by themselves", _count_burning() >= 1)
	await _until(func() -> bool: return _count_burning() >= 5, 900)
	check("and fire jumps from one to the next", _count_burning() >= 5, "%d burn" % _count_burning())


func _test_open_grave() -> void:
	section("Open Grave")
	await _reset()
	_take(&"flame_strike", 3)
	_spawn_still(Vector3(0.0, 0.0, -4.0))
	await _until(func() -> bool: return burning.get_count() > 0, 300)
	silence_abilities()
	check("three climb out of the pillar", burning.get_count() == 3 or burning.get_count() == 6, "%d" % burning.get_count())


func _test_funeral_pyre() -> void:
	section("Funeral Pyre")
	await _reset()
	_take(&"funeral_pyre", 0)
	for n in 5:
		_spawn_still(Vector3(cos(n) * 1.5, 0.0, -3.0 + sin(n) * 1.5))
	await _until(func() -> bool: return _find("PyreFire") != null, 200)
	silence_abilities()
	var pyre: PyreFire = _find("PyreFire") as PyreFire
	check("with no army it still brings two", burning.get_count() == 2, "%d" % burning.get_count())
	check("it burns those near it", await _wait(func() -> bool: return _count_burning() >= 3, 120))
	pyre.free()
	await _reset()
	_take(&"raise_warrior", 0)
	await _until(func() -> bool: return army.count_of(ArmySim.Unit.WARRIOR) >= 1, 120)
	await frames(60)
	silence_abilities()
	pyre = PyreFire.new()
	pyre.hit = burning.make_hit(1.0)
	pyre.light_up(army, player.global_position + Vector3(0.0, 0.0, -4.0))
	var standing: int = army.count_of(ArmySim.Unit.WARRIOR)
	var souls: int = player.souls.current
	# Warriors roam, and the fire only answers for those who fall near it.
	var warrior: Summon = army.get_warriors()[0]
	warrior.position = pyre.global_position + Vector3(2.5, 0.0, 0.0)
	army.hurt(warrior, 99999.0)
	await frames(5)
	check("a warrior falls", army.count_of(ArmySim.Unit.WARRIOR) == standing - 1 and army.graves.count() == 1)
	await _until(func() -> bool: return pyre.returned == 1, 90)
	check("and walks back out of the fire", pyre.returned == 1 and army.count_of(ArmySim.Unit.WARRIOR) == standing)
	check("for free, and its grave closes", player.souls.current >= souls and army.graves.count() == 0)
	pyre.free()


func _test_tower() -> void:
	section("Tower of the Damned")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"tower_of_the_damned"))
	var way: Vector3 = SkillAim.get_flat_direction(player)
	await _press()
	check("with none alive, three climb out first", burning.get_count() == 3)
	await frames(45)
	var tower: DamnedTower = _find("DamnedTower") as DamnedTower
	check("and build the tower", tower != null and tower.bodies.size() == 3)
	var short: float = tower.get_length()
	await _until(func() -> bool: return _find("DamnedTower") == null, 200)
	check("nobody is left over", army.get_count() == 0)

	await _reset()
	for n in 20:
		burning.raise(OPEN_GROUND + Vector3(n % 5 - 2.0, 0.0, n / 5 - 1.0))
	await frames(48)
	for n in 11:
		_spawn_still(OPEN_GROUND + way * (2.5 + n))
	var beside: int = _spawn_still(OPEN_GROUND + way * 6.0 + way.cross(Vector3.UP) * 4.5)
	var count: int = burning.get_count()
	await _press()
	tower = _find("DamnedTower") as DamnedTower
	check("all of them climb on", tower.bodies.size() == count and count >= 15, "%d of %d" % [tower.bodies.size(), count])
	check("each makes it longer", tower.get_length() > short + 6.0, "%.1f m" % tower.get_length())
	var highest: float = 0.0
	for n in 180:
		await physics_frame
		if _find("DamnedTower") == null:
			break
		for summon in tower.bodies:
			highest = maxf(highest, summon.position.y)
	check("it stands high", highest > 8.0, "%.1f m" % highest)
	await frames(3)
	var hurt: int = _count(func(i: int) -> bool: return i != beside and _is_hurt(i))
	check("and explodes along its whole length", hurt >= 10, "%d of 11" % hurt)
	check("those beside it are spared", not _is_hurt(beside))


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"pyre_caller", 3)
	check("the class carries the tower", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"tower_of_the_damned")
	check("Infernal Legate at Epic", player.classes.get_display_name() == "Infernal Legate", player.classes.get_display_name())
	var way: Vector3 = SkillAim.get_flat_direction(player)
	for n in 4:
		horde.spawn(0, OPEN_GROUND + way * (3.0 + n * 0.5))
		horde.agents.speeds[n] = 0.0
	await _press()
	await _until(func() -> bool: return horde.get_count() == 0, 200)
	await frames(2)
	check("Ranks of Ash: those it kills get up burning", burning.get_count() >= 3, "%d" % burning.get_count())
	await _reset()
	TrainingBuild.set_class(player, &"pyre_caller", 5)
	check("it ends as Emperor of Ash", player.classes.get_display_name() == "Emperor of Ash")
	for n in 12:
		_spawn_still(OPEN_GROUND + Vector3(cos(n * 0.524), 0.0, sin(n * 0.524)) * 2.6)
	await _press()
	await _until(func() -> bool: return _count_hurt() >= 10, 240)
	check("the tower sweeps all around the player", _count_hurt() >= 10, "%d of 12" % _count_hurt())
	await _until(func() -> bool: return _find("DamnedTower") == null, 200)
	await _reset()


func _press() -> void:
	await frames(2)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _find(kind: String) -> Node:
	for node in arena.find_children("*", kind, true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


## Kills a new enemy at `at`, Burning or not.
func _kill(at: Vector3, burns: bool) -> void:
	horde.spawn(0, at)
	var index: int = horde.get_count() - 1
	if burns:
		horde.status.apply(index, BURNING, 9.0, 0.01)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 99999.0
	horde.damage_agent(index, hit, Vector3.FORWARD)


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _until(is_done: Callable, most_frames: int) -> void:
	await _wait(is_done, most_frames)


func _wait(is_done: Callable, most_frames: int) -> bool:
	for n in most_frames:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _add_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	return knight


func _is_hurt(index: int) -> bool:
	return horde.agents.healths[index] < TOUGH


func _count_hurt() -> int:
	return _count(_is_hurt)


func _count_burning() -> int:
	return _count(func(index: int) -> bool: return horde.status.has(index, BURNING))


func _count(test: Callable) -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(test.call(index))
	return count


## An empty arena, and a player with nothing but the Fusion.
func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"infernal_legion")
	for kind: String in ["PyreFire", "DamnedTower"]:
		for node in arena.find_children("*", kind, true, false):
			node.free()
	for summon in burning.get_all():
		burning.release(summon)
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	army.graves.clear()
	for patch in FirePatches.find(self).all:
		patch.die_down()
	await clear_horde()
	for summon in burning.get_all():
		burning.release(summon)
		army.dismiss(summon)
	await place(OPEN_GROUND)
	await frames(30)
