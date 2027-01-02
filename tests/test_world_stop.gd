extends "res://tests/void_harness.gd"
## Tests Step Outside: that everything stands still but the player, and that
## everything goes on again however it ends: by itself, by the player's
## death, over a pause menu, over a level-up card and with a climb to the
## next floor. Then the Stillwalker line.
## Run with: tests/run_all.sh world_stop

const SPOT: Vector3 = Vector3(0.0, 0.0, -1.0)

var _scene: String = ARENA_SCENE


func _get_scene_path() -> String:
	return _scene


func _run_tests() -> void:
	await _test_stop()
	await _test_bodies()
	await _test_effect()
	await _test_pause_menu()
	await _test_level_up()
	await _test_death()
	await _test_skill_taken()
	await _test_class_line()
	await _test_climb()


func _test_stop() -> void:
	section("The world stands still")
	for n in 3:
		await _begin()
		for m in 20:
			spawn_tough(SPOT + Vector3(m % 5 - 2.0, 0.0, -2.0 - m / 5))
		var knight: BigEnemy = _add_boss(SPOT + Vector3(0.0, 0.0, -9.0))
		var shot: BoltShot = BoltShot.new()
		arena.add_child(shot)
		shot.max_distance = 500.0
		shot.launch(Vector3(8.0, 1.0, 9.0), Vector3.RIGHT.rotated(Vector3.UP, 0.4), _make_hit(1.0))
		shot.speed = 2.0
		await frames(20)
		var places: PackedVector3Array = horde.agents.positions.slice(0, 20)
		var boss_place: Vector3 = knight.global_position
		var shot_place: Vector3 = shot.global_position
		var mode: Node.ProcessMode = horde.process_mode
		_press()
		check("it begins", WorldStop.is_on(self) and not get_tree().paused)
		Input.action_press("move_forward")
		await frames(60)
		check("enemies stand still", horde.agents.positions.slice(0, 20) == places)
		check("so do a boss and a shot", knight.global_position.is_equal_approx(boss_place) and shot.global_position.is_equal_approx(shot_place))
		check("the player runs, right through them, on the floor", player.global_position.z < SPOT.z - 1.0 and player.global_position.y > -0.2, "%s" % player.global_position)
		var health_before: float = health.get_current_health()
		health.invulnerable = false
		health.take_damage(50.0)
		health.invulnerable = true
		check("and cannot be hurt", health.get_current_health() == health_before)
		player.skills.get_skill(PRIMARY).make_ready()
		_press()
		check("no second one inside the first", _find_all("WorldStop").size() == 1)
		check("two seconds later it is over", await _wait_for(func() -> bool: return not WorldStop.is_on(self), 70))
		Input.action_release("move_forward")
		check("every switch is back", horde.process_mode == mode and _count_switched_off(arena) == 0)
		await frames(20)
		check("a boss moves again, and the shot flies on", not knight.global_position.is_equal_approx(boss_place) and not shot.global_position.is_equal_approx(shot_place))
		await _wait_for(func() -> bool: return horde.status.ice.count_frozen() == 0, 300)
		await frames(10)
		check("and so do the enemies", horde.agents.positions.slice(0, 20) != places)
		knight.free()
		shot.free()


func _test_bodies() -> void:
	section("Loose bodies")
	await _begin()
	IceShatter.throw(self, OPEN_GROUND + Vector3(3.0, 4.0, 0.0), 6, Vector3(2.0, 6.0, 0.0))
	await frames(6)
	var bodies: Array = _find_all("RigidBody3D").filter(func(body: RigidBody3D) -> bool: return not body.freeze and body.linear_velocity.length() > 2.0)
	check("lumps of ice fly", bodies.size() >= 4, "%d" % bodies.size())
	_press()
	var places: Array = bodies.map(func(body: RigidBody3D) -> Vector3: return body.global_position)
	await frames(60)
	var still: int = 0
	for n in bodies.size():
		still += int(bodies[n].global_position.distance_to(places[n]) < 0.05)
	check("they hang in the air", still == bodies.size(), "%d of %d" % [still, bodies.size()])
	await _wait_for(func() -> bool: return not WorldStop.is_on(self), 90)
	await frames(6)
	var moving: int = 0
	for n in bodies.size():
		moving += int(bodies[n].global_position.distance_to(places[n]) > 0.1)
	check("and fly on", moving >= bodies.size() * 0.8, "%d of %d" % [moving, bodies.size()])


