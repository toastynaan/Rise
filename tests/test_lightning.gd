extends "res://tests/test_harness.gd"
## Tests the Lightning school: how every move begins, each ability at every tier and form, the
## rules of Shocked and numb, the plain calls for the Fusions, the passives,
## the skills and every class step.
## Run with: tests/run_all.sh lightning

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const FAR_AWAY: Vector3 = Vector3(-30.0, 0.0, 30.0)
const ABILITIES: Array[StringName] = [&"lightning_strike", &"lightning_area", &"lightning_ball", &"thunder_wave", &"lightning_spear", &"chain_lightning"]
const PASSIVES: Array[StringName] = [&"conductor", &"slip_through", &"last_spark"]
const BIG_ENEMY: PackedScene = preload("res://scenes/enemies/knight.tscn")
const PRIMARY: int = SkillSlots.Slot.PRIMARY

var shock: ShockRules


func _run_tests() -> void:
	shock = ShockRules.find(self)
	await _test_base()
	await _test_tiers()
	await _test_shock()
	await _test_bosses()
	await _test_bolt()
	await _test_chain()
	await _test_storm()
	await _test_field()
	await _test_bolts()
	await _test_deaths()
	await _test_ball()
	await _test_passives()
	await _test_step()
	await _test_stormcaller()
	await _test_stormrunner()


## As its card is first picked, a move takes one enemy at a time: it stands still,
## is not pushed, and burns. Nothing jumps to anybody else.
func _test_base() -> void:
	section("How every move begins")
	for id in ABILITIES:
		if id == &"lightning_area":
			continue
		await _reset()
		for n in 5:
			spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.6) + _around(n, 5, 0.7))
		horde.agents.speeds.fill(0.0)
		var ability: Ability = _use(id, 0, 0, 1)
		check("%s strikes" % id, await _wait_for(func() -> bool: return _count_hurt(0.1) > 0, 200))
		ability.set("_cooldown_left", 99.0)
		for ball in LightningBall.get_all(self):
			ball.interval = 99.0
			ball._strike_wait = 99.0
		var hurt: int = _count_hurt(0.1)
		var who: int = range(5).filter(func(n: int) -> bool: return horde.get_agent_health(n) < TOUGH)[0]
		var at: Vector3 = horde.get_agent_position(who)
		check("%s: one enemy, and it is stunned" % id, hurt == 1 and horde.status.shock.currents.is_stunned(horde.agents.serials[who]), "%d hurt" % hurt)
		var before: float = horde.get_agent_health(who)
		await frames(20)
		check("%s: it is not pushed" % id, Vector3(at - horde.get_agent_position(who)).slide(Vector3.UP).length() < 0.25, "%.2f m" % Vector3(at - horde.get_agent_position(who)).slide(Vector3.UP).length())
		check("%s: it burns" % id, horde.get_agent_health(who) < before)
		horde.damage_agent(who, _make_hit(1.0), Vector3.ZERO)
		await frames(4)
		check("%s: nothing jumps" % id, _count_hurt(0.1) == 1, "%d hurt" % _count_hurt(0.1))


## Every ability at every tier and both forms hurts something.
func _test_tiers() -> void:
	section("Every tier and form")
	for id in ABILITIES:
		var definition: AbilityDefinition = player.ability_pool.find(id)
		var top: int = AbilityTier.Tier.LEGENDARY
		if not definition.get_options(AbilityTier.Tier.MYTHIC, []).is_empty():
			top = AbilityTier.Tier.MYTHIC
		check("%s has the ranks its top tier allows" % id, definition.get_total_ranks() >= AbilityTier.MAX_RANK[top], "%d ranks" % definition.get_total_ranks())
		for tier in top + 1:
			for form in 2:
				if form == 1 and tier < AbilityTier.Tier.RARE:
					continue
				await _reset()
				_spawn_crowd()
				var before: float = player.damage_log.get_amount(id)
				_use(id, tier, form, 3)
				var dealt: bool = await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > before, 120)
				await frames(30)
				check("%s, tier %d, form %d" % [id, tier, form], dealt, "%.0f damage" % (player.damage_log.get_amount(id) - before))


