extends "res://tests/test_harness.gd"
## Tests the Frost school: each ability at every tier and form, the Thaw
## rules, Brittle ice, ice on the floor, the passives, the skills and every
## class step.
## Run with: tests/run_all.sh frost

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const FAR_AWAY: Vector3 = Vector3(-30.0, 0.0, 30.0)
const ABILITIES: Array[StringName] = [&"water_bolt", &"water_pulse", &"water_wave", &"ice_prison", &"blizzard"]
const PASSIVES: Array[StringName] = [&"shatter", &"black_ice", &"cold_skin"]
const BIG_ENEMY: PackedScene = preload("res://scenes/enemies/knight.tscn")
const FROZEN: int = Status.Kind.FROZEN

var ice: IceRules


func _run_tests() -> void:
	ice = IceRules.find(self)
	await _test_tiers()
	await _test_thaw()
	await _test_brittle()
	await _test_floor()
	await _test_shards()
	await _test_nova()
	await _test_glacier()
	await _test_prison()
	await _test_blizzard()
	await _test_passives()
	await _test_cryomancer()
	await _test_icebreaker()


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
				var dealt: bool = await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > before, 200)
				await frames(40)
				check("%s, tier %d, form %d" % [id, tier, form], dealt, "%.0f damage" % (player.damage_log.get_amount(id) - before))


func _test_thaw() -> void:
	section("Thaw")
	await _reset()
	var body: int = spawn_tough(FAR_AWAY)
	check("a freeze holds", ice.freeze(body, 0.5) and ice.is_frozen(body))
	check("it is not renewed", not ice.freeze(body, 5.0))
	var hit: HitInfo = _make_hit(100.0)
	horde.damage_agent(body, hit, Vector3.ZERO)
	check("a Frozen enemy takes half again the damage", is_equal_approx(TOUGH - horde.get_agent_health(body), 150.0))
	await frames(40)
	check("it thaws, and is only Chilled by the next", not ice.is_frozen(body) and not ice.freeze(body, 2.0) and ice.is_chilled(body))
	await clear_horde()
	for n in 120:
		spawn_tough(FAR_AWAY + Vector3(n % 12, 0.0, floorf(n / 12.0)))
	for n in 120:
		ice.freeze(n, 9.0)
	await frames(1)
	check("at most 100 at once", ice.count_frozen() == IceRules.MAX_FROZEN, "%d Frozen" % ice.count_frozen())
	check("the finders", ice.find_frozen_near(FAR_AWAY + Vector3(5.0, 0.0, 5.0), 20.0).size() == 100 and ice.find_chilled_near(FAR_AWAY + Vector3(5.0, 0.0, 5.0), 20.0).size() == 20)
	await frames(305)
	check("never longer than five seconds", ice.count_frozen() == 0)


func _test_brittle() -> void:
	section("Brittle")
	await _reset()
	var brute: int = _spawn_brute(FAR_AWAY)
	check("a heavy enemy turns Brittle, not Frozen", ice.freeze(brute, 0.6) and ice.is_brittle(brute) and not ice.is_frozen(brute))
	check("it walks at half speed", is_equal_approx(horde.agents.slows[brute], 0.5))
	horde.damage_agent(brute, _make_hit(100.0), Vector3.ZERO)
	check("the ice stores a share", is_equal_approx(ice.get_ice(brute).stored, 30.0), "%.0f" % ice.get_ice(brute).stored)
	await frames(45)
	check("and gives it back in one blow", is_equal_approx(TOUGH - horde.get_agent_health(brute), 130.0), "lost %.0f" % (TOUGH - horde.get_agent_health(brute)))
	check("not again for a while", not ice.freeze(brute, 2.0) and not ice.is_brittle(brute))
	await clear_horde()
	brute = _spawn_brute(FAR_AWAY)
	ice.freeze(brute, 3.0)
	ice.get_ice(brute).stored = 1.0e6
	ice.break_ice(brute)
	check("one break takes a quarter of its health at most", is_equal_approx(horde.get_agent_health(brute), TOUGH * 0.75))

	var knight: BigEnemy = _add_boss(FAR_AWAY)
	await frames(2)
	var full: float = knight.health.get_current_health()
	check("a boss turns Brittle", ice.freeze_boss(knight, 3.0) and ice.get_boss_ice(knight) != null)
	await frames(2)
	check("and walks 40% slower", is_equal_approx(knight.status.get_speed_scale(), 0.6))
	ice.get_boss_ice(knight).stored = 1.0e6
	ice.break_boss_ice(knight)
	check("its ice breaks for a twentieth", is_equal_approx(full - knight.health.get_current_health(), knight.health.max_health * 0.05), "lost %.0f" % (full - knight.health.get_current_health()))
	knight.queue_free()


