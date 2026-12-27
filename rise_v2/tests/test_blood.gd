extends "res://tests/test_harness.gd"
## Tests the Blood school: wounds, spilled blood, health as a price, every
## ability at every tier in both forms, what the tiers add, the passives,
## the skills and every step of both classes.
## Run with: tests/run_all.sh blood

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const ABILITIES: Array[StringName] = [&"blood_lance", &"leech_swarm", &"crimson_pool", &"hemorrhage", &"blood_rite"]


func _run_tests() -> void:
	await _test_wounds()
	await _test_spilled_blood()
	await _test_health_as_a_price()
	await _test_every_tier()
	await _test_tiers()
	await _test_passives()
	await _test_skills()
	await _test_reaper()
	await _test_bloodrager()


func _test_wounds() -> void:
	section("Wounds")
	await _reset()
	var body: int = spawn_tough(Vector3(0.0, 0.0, -12.0))
	var hit: HitInfo = _make_hit(10.0)
	for n in 9:
		horde.damage_agent(body, hit, Vector3.FORWARD)
	check("every Blood hit opens a wound", horde.wounds.get_count(body) == 9 and horde.status.has(body, Status.Kind.BLEEDING))
	await frames(2)
	check("nine wounds hold", horde.wounds.get_count(body) == 9)
	horde.damage_agent(body, hit, Vector3.FORWARD)
	await frames(2)
	var lost: float = TOUGH - horde.get_agent_health(0)
	check("the tenth bursts them all", horde.wounds.get_count(0) == 0 and not horde.status.has(0, Status.Kind.BLEEDING) and lost >= 179.0, "%.0f damage" % lost)

	var knight: BigEnemy = await _spawn_knight(Vector3(0.0, 0.0, -20.0))
	horde.wounds.open_boss(knight, 19, 10.0)
	check("a boss holds nineteen", horde.wounds.get_boss_count(knight) == 19)
	var full: float = knight.health.get_current_health()
	horde.wounds.open_boss(knight, 1, 10.0)
	check("and bursts at twenty", horde.wounds.get_boss_count(knight) == 0 and knight.health.get_current_health() < full)
	horde.wounds.open_boss(knight, 10, 100000.0)
	horde.wounds.burst_boss(knight)
	check("a burst never kills a boss", knight.is_alive(), "%.1f health" % knight.health.get_current_health())
	knight.queue_free()


func _test_spilled_blood() -> void:
	section("Spilled blood")
	await _reset()
	var blood: SpilledBlood = SpilledBlood.of(self)
	blood.drink(Vector3.ZERO, 200.0)
	var place: Vector3 = Vector3(0.0, 0.0, 0.0)
	blood.spill(place, 1.5)
	var cells: int = blood.get_count()
	check("a spill wets the cells it covers", cells > 6 and blood.is_wet(place) and not blood.is_wet(place + Vector3.RIGHT * 4.0), "%d cells" % cells)
	check("drinking uses it up", blood.drink(place, 3.0, 4) == 4 and blood.get_count() == cells - 4)
	blood.crawl(place + Vector3.RIGHT * 6.0, 3.0)
	check("it can crawl", blood.is_wet(place + Vector3.RIGHT * 3.0) and not blood.is_wet(place + Vector3.LEFT * 1.0))
	for n in 40:
		blood.spill(Vector3(randf_range(-15.0, 15.0), 0.0, randf_range(-15.0, 15.0)), 2.5)
	check("the floor holds a capped amount", blood.get_count() <= SpilledBlood.CAPACITY, "%d cells" % blood.get_count())
	await frames(490)
	check("it dries after eight seconds", blood.get_count() == 0, "%d cells" % blood.get_count())
	var body: int = spawn_tough(Vector3(0.0, 0.0, -14.0))
	horde.wounds.open(body, 5, 1.0)
	await frames(150)
	check("Bleeding enemies drip", blood.get_count() > 0, "%d cells" % blood.get_count())


func _test_health_as_a_price() -> void:
	section("Health as a price")
	await _reset()
	_set_health(100.0)
	check("a price is paid", player.blood.pay(10.0) == 1.0 and is_equal_approx(health.get_current_health(), 90.0))
	_set_health(33.0)
	check("not below 30%", player.blood.pay(4.0) == 0.5 and is_equal_approx(health.get_current_health(), 33.0))
	health.spend(1000.0)
	check("spending never kills", not health.is_dead() and health.get_current_health() > 0.0)
	_set_health(50.0)
	player.blood.heal(500.0)
	await frames(60)
	check("healing is capped at 3 and 1% a second", absf(health.get_current_health() - 54.0) < 0.3, "%.1f" % health.get_current_health())
	await frames(240)
	check("and little of it waits", health.get_current_health() <= 70.5, "%.1f" % health.get_current_health())