func _test_shock() -> void:
	section("Shocked and numb")
	await _reset()
	var first: int = spawn_tough(FAR_AWAY)
	var second: int = spawn_tough(FAR_AWAY + Vector3(2.0, 0.0, 0.0))
	await frames(1)
	shock.shock(first, 5.0, 30.0)
	check("the finder", shock.find_shocked_near(FAR_AWAY, 3.0).size() == 1)
	check("discharge", shock.discharge(first) and not shock.is_shocked(first))
	await frames(2)
	check("an arc jumps on and Shocks", is_equal_approx(TOUGH - horde.get_agent_health(second), 30.0) and shock.is_shocked(second))
	check("the arc does not discharge who it hits", not shock.is_numb(second))
	check("a discharged enemy is numb", shock.is_open(first))
	await frames(55)
	check("for a moment", not shock.is_numb(first))
	shock.shock(first, 5.0, 30.0)
	shock.discharge(first)
	check("and not again for a while", not shock.is_numb(first))
	await _reset()
	var brute: int = _spawn_brute(FAR_AWAY)
	shock.shock(brute, 5.0, 40.0)
	shock.discharge(brute)
	await frames(3)
	check("Earthing: a heavy one alone takes its own arc", is_equal_approx(TOUGH - horde.get_agent_health(brute), 40.0))
	check("a heavy numb one still blocks", shock.is_numb(brute) and not shock.is_open(brute))
	await _reset()
	first = spawn_tough(FAR_AWAY)
	second = spawn_tough(FAR_AWAY + Vector3(7.0, 0.0, 0.0))
	shock.shock(first, 5.0, 30.0)
	shock.soak(first, 4.0)
	shock.discharge(first)
	await frames(2)
	check("an arc jumps twice as far from a wet one", shock.is_shocked(second))
	await _reset()
	health.invulnerable = false
	health.heal(1000.0)
	var full: float = health.get_current_health()
	first = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, 0.5))
	shock.make_numb(first)
	await frames(30)
	check("a numb touch does no harm", health.get_current_health() == full)
	check("and then it does again", await _wait_for(func() -> bool: return health.get_current_health() < full, 120))
	health.invulnerable = true


func _test_bosses() -> void:
	section("Bosses")
	await _reset()
	var knight: BigEnemy = _add_boss(FAR_AWAY)
	await frames(2)
	player.traits.add(&"last_spark")
	await frames(1)
	var hit: HitInfo = _make_hit(10.0)
	hit.status = Status.Kind.SHOCKED
	hit.status_time = 5.0
	hit.status_power = 50.0
	knight.take_hit(hit, Vector3.ZERO)
	check("a boss can be Shocked", shock.is_boss_shocked(knight) and shock.find_shocked_bosses(FAR_AWAY, 5.0).size() == 1)
	var before: float = knight.health.get_current_health()
	knight.take_hit(_make_hit(10.0), Vector3.ZERO)
	await frames(3)
	check("the next hit discharges it into itself", is_equal_approx(before - knight.health.get_current_health(), 60.0), "lost %.0f" % (before - knight.health.get_current_health()))
	knight.queue_free()


func _test_bolt() -> void:
	section("Lightning Strike")
	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -3.0), 1, 0.0)
	_use(&"lightning_strike", 3, 0, 1)
	check("the floor stays live", await _wait_for(func() -> bool: return FloorCharges.of(self).count_live() > 0, 30))
	silence_abilities()
	var late: int = spawn_tough(Vector3(0.9, 0.0, -3.0))
	horde.bodies.hold(late, 3.0)
	check("whoever steps on it is Shocked", await _wait_for(func() -> bool: return shock.is_shocked(late), 20))
	var before: float = player.damage_log.get_amount(&"lightning_strike")
	await frames(65)
	check("the mark is struck again", player.damage_log.get_amount(&"lightning_strike") > before)
	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -4.0), 12, 3.0)
	_use(&"lightning_strike", 5, 0, 8)
	check("a fifth bolt walks", await _wait_for(func() -> bool: return _find_all("WalkingBolt").size() == 1, 200))
	await frames(100)
	check("one at a time", _find_all("WalkingBolt").size() <= 1)