## The plain calls that the Fusions use.
func _test_floor() -> void:
	section("Ice on the floor")
	await _reset()
	var sheets: IceSheets = IceSheets.find(self)
	var first: IceSheet = IceSheets.lay(self, FAR_AWAY, 1.5, 5.0, &"test_a")
	IceSheets.lay(self, FAR_AWAY + Vector3(2.0, 0.0, 0.0), 1.5, 5.0, &"test_a")
	check("lay, count and find", sheets.count() == 2 and sheets.find_nearest(FAR_AWAY, 1.0) == first and sheets.find_near(FAR_AWAY, 3.0).size() == 2 and sheets.find_from(&"test_a").size() == 2 and sheets.is_on(FAR_AWAY))
	spawn_tough(FAR_AWAY)
	await frames(20)
	check("it chills whoever stands on it", ice.is_chilled(0))
	sheets.melt(first)
	check("melt", not first.is_solid() and sheets.melt_near(FAR_AWAY, 6.0) == 1 and sheets.count() == 0)
	for n in IceSheets.CAPACITY + 20:
		IceSheets.lay(self, Vector3(n % 20 - 10, 0.0, 10.0), 0.6, 3.0, &"test_a")
	check("never more than the cap", sheets.count() <= IceSheets.CAPACITY, "%d sheets" % sheets.count())


func _test_shards() -> void:
	section("Ice Shards")
	await _reset()
	for n in 5:
		horde.bodies.hold(spawn_tough(Vector3(0.0, 0.0, -2.0 - n * 0.9)), 9.0)
	ice.freeze(0, 5.0)
	_use(&"water_bolt", 3, 0, 1)
	var shards: FrostShards = FrostShards.find(self)
	check("spent shards stick in the floor", await _wait_for(func() -> bool: return shards.count_stuck(&"water_bolt") >= 1, 200))
	for n in 5:
		horde.bodies.hold(spawn_tough(Vector3(-3.0, 0.0, -9.0) + _around(n, 5, 0.8)), 9.0)
	var hit: HitInfo = _make_hit(5.0)
	hit.source = &"water_bolt"
	silence_abilities()
	check("and fly again", shards.call_back(&"water_bolt", hit) >= 1)

	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -5.0), 10, 1.0)
	var ability: Ability = _use(&"water_bolt", 4, 0, 1)
	ability.set("_volleys", 4)
	var before: float = _get_total_loss()
	await frames(50)
	silence_abilities()
	check("the fifth volley hangs", _get_total_loss() == before)
	await frames(50)
	check("then falls on the group", _get_total_loss() - before > 100.0, "%.0f damage" % (_get_total_loss() - before))