func _test_every_tier() -> void:
	section("Every tier and form")
	for id in ABILITIES:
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
	_set_health(100.0)
	for n in 12:
		var body: int = spawn_tough(Vector3(-2.4 + 1.6 * (n % 4), 0.0, 0.5 - 1.1 * floorf(n / 4.0)))
		horde.wounds.open(body, 3, 1.0)
	horde.spawn(1, Vector3(2.0, 0.0, 1.0))
	TrainingBuild.set_ability(player, id, tier, form)
	await frames(75)
	var total: float = 0.0
	for index in horde.get_count():
		total += horde.agents.max_healths[index] - horde.get_agent_health(index)
	remove_abilities()
	return total


func _test_tiers() -> void:
	section("What the tiers add")
	await _reset()
	await frames(120)
	SpilledBlood.of(self).drink(Vector3.ZERO, 200.0)
	spawn_tough(Vector3(0.0, 0.0, -9.0))
	give(&"blood_lance", 1)
	await frames(65)
	check("Red Line wets the floor", SpilledBlood.of(self).get_count() > 5)
	remove_abilities()

	await _reset()
	spawn_tough(Vector3(0.0, 0.0, -2.0))
	horde.spawn(1, Vector3(0.0, 0.0, -6.0))
	horde.agents.healths[1] = TOUGH * 2.0
	give(&"blood_lance", 2, 0)
	await frames(70)
	check("Impale pins the toughest", horde.bodies.has(1, HordeBodies.Flag.HELD) and not horde.bodies.has(0, HordeBodies.Flag.HELD))
	remove_abilities()

	await _reset()
	for n in 6:
		spawn_tough(Vector3(6.0 * cos(n), 0.0, -2.0 + 5.0 * sin(n)))
	give(&"blood_lance", 5, 1)
	var hunters: int = 0
	for n in 200:
		await physics_frame
		hunters = maxi(hunters, get_tree().get_nodes_in_group(BloodLanceShot.HUNTER_GROUP).size())
	check("Heartseeker hunts, at most three at once", hunters > 0 and hunters <= 3, "%d" % hunters)
	remove_abilities()

	await _reset()
	for n in 5:
		spawn_tough(Vector3(-2.0 + n, 0.0, -2.0))
	give(&"leech_swarm", 4, 0)
	await frames(330)
	var circling: int = 0
	var has_queen: bool = false
	for node in arena.get_children():
		if node is Leech:
			circling += int(node.state == Leech.State.CIRCLING)
			has_queen = has_queen or node.gives_birth.is_valid()
	check("leeches come home and circle, the Queen stays", circling > 0 and has_queen, "%d circling" % circling)
	remove_abilities()
	await frames(3)
	check("losing the ability takes its leeches", not arena.get_children().any(func(node: Node) -> bool: return node is Leech))

	await _reset()
	for n in 8:
		spawn_tough(Vector3(-1.5 + 0.8 * (n % 4), 0.0, -5.0 - (n / 4)))
	give(&"crimson_pool", 4, 0)
	await frames(100)
	silence_abilities()
	var sunk: int = 0
	for index in horde.get_count():
		sunk += int(horde.get_agent_position(index).y < -0.2 and horde.agents.slows[index] < 0.2)
	check("Deep Pool: they sink and barely move", sunk >= 4, "%d of 8" % sunk)
	var had_tide: bool = false
	for n in 420:
		await physics_frame
		had_tide = had_tide or arena.get_children().any(func(node: Node) -> bool: return node is RedTide)
	check("Red Tide rises when it ends", had_tide)
	var slowed: int = 0
	for index in horde.get_count():
		slowed += int(horde.agents.slows[index] < 0.99)
	check("and the pool lets go of them", slowed == 0, "%d still slow" % slowed)
	remove_abilities()

	await _reset()
	horde.spawn(0, Vector3(0.0, 0.0, -4.0))
	horde.wounds.open(0, 9, 5.0)
	var beside: int = spawn_tough(Vector3(1.5, 0.0, -4.0))
	horde.wounds.open(beside, 3, 5.0)
	give(&"hemorrhage", 4, 1)
	raise(&"hemorrhage", "damage", 2)
	await frames(45)
	check("Bursting Heart sets off the one beside", horde.get_count() == 1 and horde.get_agent_health(0) < TOUGH - 20.0)
	remove_abilities()

	await _reset()
	horde.spawn(1, Vector3(0.0, 0.0, -4.0))
	horde.agents.healths[0] = TOUGH
	horde.wounds.open(0, 4, 5.0)
	give(&"hemorrhage", 3, 0)
	await frames(200)
	check("Slow Death keeps it bleeding", horde.wounds.get_count(0) >= 4, "%d wounds" % horde.wounds.get_count(0))
	remove_abilities()

	await _reset()
	_set_health(100.0)
	spawn_tough(Vector3(1.0, 0.0, 2.0))
	give(&"blood_rite", 5, 0)
	await frames(50)
	check("Blood Rite costs health", health.get_current_health() < 95.0, "%.1f left" % health.get_current_health())
	check("Blood Moon doubles every wound", horde.wounds.rules.weight == 2)
	var before: float = horde.get_agent_health(0)
	silence_abilities()
	horde.wounds.open(0, 1, 1.0)
	_hurt(12.0)
	check("Red Communion shares the player's pain", before - horde.get_agent_health(0) >= 12.0)
	remove_abilities()
	await frames(2)
	check("the moon goes with the ability", horde.wounds.rules.weight == 1)