func _test_chain() -> void:
	section("Chain Lightning")
	await _reset()
	for n in 10:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0 - n * 2.0)), 9.0)
	for n in range(1, 4):
		shock.shock(n, 9.0, 1.0)
	_use(&"chain_lightning", 1, 0, 1)
	await frames(20)
	check("Shocked enemies cost no jump", _count_hurt(5.0) == 5, "%d struck" % _count_hurt(5.0))
	await _reset()
	for n in 3:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(2.0 + n, 0.0, 0.0)), 9.0)
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(-7.0 - n, 0.0, 0.0)), 9.0)
	_use(&"chain_lightning", 3, 0, 2)
	await frames(20)
	check("Full Circuit reaches the other side", _count_hurt(5.0) == 6, "%d struck" % _count_hurt(5.0))
	await _reset()
	for n in 60:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(n % 10 - 5, 0.0, -2.0 - floorf(n / 10.0))), 9.0)
	_use(&"chain_lightning", 5, 0, 1)
	await frames(48)
	var struck: int = _count_hurt(5.0)
	var before: float = _get_total_loss()
	silence_abilities()
	check("Living Current has a limit", struck >= 38 and struck <= 50, "%d struck" % struck)
	check("The Grid is struck at the end", await _wait_for(func() -> bool: return _get_total_loss() > before + 500.0, 40), "%.0f damage" % (_get_total_loss() - before))


func _test_storm() -> void:
	section("Thunderstorm, a form of Lightning Strike")
	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -4.0), 10, 3.0)
	_use(&"lightning_strike", 4, 0, 1)
	check("the first strike brings a storm", await _wait_for(func() -> bool: return _find_all("StormCloud").size() == 1, 30))
	silence_abilities()
	await frames(150)
	check("it strikes one after another", _count_hurt(5.0) >= 3, "%d struck" % _count_hurt(5.0))
	check("and it ends", await _wait_for(func() -> bool: return _find_all("StormCloud").is_empty(), 120))


func _test_field() -> void:
	section("Lightning Aura")
	await _reset()
	for n in 6:
		spawn_tough(OPEN_GROUND + _around(n, 6, 2.0))
	var outside: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	horde.agents.speeds.fill(0.0)
	_use(&"lightning_area", 0, 0, 1)
	check("it hurts everyone in the circle", await _wait_for(func() -> bool: return _count_hurt(0.1) == 6, 60), "%d hurt" % _count_hurt(0.1))
	check("and nobody outside", horde.get_agent_health(outside) == TOUGH)
	check("they are slowed, not stunned", is_equal_approx(horde.agents.slows[0], 0.65) and not horde.status.shock.currents.is_stunned(horde.agents.serials[0]) and not shock.is_numb(0), "%.2f" % horde.agents.slows[0])
	await frames(40)
	check("again and again", horde.get_agent_health(0) <= TOUGH - 6.0 + 0.1, "lost %.1f" % (TOUGH - horde.get_agent_health(0)))
	remove_abilities()
	await frames(70)
	check("out of it they walk at full speed", is_equal_approx(horde.agents.slows[0], 1.0))
	await _reset()
	var ability: Ability = _use(&"lightning_area", 3, 0, 1)
	Input.action_press("move_forward")
	await frames(24)
	var ahead: int = spawn_tough(player.global_position + Vector3(0.0, 0.0, -7.0))
	check("while running it reaches far ahead", await _wait_for(func() -> bool: return horde.get_agent_health(ahead) < TOUGH, 30))
	release_all()
	await _reset()
	ability = _use(&"lightning_area", 4, 0, 1)
	ability.set("_cooldown_left", 9.0)
	await _hold_crowd(OPEN_GROUND, 12, 2.4)
	for n in 12:
		shock.shock(n, 5.0, 5.0)
	check("Trip Switch sets the ring off", await _wait_for(func() -> bool: return shock.is_numb(0) and shock.is_numb(5) and shock.is_numb(11), 30))


func _test_bolts() -> void:
	section("Chain Lightning, more bolts")
	for count in [1, 2, 3]:
		await _reset()
		for n in 6:
			spawn_tough(OPEN_GROUND + _around(n, 6, 5.0))
		horde.agents.speeds.fill(0.0)
		var ability: Ability = _use(&"chain_lightning", 0, 0, 1)
		ability.get("_values")["chains"] = float(count)
		await _wait_for(func() -> bool: return _count_hurt(0.1) > 0, 60)
		ability.set("_cooldown_left", 99.0)
		await frames(4)
		check("%d at once strike as many enemies" % count, _count_hurt(0.1) == count, "%d hurt" % _count_hurt(0.1))


