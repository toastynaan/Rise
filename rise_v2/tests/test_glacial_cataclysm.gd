extends "res://tests/test_harness.gd"
## Tests the Glacial Cataclysm Fusion (Force + Frost): sliding bodies and
## their limits, the three transformations, Glacier Heart, Sheer Ice and the
## class line.
## Run with: tests/run_all.sh glacial_cataclysm

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1
const KNIGHT: PackedScene = preload("res://scenes/enemies/knight.tscn")

var ice: IceRules


func _run_tests() -> void:
	ice = IceRules.find(self)
	await _test_slide()
	await _test_walls()
	await _test_big_ones()
	await _test_break_shot()
	await _test_rink()
	await _test_bank_shot()
	await _test_glacier_heart()
	await _test_sheer_ice()
	await _test_class_line()


func _test_slide() -> void:
	section("Frozen bodies slide")
	await _reset()
	var slides: IceSlides = IceSlides.of(self)
	check("the Fusion turns the rule on", slides != null)
	var body: int = _spawn_frozen(Vector3(0.0, 0.0, -2.0))
	var free: int = _spawn_still(Vector3(8.0, 0.0, -2.0))
	horde.damage_agent(body, _make_push(), Vector3.FORWARD)
	horde.damage_agent(free, _make_push(), Vector3.FORWARD)
	await frames(2)
	check("a Frozen one slides, any other flies", slides.all.size() == 1 and not horde.bodies.has(body, HordeBodies.Flag.FLYING) and horde.bodies.has(free, HordeBodies.Flag.FLYING))
	var before: Vector3 = _place(body)
	await frames(15)
	var middle: Vector3 = _place(body)
	await frames(15)
	var late: Vector3 = _place(body)
	check("it does not slow down", middle.distance_to(late) > before.distance_to(middle) * 0.95, "%.1f m, then %.1f m" % [before.distance_to(middle), middle.distance_to(late)])
	check("it stays Frozen on the way", ice.is_frozen(body) and absf(late.y) < 0.2)
	await _until(func() -> bool: return slides.all.is_empty(), 200)
	check("no slide lasts longer than two seconds", slides.all.is_empty())

	await _reset()
	slides = IceSlides.of(self)
	body = _spawn_frozen(Vector3(0.0, 0.0, 1.0))
	for n in 30:
		_spawn_frozen(Vector3(-2.5 + (n % 6) * 1.0, 0.0, -3.0 - floorf(n / 6.0) * 1.0))
	horde.damage_agent(body, _make_push(), Vector3.FORWARD)
	await frames(150)
	check("it sets the others sliding", slides.slide_count >= 6, "%d slid" % slides.slide_count)
	check("one push sets off 20 at most", slides.slide_count <= IceSlides.MOST)

	await _reset()
	slides = IceSlides.of(self)
	body = _spawn_frozen(Vector3(0.0, 0.0, -2.0), 9.0)
	free = _spawn_still(Vector3(0.0, 0.0, -6.0))
	horde.damage_agent(body, _make_push(), Vector3.FORWARD)
	await _until(func() -> bool: return horde.bodies.has(free, HordeBodies.Flag.DOWN), 60)
	check("one that is not Frozen is knocked down", horde.bodies.has(free, HordeBodies.Flag.DOWN) and slides.slide_count == 1)
	horde.damage_agent(body, _make_push(), Vector3.RIGHT)
	await frames(2)
	check("a body slides once for each freeze", slides.slide_count == 1 and not horde.bodies.has(body, HordeBodies.Flag.FLYING))


func _test_walls() -> void:
	section("Walls")
	await _reset()
	var slides: IceSlides = IceSlides.of(self)
	var side: Vector3 = _find_wall()
	var start: Vector3 = OPEN_GROUND + side * (_wall_distance - 6.0)
	var well: int = _spawn_frozen(start)
	horde.damage_agent(well, _make_push(), side)
	await _until(func() -> bool: return slides.all.is_empty(), 130)
	check("a healthy one thaws at the wall, Staggered", horde.get_agent_health(well) > 0.0 and not ice.is_frozen(well) and horde.bodies.has(well, HordeBodies.Flag.DOWN))
	var weak: int = _spawn_frozen(start)
	horde.agents.healths[weak] = horde.agents.max_healths[weak] * 0.4
	var kills: int = horde.get_count()
	horde.damage_agent(weak, _make_push(), side)
	await _until(func() -> bool: return horde.get_count() < kills, 130)
	check("one under half health shatters", slides.shatter_count == 1 and horde.get_count() == kills - 1)