func _test_passives() -> void:
	section("Passives")
	await _reset()
	player.traits.add(&"open_wounds")
	await frames(2)
	var body: int = spawn_tough(Vector3(0.0, 0.0, -12.0))
	horde.wounds.open(body, 4, 1.0)
	var pace: float = horde.agents.slows[body]
	horde.wounds.open(body, 1, 1.0)
	check("Open Wounds slows at five wounds", pace == 1.0 and is_equal_approx(horde.agents.slows[body], 0.75))
	player.traits.remove(&"open_wounds")

	await _reset()
	player.traits.add(&"red_footprints")
	_set_health(50.0)
	var blood: SpilledBlood = SpilledBlood.of(self)
	for n in 8:
		blood.spill(Vector3(0.0, 0.0, 2.0 - n), 0.8)
	var wet: int = blood.get_count()
	_run_forward()
	await frames(80)
	release_all()
	check("Red Footprints drinks and heals", blood.get_count() < wet and health.get_current_health() > 52.0, "%.1f health" % health.get_current_health())
	player.traits.remove(&"red_footprints")

	await _reset()
	player.traits.add(&"blood_debt")
	await frames(2)
	_set_health(100.0)
	player.blood.pay(20.0)
	await frames(30)
	check("Blood Debt waits for a kill", is_equal_approx(health.get_current_health(), 80.0))
	_kill_one()
	await frames(310)
	check("then pays it back", health.get_current_health() > 99.0, "%.1f" % health.get_current_health())
	player.traits.remove(&"blood_debt")


func _test_skills() -> void:
	section("Skills")
	await _reset()
	player.skills.equip(SkillSlots.Slot.MOVEMENT, player.ability_pool.find(&"blood_mist"))
	for n in 5:
		spawn_tough(Vector3(0.0, 0.0, 1.0 - 1.4 * n))
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.3)
	Input.action_press("move_forward")
	await frames(2)
	health.invulnerable = false
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	_set_health(100.0)
	await frames(15)
	health.take_damage(50.0)
	check("Blood Mist cannot be hurt or seen", health.get_current_health() == 100.0 and not player.get_node("VisualRoot").visible)
	await frames(20)
	health.invulnerable = true
	release_all()
	check("and wounds all it passes", _count_wounded() == 5 and player.get_node("VisualRoot").visible, "%d of 5" % _count_wounded())

	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"exsanguinate"))
	_set_health(50.0)
	for n in 6:
		horde.wounds.open(spawn_tough(Vector3(-3.0 + n, 0.0, -6.0)), 5, 10.0)
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.3)
	await frames(3)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(90)
	check("Exsanguinate bursts what bleeds and heals", _count_wounded() == 0 and health.get_current_health() > 53.5, "%.1f health" % health.get_current_health())
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	check("with nothing Bleeding it wounds", _count_wounded() > 0)