func _test_deaths() -> void:
	section("Deaths stay in one piece")
	var deaths: Array[DeathInfo] = []
	var note: Callable = func(death: DeathInfo) -> void: deaths.append(death)
	horde.agent_killed.connect(note)
	for id in ABILITIES:
		await _reset()
		deaths.clear()
		horde.health_scale = 0.05
		for n in 3:
			horde.spawn(0, OPEN_GROUND + Vector3(0.0, 0.0, -2.6) + _around(n, 3, 0.5))
		horde.health_scale = 1.0
		_use(id, 0, 0, 1)
		await _wait_for(func() -> bool: return not deaths.is_empty(), 200)
		var is_whole: bool = not deaths.is_empty() and deaths.all(func(death: DeathInfo) -> bool: return death.overkill == 0.0 and death.kind == HitInfo.Kind.BLUNT)
		check("%s kills without tearing the body apart" % id, is_whole, "%d dead" % deaths.size())
		var has_hole: bool = not deaths.is_empty() and deaths[0].get_bore_turn() > 0.0
		check("%s: a hole only from the spear" % id, has_hole == (id == &"lightning_spear"))
	horde.agent_killed.disconnect(note)


func _test_ball() -> void:
	section("Lightning Ball")
	await _reset()
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
	horde.agents.speeds.fill(0.0)
	_use(&"lightning_ball", 0, 0, 1)
	await _wait_for(func() -> bool: return not LightningBall.get_all(self).is_empty(), 60)
	silence_abilities()
	await clear_horde()
	spawn_tough(OPEN_GROUND + Vector3(6.0, 0.0, -3.0))
	horde.agents.speeds.fill(0.0)
	var ball: LightningBall = LightningBall.get_all(self)[0]
	await frames(60)
	var went: Vector3 = ball.global_position - OPEN_GROUND
	check("it glides slowly in a straight line", went.z < -3.0 and went.z > -6.5 and absf(went.x) < 0.1, "%.1f ahead, %.2f aside" % [-went.z, went.x])
	ball.seek = 2.7
	await frames(60)
	check("with the upgrade it turns to an enemy", ball.global_position.x - OPEN_GROUND.x > 1.0, "%.1f aside" % (ball.global_position.x - OPEN_GROUND.x))
	await _reset()
	await _hold_crowd(Vector3(5.0, 0.0, -5.0), 3, 1.0)
	_use(&"lightning_ball", 5, 1, 1)
	await frames(6)
	ball = LightningBall.get_all(self)[0]
	silence_abilities()
	ball.glide = 0.0
	await place(ball.global_position + Vector3(0.0, 0.0, 3.5))
	Input.action_press("move_forward")
	check("the player knocks it away", await _wait_for(func() -> bool: return ball.state == LightningBall.State.FLY, 90))
	release_all()
	check("it grows", ball.size == 2)
	var brute: int = _spawn_brute(ball.global_position + Vector3(0.0, 0.0, -2.5))
	horde.bodies.hold(brute, 9.0)
	check("and circles a heavy enemy", await _wait_for(func() -> bool: return ball.state == LightningBall.State.ORBIT, 60))
	ball.push(Vector3.BACK)
	shock.shock(brute, 9.0, 5.0)
	ball.push(Vector3.BACK)
	check("a full one becomes a thunderhead", _find_all("Thunderhead").size() == 1 and ball.is_queued_for_deletion())
	var before: float = horde.get_agent_health(brute)
	check("which strikes the Shocked", await _wait_for(func() -> bool: return horde.get_agent_health(brute) < before, 90))
	await _reset()
	await _hold_crowd(Vector3(5.0, 0.0, -5.0), 3, 1.0)
	_use(&"lightning_ball", 2, 0, 1)
	await frames(6)
	silence_abilities()
	(LightningBall.get_all(self)[0] as LightningBall).push(Vector3.FORWARD)
	check("Scatter leaves three small ones", LightningBall.count(self, true) == 3 and LightningBall.count(self, false) == 0)
	ball = LightningBall.get_all(self)[0]
	ball.bounce_gain = 0.2
	while horde.nav.is_walkable_at(ball.global_position + Vector3(0.0, 0.0, -5.0)):
		ball.global_position.z -= 1.0
	ball._send(Vector3.FORWARD)
	check("they bounce", await _wait_for(func() -> bool: return is_instance_valid(ball) and int(ball.get("_bounces")) > 0, 240))