func _test_big_ones() -> void:
	section("Heavy enemies and bosses")
	await _reset()
	var slides: IceSlides = IceSlides.of(self)
	var brute: int = _spawn_still(Vector3(0.0, 0.0, -7.0), BRUTE)
	ice.freeze(brute, 5.0)
	var stored: float = ice.get_ice(brute).stored
	var body: int = _spawn_frozen(Vector3(0.0, 0.0, -2.0))
	var health: float = horde.get_agent_health(brute)
	horde.damage_agent(body, _make_push(), Vector3.FORWARD)
	await _until(func() -> bool: return slides.all.is_empty(), 90)
	var loss: float = health - horde.get_agent_health(brute)
	check("a Brittle one stores the whole impact", loss > 0.0 and is_equal_approx(ice.get_ice(brute).stored - stored, loss), "%.1f of %.1f" % [ice.get_ice(brute).stored - stored, loss])
	horde.damage_agent(brute, _make_push(), Vector3.FORWARD)
	await frames(2)
	check("a heavy one never slides", slides.slide_count == 1)
	await _reset()
	var knight: BigEnemy = _add_knight(Vector3(0.0, 0.0, -7.0))
	body = _spawn_frozen(Vector3(0.0, 0.0, -2.0))
	var ratio: float = knight.health.get_ratio()
	horde.damage_agent(body, _make_push(), Vector3.FORWARD)
	await _until(func() -> bool: return knight.health.get_ratio() < ratio, 90)
	check("a slider hurts a boss", knight.health.get_ratio() < ratio)
	knight.free()


func _test_break_shot() -> void:
	section("Break Shot")
	await _reset()
	var slides: IceSlides = IceSlides.of(self)
	# The body on the left has a crowd beyond it on the right.
	_spawn_frozen(Vector3(-4.0, 0.0, -4.0))
	for n in 5:
		_spawn_frozen(Vector3(-1.5 + n * 1.2, 0.0, -4.0))
	await frames(2)
	var shot: Array = slides.find_shot(Vector3.ZERO, 13.0)
	check("it finds the way into the most others", not shot.is_empty() and absf((shot[1] as Vector3).x) > 0.8, str(shot[1]))
	_take(&"ice_shards", 3)
	await _until(func() -> bool: return slides.slide_count >= 3, 240)
	check("the shard breaks the group up", slides.slide_count >= 3, "%d slid" % slides.slide_count)


func _test_rink() -> void:
	section("The Rink")
	await _reset()
	_take(&"blizzard", 3)
	_spawn_still(Vector3(0.0, 0.0, -9.0))
	var sheets: IceSheets = IceSheets.find(self)
	await _until(func() -> bool: return not sheets.find_from(IceSlides.RINK).is_empty(), 240)
	var rinks: Array[IceSheet] = sheets.find_from(IceSlides.RINK)
	check("the storm leaves smooth ice", not rinks.is_empty())
	remove_abilities()
	await _reset()
	var slides: IceSlides = IceSlides.of(self)
	IceSheets.lay(self, Vector3(0.0, 0.0, -4.0), 3.0, 4.0, IceSlides.RINK, IceSheet.Look.ICE)
	var body: int = _spawn_still(Vector3(0.0, 0.0, -4.0))
	await frames(12)
	horde.damage_agent(body, _make_push(), Vector3.FORWARD)
	await frames(2)
	check("one that is not Frozen slides on it", slides.slide_count == 1 and not ice.is_frozen(body))


func _test_bank_shot() -> void:
	section("Bank Shot")
	await _reset()
	var slides: IceSlides = IceSlides.of(self)
	_take(&"psychic_bolt", 3)
	silence_abilities()
	var side: Vector3 = _find_wall()
	var body: int = _spawn_frozen(OPEN_GROUND + side * (_wall_distance - 2.5))
	var push: HitInfo = _make_push()
	push.source = &"psychic_bolt"
	horde.damage_agent(body, push, side)
	await _until(func() -> bool: return slides.bounce_count >= 1, 60)
	await frames(12)
	check("it bounces off the wall and slides on", slides.bounce_count >= 1 and slides.all.size() == 1, "%.1f m from the wall" % (_wall_distance - (_place(body) - OPEN_GROUND).dot(side)))
	remove_abilities()


func _test_glacier_heart() -> void:
	section("Glacier Heart")
	await _reset()
	var slides: IceSlides = IceSlides.of(self)
	var brute: int = _spawn_still(Vector3(0.0, 0.0, -10.0), BRUTE)
	horde.agents.healths[brute] = TOUGH * 3.0
	var health: float = horde.get_agent_health(brute)
	for n in 12:
		_spawn_frozen(Vector3(cos(n * 0.52) * 3.0, 0.0, -3.0 + sin(n * 0.52) * 2.0), 5.0)
	_take(&"glacier_heart", 0)
	await _until(func() -> bool: return _find("HeartBlock") != null, 200)
	var block: HeartBlock = _find("HeartBlock")
	check("it presses eight Frozen enemies together", block != null and block.bodies.size() == 8)
	remove_abilities()
	await _until(func() -> bool: return horde.get_agent_health(brute) < health, 200)
	check("the block breaks on the toughest", horde.get_agent_health(brute) < health)
	await frames(2)
	check("the bodies slide on", slides.slide_count >= 6, "%d slid" % slides.slide_count)
	await _reset()
	for n in 6:
		_spawn_still(Vector3(n - 3.0, 0.0, -5.0))
	_take(&"glacier_heart", 0)
	await _until(func() -> bool: return _find("HeartBlock") != null, 200)
	check("with none Frozen it freezes a few", _find("HeartBlock") != null)
	remove_abilities()
	await frames(120)