func _test_nova() -> void:
	section("Frost Nova")
	await _reset()
	await _hold_crowd(OPEN_GROUND, 10, 2.4)
	_use(&"water_pulse", 4, 0, 1)
	check("it freezes the front rank", await _wait_for(func() -> bool: return ice.count_frozen() >= 10, 60))
	silence_abilities()
	check("and the floor", IceSheets.find(self).is_on(OPEN_GROUND, &"water_pulse"))
	# Someone walks into the first of them from outside the ring.
	var late: int = spawn_tough(horde.get_agent_position(0) + (horde.get_agent_position(0) - OPEN_GROUND).normalized() * 0.8)
	check("the cold is catching", await _wait_for(func() -> bool: return ice.is_frozen(late), 60))
	horde.agents.healths[1] = TOUGH * 0.3
	check("Undertow kills the weak", await _wait_for(func() -> bool: return horde.get_count() == 10, 160), "%d left" % horde.get_count())


func _test_glacier() -> void:
	section("Glacier Breaker")
	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -3.0), 8, 1.0)
	ice.freeze(0, 5.0)
	var ability: Ability = _use(&"water_wave", 3, 0, 1)
	var most: int = 0
	for n in 30:
		await physics_frame
		most = maxi(most, get_tree().root.find_children("*", "IceRow", true, false).size())
	silence_abilities()
	check("a row forks at a Frozen enemy", most >= 3, "%d rows" % most)

	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -2.0), 12, 1.2)
	ability = _use(&"water_wave", 5, 0, 1)
	ability.set("_casts", 3)
	await frames(12)
	silence_abilities()
	var carried: float = horde.get_agent_position(0).z
	check("the Glacier comes", get_tree().root.find_children("*", "Glacier", true, false).size() == 1)
	await frames(75)
	check("it carries the crowd along", _get_mean_z() < carried - 3.0, "%.1f m" % (carried - _get_mean_z()))
	check("and breaks into twelve rows", get_tree().root.find_children("*", "IceRow", true, false).size() >= 10)


func _test_prison() -> void:
	section("Ice Prison")
	await _reset()
	var brute: int = _spawn_brute(Vector3(0.0, 0.0, -4.0))
	horde.agents.healths[brute] = TOUGH
	for n in 5:
		horde.agents.healths[spawn_tough(Vector3(0.0, 0.0, -4.0) + _around(n, 5, 3.0))] = TOUGH * 0.9
	_use(&"ice_prison", 4, 0, 1)
	check("it closes on the toughest", await _wait_for(func() -> bool: return ice.is_brittle(brute), 60))
	silence_abilities()
	check("the tomb stores half", is_equal_approx(ice.get_ice(brute).share, 0.5))
	var stood: Vector3 = horde.get_agent_position(brute)
	await frames(40)
	check("which stays where it is, and can still strike", stood.distance_to(horde.get_agent_position(brute)) < 0.5 and horde.agents.slows[brute] > 0.0 and horde.agents.attack_scales[brute] > 0.0)
	horde.damage_agent(brute, _make_hit(TOUGH * 0.25), Vector3.ZERO)
	check("icicles freeze others", await _wait_for(func() -> bool: return ice.count_frozen() >= 1, 60))
	var before: float = _get_total_loss() - (TOUGH - horde.get_agent_health(brute))
	ice.break_ice(brute)
	await frames(2)
	check("Glass Coffin strikes everyone near", _get_total_loss() - (TOUGH - horde.get_agent_health(brute)) - before > 1000.0)
	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -4.0), 5, 0.7)
	_use(&"ice_prison", 0, 0, 1)
	check("with no tough one it freezes a few", await _wait_for(func() -> bool: return ice.count_frozen() >= 3, 60))
	silence_abilities()