func _test_passives() -> void:
	section("Passives")
	await _reset()
	player.traits.add(&"last_spark")
	await frames(2)
	var brute: int = _spawn_brute(FAR_AWAY + Vector3(6.0, 0.0, 0.0))
	var weak: int = spawn_tough(FAR_AWAY)
	shock.shock(weak, 5.0, 25.0)
	horde.damage_agent(weak, _make_hit(TOUGH * 2.0), Vector3.ZERO)
	await frames(3)
	check("Last Spark finds the toughest", is_equal_approx(TOUGH - horde.get_agent_health(0), 25.0), "lost %.0f" % (TOUGH - horde.get_agent_health(0)))
	await _reset()
	player.traits.add(&"slip_through")
	Input.action_press("move_forward")
	await frames(20)
	shock.make_numb(spawn_tough(player.global_position + Vector3(0.0, 0.0, -1.5)))
	check("Slip Through", await _wait_for(func() -> bool: return player.get_node("Walk").get("run_speed") > 9.0, 40))
	release_all()


func _test_step() -> void:
	section("Lightning Step")
	await _reset()
	TrainingBuild.set_class(player, &"stormrunner", 1)
	TrainingBuild.set_ability(player, &"fireball", 0, 0, 1).set("_cooldown_left", 99.0)
	for n in 4:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.6, 0.0, -2.0 - n * 1.5)), 9.0)
	shock.shock(0, 9.0, 5.0)
	horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(1.2, 0.0, 0.9)), 9.0)
	Input.action_press("move_forward")
	await frames(2)
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	await frames(9)
	release_all()
	var moved: float = player.global_position.distance_to(OPEN_GROUND)
	check("it carries the player 9 m", moved > 8.0 and moved < 11.0, "%.1f m" % moved)
	check("fresh ones are Shocked, Shocked ones go off", shock.is_shocked(2) and shock.is_shocked(3) and shock.is_numb(0))
	await frames(30)
	check("thunder strikes where it began", TOUGH - horde.get_agent_health(4) >= 25.0)
	(player.loadout.get_child(0) as Ability).set("_cooldown_left", 0.0)
	await frames(3)
	check("Two Places at Once is used up by the next ability", not player.offense.second_place.is_finite())


func _test_stormcaller() -> void:
	section("Stormcaller")
	await _reset()
	TrainingBuild.set_class(player, &"stormcaller", 1)
	await frames(2)
	for x: float in [0.0, 2.0, 7.0]:
		spawn_tough(FAR_AWAY + Vector3(x, 0.0, 0.0))
	shock.shock(0, 5.0, 100.0)
	horde.status.apply(0, Status.Kind.BURNING, 5.0, 2.0)
	shock.discharge(0)
	await frames(2)
	var lost: float = TOUGH - horde.get_agent_health(2)
	check("Long Arc goes to the farthest and hits harder", lost > 170.0 and lost < 210.0 and horde.get_agent_health(1) == TOUGH, "%.0f damage" % lost)
	check("Conduction carries a state", horde.status.has(2, Status.Kind.BURNING))

	await _reset()
	TrainingBuild.set_class(player, &"stormcaller", 4)
	await frames(2)
	await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -6.0), 12, 1.0)
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	horde.bodies.hold(brute, 9.0)
	player.skills.press(PRIMARY)
	check("Forked Spear", await _wait_for(func() -> bool: return _find_all("FlyingSpear").size() >= 6, 30))
	check("the spear stays in the tough one", await _wait_for(func() -> bool: return LightningRods.count(self) == 1, 60) and LightningRods.next(self, OPEN_GROUND, 20.0).distance_to(horde.get_agent_position(brute)) < 0.5)
	var before: float = horde.get_agent_health(brute)
	_use(&"lightning_strike", 0, 0, 1)
	await frames(6)
	check("a bolt goes to the spear", horde.get_agent_health(brute) < before)
	silence_abilities()
	for n in 4:
		player.skills.get_skill(PRIMARY).make_ready()
		player.skills.press(PRIMARY)
		await frames(26)
	check("three spears stand at most", LightningRods.count(self) == 3, "%d stand" % LightningRods.count(self))

	await _reset()
	TrainingBuild.set_class(player, &"stormcaller", 5)
	await frames(2)
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0))
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -15.0))
	shock.shock(0, 5.0, 10.0)
	shock.discharge(0)
	await frames(2)
	check("No Distance", shock.is_shocked(1))