func _test_effect() -> void:
	section("Whom the player walks through")
	await _begin()
	var ahead: Array[int] = []
	for n in 46:
		ahead.append(horde.agents.serials[_spawn_still(OPEN_GROUND + Vector3(n % 3 * 0.5 - 0.5, 0.0, -1.5 - n / 3 * 0.5))])
	var aside: int = horde.agents.serials[_spawn_still(OPEN_GROUND + Vector3(5.0, 0.0, -3.0))]
	var brute: int = horde.agents.serials[_spawn_brute(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))]
	var knight: BigEnemy = _add_boss(OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
	knight.get_node("AI").set_physics_process(false)
	await frames(3)
	_press()
	Input.action_press("move_forward")
	await _wait_for(func() -> bool: return not WorldStop.is_on(self), 140)
	Input.action_release("move_forward")
	var ice: IceRules = horde.status.ice
	var frozen: int = 0
	var corrupted: int = 0
	for serial in ahead:
		var index: int = horde.agents.find(serial)
		frozen += int(ice.is_frozen(index))
		corrupted += int(ice.is_frozen(index) and rift.is_corrupted(index))
	check("are Frozen and Corrupted, forty at most", frozen > 20 and frozen <= 40 and corrupted == frozen, "%d" % frozen)
	check("others are not", not ice.is_frozen(horde.agents.find(aside)))
	var brute_now: int = horde.agents.find(brute)
	check("a heavy one is Brittle and Corrupted", ice.is_brittle(brute_now) and rift.is_corrupted(brute_now))
	check("a boss too", ice.get_boss_ice(knight) != null and knight.status.has(Status.Kind.CORRUPTED))
	knight.free()


func _test_pause_menu() -> void:
	section("The pause menu meanwhile")
	await _begin()
	_press()
	await frames(30)
	var stop: WorldStop = _find_all("WorldStop")[0]
	var left: float = stop.time_left
	GamePause.push()
	for n in 90:
		await get_tree().process_frame
	check("the stop waits for the menu", is_equal_approx(stop.time_left, left) and WorldStop.is_on(self))
	GamePause.pop()
	check("then it runs out", await _wait_for(func() -> bool: return not WorldStop.is_on(self), 120))
	check("and the world goes on", _count_switched_off(arena) == 0 and not get_tree().paused and await _is_running())


func _test_level_up() -> void:
	section("A level-up card meanwhile")
	await _begin()
	give(&"water_bolt")
	_press()
	await frames(20)
	var level: int = player.experience.level
	player.experience.add(player.experience.get_needed_xp())
	give(&"void_orb")
	await frames(20)
	check("the level comes", player.experience.level > level)
	check("the new ability waits like the others", WorldStop.is_on(self) and player.loadout.get_abilities().all(func(ability: Ability) -> bool: return not ability.can_process()))
	await _wait_for(func() -> bool: return not WorldStop.is_on(self), 140)
	check("then all of them work", player.loadout.get_abilities().size() >= 2 and player.loadout.get_abilities().all(func(ability: Ability) -> bool: return ability.can_process()))
	check("and the world goes on", _count_switched_off(arena) == 0 and await _is_running())
	remove_abilities()


func _test_death() -> void:
	section("Death meanwhile")
	await _begin()
	_press()
	await frames(20)
	health.invulnerable = false
	health.kill()
	await frames(2)
	check("the world goes on at once", not WorldStop.is_on(self) and _count_switched_off(arena) == 0 and await _is_running())
	health.set("_is_dead", false)
	arena.free()
	await frames(2)
	await _load_arena()


func _test_skill_taken() -> void:
	section("The skill goes meanwhile")
	await _begin()
	_press()
	await frames(20)
	player.skills.equip(PRIMARY, preload("res://resources/abilities/trapdoor.tres"))
	await frames(3)
	check("the world goes on", not WorldStop.is_on(self) and _count_switched_off(arena) == 0 and await _is_running())


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _begin(tier)
		if tier == 1:
			check("Stillwalker carries Step Outside", player.classes.get_display_name() == "Stillwalker" and player.skills.get_skill(PRIMARY).definition.id == &"step_outside")
		for n in 30:
			_spawn_still(OPEN_GROUND + Vector3(n % 3 * 0.5 - 0.5, 0.0, -1.5 - n / 3 * 0.5))
		await frames(2)
		_press()
		Input.action_press("move_forward")
		await _wait_for(func() -> bool: return not WorldStop.is_on(self), 140)
		Input.action_release("move_forward")
		var gone: int = FrozenDimensionRule.find(player).gone.count()
		check("tier %d: they leave the world: %s" % [tier, tier >= 3], (gone > 10) == (tier >= 3) and gone <= 25, "%d gone" % gone)
		var sheets: Array[IceSheet] = IceSheets.find(self).find_from(&"step_outside")
		check("tier %d: the path is ice: %s" % [tier, tier == 5], (sheets.size() > 5) == (tier == 5), "%d" % sheets.size())
		if tier == 5:
			var late: int = _spawn_still(sheets[2].position)
			var serial: int = horde.agents.serials[late]
			check("whoever steps on it freezes", await _wait_for(func() -> bool: return horde.status.ice.is_frozen(horde.agents.find(serial)), 60))
		if tier >= 3:
			check("tier %d: all come back" % tier, await _wait_for(func() -> bool: return FrozenDimensionRule.find(player).gone.count() == 0, 260) and horde.get_count() >= 30, "%d" % horde.get_count())
	check("it ends as The Still World", player.classes.get_display_name() == "The Still World")


func _test_climb() -> void:
	section("A climb meanwhile")
	arena.free()
	await frames(2)
	Ascent.reset()
	_scene = "res://scenes/floors/floor_01.tscn"
	await _load_arena()
	var run: RunDirector = arena.get_node("Run")
	run.start_raid()
	await _begin()
	await place(Vector3(0.0, 0.0, 4.0))
	await frames(10)
	var clock: float = run.time_left
	_press()
	await frames(60)
	check("the run clock stands still", WorldStop.is_on(self) and is_equal_approx(run.time_left, clock))
	await _test_real_card()
	run.time_left = 500.0
	player.skills.get_skill(PRIMARY).make_ready()
	_press()
	await frames(20)
	Ascent.climb(player, run)
	await frames(1)
	arena.free()
	await frames(2)
	check("with the old floor the stop is gone", not WorldStop.is_on(self) and Ascent.depth == 2)
	await _load_arena()
	run = arena.get_node("Run")
	check("the build came along", player.skills.get_skill(PRIMARY) != null and player.skills.get_skill(PRIMARY).definition.id == &"step_outside")
	run.start_raid()
	clock = run.time_left
	await frames(30)
	check("the next floor runs", run.time_left < clock and _count_switched_off(arena) == 0 and await _is_running())
	_press()
	await frames(5)
	check("and the skill works there", WorldStop.is_on(self))
	await _wait_for(func() -> bool: return not WorldStop.is_on(self), 140)
	clock = run.time_left
	await frames(20)
	check("its clock goes on", run.time_left < clock)
	Ascent.reset()


## The real card screen, over a world that stands still.
func _test_real_card() -> void:
	var screen: ChoiceScreen = get_tree().get_first_node_in_group(ChoiceScreen.GROUP) as ChoiceScreen
	var stop: WorldStop = _find_all("WorldStop")[0]
	var picker: Callable = player.get_node("LevelUp").picker
	player.get_node("LevelUp").picker = Callable()
	player.experience.add(player.experience.get_needed_xp())
	await frames(3)
	var left: float = stop.time_left
	check("the card screen opens and pauses", get_tree().paused and screen.visible)
	for n in 60:
		await get_tree().process_frame
	check("the stop waits for it", is_equal_approx(stop.time_left, left) and WorldStop.is_on(self))
	var picks: int = 0
	while get_tree().paused and picks < 6:
		screen.answered.emit(ChoiceAnswer.pick(0))
		picks += 1
		for n in 20:
			await get_tree().process_frame
	check("a card is picked and the game goes on", not get_tree().paused, "%d picks" % picks)
	check("then the stop runs out", await _wait_for(func() -> bool: return not WorldStop.is_on(self), 140))
	check("and the floor goes on", _count_switched_off(arena) == 0 and await _is_running())
	player.get_node("LevelUp").picker = picker


## True if the swarm takes steps and an enemy comes nearer.
func _is_running() -> bool:
	var index: int = horde.agents.serials[spawn_tough(player.global_position + Vector3(6.0, 0.0, 0.0))]
	var from: Vector3 = horde.agents.positions[horde.agents.find(index)]
	await frames(30)
	return horde.can_process() and horde.agents.positions[horde.agents.find(index)].distance_to(from) > 0.3


func _count_switched_off(root: Node) -> int:
	var count: int = 0
	for node in root.get_children() + player.get_children():
		count += int(node.process_mode == Node.PROCESS_MODE_DISABLED)
	return count


func _begin(tier: int = 1) -> void:
	await _reset()
	TrainingBuild.set_class(player, &"stillwalker", tier)
	player.skills.get_skill(PRIMARY).make_ready()
	await frames(3)


func _press() -> void:
	player.skills.press(PRIMARY)


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index