func _test_blizzard() -> void:
	section("Blizzard")
	await _reset()
	await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -6.0), 8, 1.0)
	_use(&"blizzard", 2, 0, 1)
	var sides: Dictionary = {}
	var far: Vector2 = Vector2.ZERO
	var highest: float = 0.0
	var most_frozen: int = 0
	for n in 300:
		await frames(1)
		for wind: BlizzardStorm in get_tree().root.find_children("*", "BlizzardStorm", true, false):
			sides[roundi(wind.path.way.x)] = true
			far = Vector2(minf(far.x, wind.global_position.x), maxf(far.y, wind.global_position.x))
		most_frozen = maxi(most_frozen, ice.count_frozen())
		for block in FrostShards.find(self).get_all():
			highest = maxf(highest, block.position.y)
	check("it blows across from side to side", sides.has(1) and sides.has(-1) and far.x < -4.0 and far.y > 4.0, "from %.1f to %.1f m" % [far.x, far.y])
	check("its blocks fly in low", highest > 0.5 and highest < 2.0, "%.1f m high" % highest)
	check("who stays in it freezes", most_frozen > 0, "%d at once" % most_frozen)

	await _reset()
	await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, 5.0), 6, 1.0)
	_use(&"blizzard", 4, 0, 1)
	await frames(10)
	var storm: BlizzardStorm = get_tree().root.find_children("*", "BlizzardStorm", true, false)[0]
	check("standing still calls it", await _wait_for(func() -> bool: return storm.is_closed(), 120))
	check("the wind turns around the player", absf(storm.call("_get_wind", storm.global_position + Vector3.RIGHT).dot(Vector3.RIGHT)) < 0.1)
	await _run_circle(100)
	check("running lets it go", not storm.is_closed())
	storm.time_left = -1.0
	await frames(5)
	check("an endless one never stops", is_instance_valid(storm) and not storm.is_queued_for_deletion())

	await _reset()
	await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -12.0), 14, 2.0)
	_use(&"blizzard", 5, 1, 1)
	check("Whole Winter freezes the coldest, ten at a time", await _wait_for(func() -> bool: return ice.count_frozen() == 10, 160), "%d Frozen" % ice.count_frozen())


func _test_passives() -> void:
	section("Passives")
	await _reset()
	player.traits.add(&"shatter")
	await frames(2)
	var brute: int = _spawn_brute(FAR_AWAY)
	spawn_tough(FAR_AWAY + Vector3(1.4, 0.0, 0.0))
	ice.freeze(brute, 3.0)
	ice.break_ice(brute)
	await frames(3)
	check("Brittle ice shatters too", player.damage_log.get_amount(&"shatter") > 0.0)

	await _reset()
	player.traits.add(&"black_ice")
	await frames(2)
	for n in 8:
		ice.chill(spawn_tough(OPEN_GROUND + Vector3(n * 0.5 - 2.0, 0.0, 4.0)), 9.0, 0.3)
	Input.action_press("move_forward")
	await frames(30)
	Input.action_release("move_forward")
	Input.action_press("move_right")
	await frames(16)
	release_all()
	check("Black Ice fells those behind", _count_flag(HordeBodies.Flag.DOWN) >= 3, "%d down" % _count_flag(HordeBodies.Flag.DOWN))

	await _reset()
	player.traits.add(&"cold_skin")
	health.invulnerable = false
	health.heal(1000.0)
	var full: float = health.get_current_health()
	spawn_tough(OPEN_GROUND + Vector3(2.0, 0.0, 0.0))
	check("Cold Skin freezes who touches the player", await _wait_for(func() -> bool: return ice.is_frozen(0), 120))
	check("before it hits", health.get_current_health() == full)
	health.invulnerable = true