func _test_sheer_ice() -> void:
	section("Sheer Ice")
	await _reset()
	TrainingBuild.set_class(player, &"rime_adept", 0)
	await frames(2)
	var slides: IceSlides = IceSlides.of(self)
	_spawn_lane(48)
	var brute: int = _spawn_still(player.global_position + _aim() * 9.0, BRUTE)
	await _press()
	await frames(3)
	var frozen: int = ice.count_frozen()
	check("up to 30 on the lane freeze", frozen >= 20 and frozen <= 30, "%d Frozen" % frozen)
	check("a heavy one turns Brittle", ice.is_brittle(brute))
	var before: float = _get_mean()
	await _until(func() -> bool: return slides.slide_count > 0, 90)
	await frames(45)
	check("then they shoot down it together", slides.slide_count >= 20 and slides.slide_count <= 30 and _get_mean() > before + 2.0, "%d slid %.1f m" % [slides.slide_count, _get_mean() - before])
	await _reset()
	TrainingBuild.set_class(player, &"rime_adept", 0)
	await frames(2)
	await _press()
	await frames(70)
	check("with nobody there the lane is still ice", not IceSheets.find(self).find_from(IceSlides.RINK).is_empty())


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"rime_adept", 3)
	await frames(2)
	var slides: IceSlides = IceSlides.of(self)
	_spawn_lane(10)
	for n in 12:
		_spawn_still(player.global_position + _aim() * (16.0 + n % 3) + _aim().cross(Vector3.UP) * (n % 4 - 1.5) * 0.9)
	await _press()
	await frames(160)
	check("Epic: those they strike slide as well", slides.slide_count > 10, "%d slid" % slides.slide_count)
	await _reset()
	TrainingBuild.set_class(player, &"rime_adept", 5)
	await frames(2)
	for n in 110:
		_spawn_still(player.global_position + _aim() * (2.0 + (n % 11) * 1.1) + _aim().cross(Vector3.UP) * (floorf(n / 11.0) - 4.5) * 1.2)
	var health: float = _get_health()
	await _press()
	await frames(4)
	check("Mythic: up to 60 on a wide lane", ice.count_frozen() > 40 and ice.count_frozen() <= 60, "%d Frozen" % ice.count_frozen())
	await _until(func() -> bool: return _find("Avalanche") != null, 90)
	check("the avalanche rolls", _find("Avalanche") != null)
	await _until(func() -> bool: return _find("Avalanche") == null, 200)
	check("and ends", _find("Avalanche") == null and _get_health() < health)
	TrainingBuild.clear_class(player)


var _wall_distance: float = 0.0


## The nearest side of the arena, seen from OPEN_GROUND.
func _find_wall() -> Vector3:
	_wall_distance = INF
	var best: Vector3 = Vector3.LEFT
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		for n in 80:
			if not horde.nav.is_walkable_at(OPEN_GROUND + way * n * 0.5):
				if n * 0.5 < _wall_distance and n > 14:
					_wall_distance = n * 0.5
					best = way
				break
	return best


func _spawn_lane(count: int) -> void:
	for n in count:
		_spawn_still(player.global_position + _aim() * (1.5 + floorf(n / 4.0)) + _aim().cross(Vector3.UP) * (n % 4 - 1.5) * 1.0)


func _aim() -> Vector3:
	return SkillAim.get_flat_direction(player)


func _get_mean() -> float:
	var total: float = 0.0
	for index in horde.get_count():
		total += (_place(index) - OPEN_GROUND).dot(_aim())
	return total / maxi(horde.get_count(), 1)


func _get_health() -> float:
	var total: float = 0.0
	for index in horde.get_count():
		total += horde.get_agent_health(index)
	return total


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	await clear_horde()
	for sheet in IceSheets.find(self).all:
		sheet.melt()
	place(OPEN_GROUND)
	TrainingBuild.unlock_fusion(player, &"glacial_cataclysm")
	await frames(30)
	var slides: IceSlides = IceSlides.of(self)
	slides.all.clear()
	slides.slide_count = 0
	slides.shatter_count = 0
	slides.bounce_count = 0


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _spawn_still(at: Vector3, type: int = 0) -> int:
	horde.spawn(type, at)
	var index: int = horde.get_count() - 1
	horde.agents.speeds[index] = 0.0
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	return index


func _spawn_frozen(at: Vector3, seconds: float = 4.0) -> int:
	var index: int = _spawn_still(at)
	ice.freeze(index, seconds)
	return index


func _make_push() -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, 1.0, 14.0, Schools.School.FORCE)
	hit.source = &"test"
	hit.throws = true
	return hit


func _place(index: int) -> Vector3:
	return horde.agents.positions[index]


func _find(kind: String) -> Node:
	for node in arena.find_children("*", kind, true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


func _press() -> void:
	await frames(2)
	player.skills.get_skill(0).press()


func _add_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = KNIGHT.instantiate()
	arena.add_child(knight)
	knight.global_position = at
	knight.set_physics_process(false)
	return knight


func _until(condition: Callable, most: int) -> void:
	for n in most:
		if condition.call():
			return
		await physics_frame
