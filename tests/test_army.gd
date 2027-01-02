extends "res://tests/test_harness.gd"
## Tests for Necromancy: raising summons, Souls, the army fighting and
## dying, Command, and the Necromancy classes.

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)


func _run_tests() -> void:
	await _test_raising()
	await _test_fighting()
	await _test_classes()


func _test_raising() -> void:
	section("Raising and Souls")
	await place(OPEN_GROUND)
	# The slow trickle of Souls would blur the counts checked below.
	player.souls.trickle_interval = 0.0
	give(&"raise_warrior")
	await frames(120)
	check("a new Raise Warrior raises one warrior", army.count_of(ArmySim.Unit.WARRIOR) == 1,
		"%d warriors" % army.count_of(ArmySim.Unit.WARRIOR))
	raise(&"raise_warrior", "count", 3)
	await frames(240)
	check("upgrades raise more warriors for free", army.count_of(ArmySim.Unit.WARRIOR) == 4,
		"%d warriors" % army.count_of(ArmySim.Unit.WARRIOR))

	army.dismiss(army.summons[0])
	await frames(120)
	check("with no Souls a fallen warrior stays down", army.get_count() == 3, "%d in the army" % army.get_count())
	player.souls.add(10)
	await frames(120)
	check("Souls pay to raise it again", army.get_count() == 4 and player.souls.current == 7,
		"%d in the army, %d Souls" % [army.get_count(), player.souls.current])

	var before: int = player.souls.current
	for n in player.souls.kills_per_soul:
		horde.spawn(0, Vector3(30.0 + n, 0.0, 30.0))
	await frames(2)
	await clear_horde()
	check("a few kills give a Soul", player.souls.current == before + 1, "%d then %d" % [before, player.souls.current])

	raise(&"raise_warrior", "count", 3)
	give(&"raise_archer")
	raise(&"raise_archer", "count", 1)
	give(&"bone_colossus")
	await frames(400)
	check("upgrades and other summons grow the army", army.count_of(ArmySim.Unit.WARRIOR) == 7
		and army.count_of(ArmySim.Unit.ARCHER) == 2 and army.count_of(ArmySim.Unit.COLOSSUS) == 1,
		"%d warriors, %d archers, %d colossi" % [army.count_of(ArmySim.Unit.WARRIOR),
		army.count_of(ArmySim.Unit.ARCHER), army.count_of(ArmySim.Unit.COLOSSUS)])


func _test_fighting() -> void:
	section("The army fights")
	for n in 30:
		horde.spawn(0, Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-12.0, -6.0)))
	await frames(360)
	check("the army kills a group with no help", horde.get_count() <= 3, "%d of 30 left" % horde.get_count())
	await clear_horde()

	# Follow the player.
	await place(Vector3(14.0, 0.0, 3.0))
	await frames(240)
	check("the army follows the player", _get_army_distance() < 7.0, "%.1f m away on average" % _get_army_distance())

	# Command.
	player.souls.add(50)
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"command"))
	army.command.give(Vector3(0.0, 0.0, -10.0), 4.0, 2.0)
	await frames(150)
	var total: float = 0.0
	for summon in army.summons:
		total += summon.position.distance_to(Vector3(0.0, 0.0, -10.0))
	check("Command sends the army to a point", total / army.get_count() < 5.0, "%.1f m from it" % (total / army.get_count()))
	await frames(200)

	# Summons die.
	await place(OPEN_GROUND)
	player.souls.spend(player.souls.current)
	var size: int = army.get_count()
	for n in 150:
		horde.spawn(1, Vector3(randf_range(-9.0, 9.0), 0.0, randf_range(-6.0, 12.0)))
	await frames(600)
	check("a strong swarm kills summons", army.get_count() < size, "%d of %d left" % [army.get_count(), size])
	await clear_horde()


func _test_classes() -> void:
	section("Necromancy classes")
	for ability in player.loadout.get_abilities():
		ability.set_physics_process(false)
	while army.get_count() > 0:
		army.dismiss(army.summons[0])
	for n in 6:
		army.raise(ArmySim.Unit.WARRIOR, OPEN_GROUND + Vector3(n - 2.5, 0.0, 1.5))
	# They climb out of the floor first.
	await frames(50)

	# Deathblade: warriors copy the slash.
	player.traits.add(&"deathblade")
	_spawn_group(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	# One that the warriors cannot kill before the player strikes.
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0))
	give(&"severing_slash")
	for n in 30:
		await frames(4)
		if _count_waves() >= 2:
			break
	check("warriors copy Severing Slash", _count_waves() >= 2,
		"%d waves in flight" % _count_waves())
	player.loadout.get_abilities().back().set_physics_process(false)
	await clear_horde()

	# Grave Warlord: Grasp throws skeletons.
	player.traits.add(&"grave_tide")
	_spawn_group(Vector3(0.0, 0.0, -13.0))
	await frames(2)
	var enemies: int = horde.get_count()
	give(&"gravity_throw")
	# The throw and the landing come at slightly different times from
	# run to run, so watch for two seconds.
	var most_thrown: int = 0
	var fewest_enemies: int = enemies
	for n in 24:
		await frames(5)
		most_thrown = maxi(most_thrown, army.throws.count_in_air())
		fewest_enemies = mini(fewest_enemies, horde.get_count())
	check("Grasp hurls a skeleton", most_thrown > 0 and army.get_count() == 6, "%d thrown, %d in the army" % [most_thrown, army.get_count()])
	check("the thrown skeleton kills where it lands", fewest_enemies < enemies, "%d of %d left" % [fewest_enemies, enemies])


func _spawn_group(center: Vector3) -> void:
	for n in 10:
		var angle: float = TAU * n / 10.0
		horde.spawn(0, center + Vector3(cos(angle), 0.0, sin(angle)) * 1.2)


func _count_waves() -> int:
	var count: int = 0
	for child in arena.get_children():
		if child is SlashWave:
			count += 1
	return count


func _get_army_distance() -> float:
	var total: float = 0.0
	for summon in army.summons:
		total += summon.position.distance_to(player.global_position)
	return total / maxf(army.get_count(), 1.0)