func _test_reaper() -> void:
	section("Blood Reaper")
	await _reset()
	TrainingBuild.set_class(player, &"blood_reaper", 5)
	await frames(3)
	check("the class brings Exsanguinate and Blood Mist", player.skills.has_equipped(player.ability_pool.find(&"exsanguinate")) and player.skills.has_equipped(player.ability_pool.find(&"blood_mist")))
	_set_health(50.0)
	var first: int = spawn_tough(Vector3(0.0, 0.0, -14.0))
	var second: int = spawn_tough(Vector3(1.0, 0.0, -14.0))
	horde.status.apply(first, Status.Kind.CHILLED, 9.0, 0.1)
	horde.wounds.open(first, 1, 1.0)
	horde.wounds.open(second, 1, 1.0)
	check("Thin Blood: another state takes two wounds", horde.wounds.get_count(first) == 2 and horde.wounds.get_count(second) == 1)
	horde.wounds.open(second, 9, 1.0)
	await frames(3)
	check("Ripe: ten wounds kill, and wound the one beside", horde.get_count() == 1 and horde.wounds.get_count(0) >= 3, "%d wounds" % horde.wounds.get_count(0))
	await frames(20)
	check("Bloodthirst heals", health.get_current_health() > 50.5)
	_set_health(100.0)
	player.blood.heal(20.0)
	await frames(60)
	var shell: float = health.shell
	_hurt(3.0)
	check("Red Shell takes the blow", shell > 2.5 and is_equal_approx(health.get_current_health(), 100.0), "%.1f shell" % shell)

	await _reset()
	await frames(80)
	var blood: SpilledBlood = SpilledBlood.of(self)
	blood.drink(Vector3.ZERO, 200.0)
	spawn_tough(Vector3(0.0, 0.0, -6.0))
	horde.bodies.hold(0, 5.0)
	blood.spill(Vector3(0.0, 0.0, -7.5), 0.8)
	await frames(80)
	check("The Red Harvest: blood crawls and wounds", horde.wounds.get_count(0) > 0 and not blood.is_wet(Vector3(0.0, 0.0, -7.5)))
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.3)
	await frames(2)
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(45)
	check("Blood Returned sends lances out", arena.get_children().any(func(node: Node) -> bool: return node is BloodLanceShot))
	TrainingBuild.clear_class(player)
	await frames(3)
	check("losing the class puts the rules back", not horde.wounds.rules.is_ripe and not horde.wounds.rules.thins_blood and health.shell == 0.0)


func _test_bloodrager() -> void:
	section("Bloodrager")
	await _reset()
	_set_health(100.0)
	TrainingBuild.set_class(player, &"bloodrager", 5)
	await frames(3)
	var calm: float = player.stats.get_cooldown_rate()
	_set_health(50.0)
	await frames(2)
	check("Red Haze quickens a hurt player", player.stats.get_cooldown_rate() > calm + 0.3)
	player.blood.pay(5.0)
	check("Blood Price repeats another school once", not player.blood.claim_echo(Schools.School.BLOOD) and player.blood.claim_echo(Schools.School.FORCE) and not player.blood.claim_echo(Schools.School.FORCE))
	_set_health(35.0)
	await frames(2)
	check("Cornered: the crowd cannot push", (player.get_node("CrowdPush") as PlayerCrowdPush).is_ignored)
	check("Nothing to Lose: Blood is free", player.blood.pay(20.0) == 1.0 and health.get_current_health() >= 35.0)
	_kill_one()
	await frames(20)
	check("and a kill heals", health.get_current_health() > 35.3, "%.1f" % health.get_current_health())

	await _reset()
	_set_health(100.0)
	await frames(2)
	spawn_ring(9, OPEN_GROUND, 3.0)
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	await frames(2)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	var after_nine: float = health.get_current_health()
	check("Offering costs a third", absf(after_nine - 66.7) < 1.0, "%.1f left" % after_nine)
	await frames(3)
	check("and throws and wounds", horde.get_count() == 1 and horde.wounds.get_count(0) == 3 and horde.bodies.has(0, HordeBodies.Flag.FLYING))
	await _reset()
	_set_health(100.0)
	spawn_ring(12, OPEN_GROUND, 3.0)
	await frames(2)
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	check("Paid in Full: ten kills give it back", health.get_current_health() > 99.0)

	await _reset()
	await frames(5)
	_hurt(1000.0)
	check("Too Angry to Die: a fatal blow does not kill", not health.is_dead())
	spawn_ring(32, OPEN_GROUND, 5.0)
	await frames(2)
	await clear_horde()
	check("thirty kills bring the player back", health.get_current_health() >= 29.0, "%.1f" % health.get_current_health())
	await frames(320)
	check("and they live on", not health.is_dead())
	TrainingBuild.clear_class(player)
	await frames(2)
	check("losing the class puts the rules back", is_equal_approx(player.stats.get_cooldown_rate(), calm) and not player.blood.is_free)


func _make_hit(damage: float) -> HitInfo:
	return player.offense.make_hit(HitInfo.Kind.BLUNT, damage, 0.0, Schools.School.BLOOD)


func _spawn_knight(place_at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	arena.add_child(knight)
	knight.global_position = place_at
	await frames(2)
	return knight


func _set_health(amount: float) -> void:
	health.heal(1000.0)
	health.spend(health.get_current_health() - amount)


func _hurt(amount: float) -> void:
	health.invulnerable = false
	health.take_damage(amount)
	health.invulnerable = true


func _kill_one() -> void:
	horde.spawn(0, Vector3(0.0, 0.0, -10.0))
	horde.damage_agent(horde.get_count() - 1, _make_hit(1000.0), Vector3.FORWARD)


func _count_wounded() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(horde.wounds.get_count(index) > 0)
	return count


func _run_forward() -> void:
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.3)
	Input.action_press("move_forward")


func _reset() -> void:
	release_all()
	await clear_horde()
	await place(OPEN_GROUND)
	player.blood.set("_healing", 0.0)