func _test_cryomancer() -> void:
	section("Cryomancer")
	await _reset()
	TrainingBuild.set_class(player, &"cryomancer", 3)
	await frames(2)
	for n in 5:
		horde.bodies.hold(spawn_tough(FAR_AWAY + Vector3(n * 0.7, 0.0, 0.0)), 9.0)
	var brute: int = _spawn_brute(FAR_AWAY + Vector3(0.0, 0.0, 1.0))
	for n in 6:
		ice.freeze(n, 4.0)
	horde.status.apply(0, Status.Kind.BURNING, 0.5, 1.0)
	horde.status.apply(spawn_tough(FAR_AWAY + Vector3(20.0, 0.0, 0.0)), Status.Kind.BURNING, 0.5, 1.0)
	var brute_before: float = horde.get_agent_health(brute)
	horde.damage_agent(4, _make_hit(100.0), Vector3.ZERO)
	await frames(4)
	var felt: float = TOUGH - horde.get_agent_health(1)
	check("One Block shares a third", felt > 45.0 and felt < 60.0, "%.0f damage" % felt)
	check("with a Brittle enemy too", horde.get_agent_health(brute) < brute_before - 25.0)
	await frames(60)
	check("Preserved: fire waits for the thaw", horde.status.has(0, Status.Kind.BURNING) and not horde.status.has(6, Status.Kind.BURNING))
	for n in 5:
		horde.damage_agent(n, _make_hit(TOUGH * 2.0), Vector3.ZERO)
	await frames(3)
	check("Glass Floor", IceSheets.find(self).find_from(&"glass_floor").size() == 1)
	player.global_position = FAR_AWAY + Vector3(1.8, 0.0, 0.0)
	await frames(3)
	check("Frost recovers twice as fast on it", is_equal_approx(player.stats.get_school_rate(Schools.School.FROST), player.stats.get_cooldown_rate() * 2.0))

	await _reset()
	TrainingBuild.set_class(player, &"cryomancer", 4)
	await frames(2)
	for n in 110:
		spawn_tough(OPEN_GROUND + _around(n, 110, 3.0 + n % 5))
	await frames(2)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	check("Absolute Zero ignores the limit", await _wait_for(func() -> bool: return ice.count_frozen() >= 108, 60), "%d Frozen" % ice.count_frozen())
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -9.6))
	check("Frozen Domain freezes who walks in", await _wait_for(func() -> bool: return ice.is_frozen(horde.get_count() - 1), 150))

	await _reset()
	TrainingBuild.set_class(player, &"cryomancer", 5)
	await _hold_crowd(OPEN_GROUND, 8, 5.0)
	check("Winter's Dominion spreads while standing", await _wait_for(func() -> bool: return ice.count_frozen() >= 8, 240))
	Input.action_press("move_forward")
	await frames(70)
	release_all()
	check("and sinks away", player.get_node("FrostRules/WintersDominion").get("radius") == 0.0)