func _test_stormrunner() -> void:
	section("Stormrunner")
	await _reset()
	TrainingBuild.set_class(player, &"stormrunner", 0)
	for n in 4:
		spawn_tough(OPEN_GROUND + Vector3(n - 1.5, 0.0, 4.0))
	Input.action_press("move_forward")
	check("Thunder at Your Heels", await _wait_for(func() -> bool: return player.damage_log.get_amount(&"thunder_at_your_heels") > 0.0, 140))
	release_all()

	await _reset()
	TrainingBuild.set_class(player, &"stormrunner", 4)
	for n in 6:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.4 * (n % 2), 0.0, -3.0 - n * 1.6)), 9.0)
	await frames(2)
	player.skills.press(PRIMARY)
	await frames(45)
	check("Ride the Lightning strikes each body", _count_hurt(30.0) == 6, "%d struck" % _count_hurt(30.0))
	check("and steps out behind the last", player.global_position.z < horde.get_agent_position(5).z, "at %.1f" % player.global_position.z)
	check("each went off", shock.is_numb(5))
	var before: float = _get_total_loss()
	await frames(100)
	check("The Lit Path is struck", _get_total_loss() > before + 100.0, "%.0f damage" % (_get_total_loss() - before))

	await _reset()
	TrainingBuild.set_class(player, &"stormrunner", 3)
	Input.action_press("move_forward")
	await frames(20)
	for n in 2:
		horde.bodies.hold(spawn_tough(player.global_position + Vector3(0.0, 0.0, -3.0 - n * 4.0)), 9.0)
	check("Too Fast to Touch", await _wait_for(func() -> bool: return shock.is_numb(0), 40))
	await frames(3)
	check("and an arc runs ahead", horde.get_agent_health(1) < TOUGH and horde.get_agent_health(0) < TOUGH)
	release_all()

	await _reset()
	TrainingBuild.set_class(player, &"stormrunner", 5)
	var storm: Node = null
	for turn in 3:
		for action: String in ["move_forward", "move_right", "move_back", "move_left"]:
			Input.action_press(action)
			await frames(14)
			Input.action_release(action)
	Input.action_press("move_forward")
	storm = player.get_node("LightningRules/BecomeTheStorm")
	check("Become the Storm", bool(storm.call("is_storm")))
	before = player.damage_log.get_amount(&"become_the_storm")
	for n in 5:
		spawn_tough(player.global_position + Vector3(0.0, 0.0, -2.0 - n * 0.6))
	await frames(30)
	check("strikes who it runs through", player.damage_log.get_amount(&"become_the_storm") >= before + 100.0)
	check("at full speed", player.get_horizontal_speed() > 7.0, "%.1f m/s" % player.get_horizontal_speed())
	release_all()
	await frames(30)
	check("and ends with a stop", not bool(storm.call("is_storm")))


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
	player.offense.second_place = Vector3.INF
	for kind: String in ["LightningBall", "StormCloud", "Thunderhead", "WalkingBolt", "ThunderLater", "LightningRods", "FloorCharges", "ChainRun", "FlyingSpear", "WaveFront", "SpearShot"]:
		for node in _find_all(kind):
			node.free()
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(20)


func _find_all(kind: String) -> Array[Node]:
	return get_tree().root.find_children("*", kind, true, false)


## Polls until `is_done` returns true. Returns false after `limit` ticks.
func _wait_for(is_done: Callable, limit: int) -> bool:
	for n in limit:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _make_hit(damage: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	hit.source = &"test"
	return hit


func _around(n: int, total: int, radius: float) -> Vector3:
	var angle: float = TAU * n / total
	return Vector3(cos(angle), 0.0, sin(angle)) * radius


## Tough enemies near the player and in a group further off, with a Brute.
func _spawn_crowd() -> void:
	for n in 12:
		spawn_tough(OPEN_GROUND + _around(n, 12, 2.2))
	for n in 14:
		spawn_tough(Vector3(0.0, 0.0, -6.0) + _around(n, 14, 1.0 + n % 3))
	_spawn_brute(Vector3(4.0, 0.0, -3.0))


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


func _count_hurt(least: float) -> int:
	var count: int = 0
	for i in horde.get_count():
		count += int(horde.agents.max_healths[i] - horde.get_agent_health(i) >= least)
	return count


func _get_total_loss() -> float:
	var total: float = 0.0
	for i in horde.get_count():
		total += horde.agents.max_healths[i] - horde.get_agent_health(i)
	return total