func _test_icebreaker() -> void:
	section("Icebreaker")
	await _reset()
	TrainingBuild.set_class(player, &"icebreaker", 3)
	await frames(2)
	for n in 12:
		var index: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0 - n * 0.35))
		ice.freeze(index, 5.0)
		horde.agents.healths[index] = TOUGH if n == 0 else 30.0
	horde.status.apply(11, Status.Kind.CORRUPTED, 9.0, 0.2)
	for n in 3:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(3.0, 0.0, -2.0 - n)), 9.0)
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(0.0, 0.0, -13.0))
	horde.bodies.hold(brute, 9.0)
	ice.freeze(brute, 5.0)
	ice.get_ice(brute).stored = 1000.0
	var stored: float = player.damage_log.get_amount(&"brittle")
	Input.action_press("move_forward")
	check("Breaker shatters the weak ones", await _wait_for(func() -> bool: return horde.get_count() <= 5, 120), "%d left" % horde.get_count())
	check("and strikes the strong one once", TOUGH - horde.get_agent_health(0) > 20.0 and TOUGH - horde.get_agent_health(0) < 90.0, "%.0f damage" % (TOUGH - horde.get_agent_health(0)))
	var carriers: int = 0
	for index in horde.get_count():
		carriers += int(horde.status.has(index, Status.Kind.CORRUPTED))
	check("Scattered throws its states on", carriers == 3, "%d carry it" % carriers)
	var downhill: DownhillRule = player.get_node("FrostRules/Downhill")
	check("Downhill reaches full speed", downhill.is_at_full_speed() and player.get_node("Walk").get("run_speed") > 9.0, "%.1f m/s, %d breaks" % [player.get_horizontal_speed(), downhill.get("_breaks")])
	check("Head-On breaks Brittle ice", await _wait_for(func() -> bool: return player.damage_log.get_amount(&"brittle") > stored + 1400.0, 90))
	check("and spends the speed", not downhill.is_at_full_speed())
	release_all()

	await _reset()
	TrainingBuild.set_class(player, &"icebreaker", 0)
	for n in 12:
		spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -3.0 - n * 0.4))
	await frames(2)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(70)
	check("Ice Ram crushes what it scoops", player.damage_log.get_amount(&"ice_ram") > 600.0, "%.0f damage" % player.damage_log.get_amount(&"ice_ram"))
	check("and carries the player", player.global_position.distance_to(OPEN_GROUND) > 9.0, "%.1f m" % player.global_position.distance_to(OPEN_GROUND))

	await _reset()
	TrainingBuild.set_class(player, &"icebreaker", 5)
	await frames(2)
	brute = _spawn_brute(OPEN_GROUND + Vector3(0.0, 0.0, -7.0))
	for n in 6:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(3.0, 0.0, -1.5 - n * 0.6)), 9.0)
	await frames(2)
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	check("a heavy enemy stops it and turns Brittle", await _wait_for(func() -> bool: return ice.is_brittle(brute), 60))
	await frames(40)
	check("the Iceberg freezes those it brushes", ice.count_frozen() >= 3, "%d Frozen" % ice.count_frozen())

	await _reset()
	TrainingBuild.set_class(player, &"icebreaker", 5)
	await _hold_crowd(OPEN_GROUND + Vector3(2.6, 0.0, -4.0), 6, 0.6)
	player.get_node("FrostRules/Downhill").set("_breaks", 10)
	player.get_node("FrostRules/Downhill").set("_time_left", 3.0)
	Input.action_press("move_forward")
	check("The Moving Glacier freezes to both sides", await _wait_for(func() -> bool: return ice.count_frozen() >= 4, 60), "%d Frozen, %d breaks" % [ice.count_frozen(), player.get_node("FrostRules/Downhill").get("_breaks")])
	release_all()

	await _reset()
	TrainingBuild.set_class(player, &"icebreaker", 0)
	Input.action_press("move_forward")
	await frames(2)
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	await frames(38)
	check("Ice Slide shoots the player forward", player.global_position.distance_to(OPEN_GROUND) > 7.5, "%.1f m" % player.global_position.distance_to(OPEN_GROUND))
	check("on a ribbon that stays", IceSheets.find(self).find_from(&"ice_slide").size() >= 7)
	await place(OPEN_GROUND)
	await frames(2)
	check("and is faster to run on", player.get_node("Walk").get("run_speed") > 8.0, "%.1f m/s" % player.get_node("Walk").get("run_speed"))
	release_all()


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
	await clear_horde()
	for sheet in IceSheets.find(self).all:
		sheet.melt()
	for shard in FrostShards.find(self).get_all():
		shard.range_left = 0.0
		shard.age = 100.0
		shard.sticks = false
	await place(OPEN_GROUND)
	await frames(26)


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


func _run_circle(ticks: int) -> void:
	var actions: Array[String] = ["move_forward", "move_right", "move_back", "move_left"]
	for n in 4:
		Input.action_press(actions[n])
		await frames(ticks / 4)
		Input.action_release(actions[n])


func _add_boss(position: Vector3) -> BigEnemy:
	var enemy: BigEnemy = BIG_ENEMY.instantiate()
	arena.add_child(enemy)
	enemy.global_position = position
	return enemy


func _count_flag(flags: int) -> int:
	var count: int = 0
	for i in horde.get_count():
		if horde.agents.body_flags[i] & flags:
			count += 1
	return count


func _get_total_loss() -> float:
	var total: float = 0.0
	for i in horde.get_count():
		total += horde.agents.max_healths[i] - horde.get_agent_health(i)
	return total


func _get_mean_z() -> float:
	var total: float = 0.0
	for i in horde.get_count():
		total += horde.get_agent_position(i).z
	return total / maxf(horde.get_count(), 1.0)
