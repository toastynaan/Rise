extends "res://tests/test_harness.gd"
## Tests the five Necromancy moves that throw or raise bones: how each begins, every tier
## and form, and what the forms do. The three that raise the dead are in
## test_necromancy.gd and test_army.gd.
## Run with: tests/run_all.sh necro_moves

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const MOVES: Array[StringName] = [&"bone_spear", &"death_bolt", &"grave_hands", &"bone_shards", &"skull_bomb"]
## The moves that are one projectile.
const SINGLE: Array[StringName] = [&"bone_spear", &"death_bolt", &"bone_shards"]
const IN_FLIGHT: Array[String] = ["BoneShot", "DeathBoltShot", "SkullShot", "RisenHand", "RisenSpear", "SoulPatch"]
const KNIGHT: PackedScene = preload("res://scenes/enemies/knight.tscn")


func _run_tests() -> void:
	await _test_base()
	await _test_tiers()
	await _test_bosses()
	await _test_spear()
	await _test_bolt()
	await _test_hands()
	await _test_shards()
	await _test_skull()
	await _test_named()


## The four with a name: each is the second Epic form of one move.
func _test_named() -> void:
	section("The dead with a name")
	var army: ArmySim = ArmySim.find(self)
	var brought_by: Dictionary[StringName, ArmySim.Kind] = {
		&"raise_warrior": ArmySim.Kind.CORVANE, &"grave_hands": ArmySim.Kind.URGAN, &"raise_rogue": ArmySim.Kind.VESK, &"death_bolt": ArmySim.Kind.OSSIAN,
	}
	for id in brought_by:
		await _reset()
		_spawn_group(10, 2.6)
		var kind: ArmySim.Kind = brought_by[id]
		var ability: Ability = _use(id, AbilityTier.Tier.EPIC, 1, 1)
		# Only what the named one does counts here.
		ability.set("_cooldown_left", 999.0)
		check("%s: he climbs out" % id, await _wait_for(func() -> bool: return army.count_kind(kind) == 1, 90))
		var named: NamedDead = ability.find_children("*", "NamedDead", false, false)[0]
		await _wait_for(func() -> bool: return named.summon.is_up(), 90)
		named.set("_skill_wait", 99.0)
		var before: float = player.damage_log.get_amount(id)
		check("his strikes land", await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > before, 400))
		await clear_horde()
		await frames(50)
		horde.spawn(0, named.summon.position + Vector3(5.5, 0.0, 0.0))
		_spawn_around(named.summon.position + Vector3(5.5, 0.0, 0.0), 6)
		named.summon.attack_wait = 99.0
		named.summon.strike_age = -1.0
		before = player.damage_log.get_amount(id)
		named.set("_skill_wait", 0.0)
		check("his skill lands", await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > before + 20.0, 200), "%.0f damage" % (player.damage_log.get_amount(id) - before))
		await frames(60)
		check("and he stands again after it", named.summon != null and named.summon.is_up() and not named.summon.is_led)
		await clear_horde()
		named.summon.health = 0.0
		await frames(3)
		check("he falls", army.count_kind(kind) == 0)
		named.set("_rise_wait", 0.1)
		check("and comes back for free", await _wait_for(func() -> bool: return army.count_kind(kind) == 1, 60))
		TrainingBuild.remove_ability(player, id)
		await frames(3)
		check("and leaves with the move", army.count_kind(kind) == 0)


func _spawn_around(place: Vector3, count: int) -> void:
	for n in count:
		spawn_tough(place + Vector3(cos(n * TAU / count), 0.0, sin(n * TAU / count)) * 1.3)
	horde.agents.speeds.fill(0.0)


## As its card is first picked, a shot takes one enemy and no more.
func _test_base() -> void:
	section("How every move begins")
	for id in SINGLE:
		await _reset()
		_spawn_row(4, 1.2)
		var ability: Ability = _use(id, 0, 0, 1)
		check("%s hits" % id, await _wait_for(func() -> bool: return _count_hurt() > 0, 120))
		ability.set("_cooldown_left", 99.0)
		await frames(40)
		check("%s: one enemy, no more" % id, _count_hurt() == 1, "%d hurt" % _count_hurt())
	await _reset()
	_spawn_group(7, 1.0)
	_use(&"grave_hands", 0, 0, 1).set("_cooldown_left", 0.02)
	await _wait_for(func() -> bool: return _count_hurt() > 3, 90)
	check("grave_hands: one enemy for each of its four hands", _count_hurt() == 4, "%d hurt" % _count_hurt())
	await _reset()
	_spawn_group(5, 0.8)
	_use(&"skull_bomb", 0, 0, 1)
	await _wait_for(func() -> bool: return _count_hurt() > 0, 120)
	check("skull_bomb: everyone around", _count_hurt() == 5, "%d hurt" % _count_hurt())


func _test_tiers() -> void:
	section("Every tier and form")
	for id in MOVES:
		var definition: AbilityDefinition = player.ability_pool.find(id)
		check("%s has the ranks its top tier allows" % id, definition.get_total_ranks() >= AbilityTier.MAX_RANK[AbilityTier.Tier.LEGENDARY], "%d ranks" % definition.get_total_ranks())
		for tier in AbilityTier.Tier.LEGENDARY + 1:
			for form in 2 if tier >= AbilityTier.Tier.RARE else 1:
				await _reset()
				_spawn_group(10, 1.8)
				var before: float = player.damage_log.get_amount(id)
				_use(id, tier, form, 3)
				var dealt: bool = await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > before, 120)
				await frames(20)
				check("%s, tier %d, form %d" % [id, tier, form], dealt, "%.0f damage" % (player.damage_log.get_amount(id) - before))


func _test_bosses() -> void:
	section("Bosses")
	for id in MOVES:
		await _reset()
		var knight: BigEnemy = KNIGHT.instantiate()
		arena.add_child(knight)
		knight.global_position = OPEN_GROUND + Vector3(0.0, 0.0, -6.0)
		await frames(3)
		var full: float = knight.health.get_current_health()
		_use(id, AbilityTier.Tier.LEGENDARY, 1, 3)
		check("%s hurts one" % id, await _wait_for(func() -> bool: return knight.health.get_current_health() < full, 150))
		knight.queue_free()
		await frames(2)


func _test_spear() -> void:
	section("Bone Spear")
	await _reset()
	_spawn_row(3, 1.2)
	await _fire_once(&"bone_spear", {"pierce": 3.0, "gathers": 0.5})
	await frames(45)
	var losses: Array[float] = _get_losses()
	check("Gathers Weight: harder for each one it goes through", losses[0] > 0.0 and losses[1] > losses[0] * 1.4 and losses[2] > losses[1] * 1.4, str(losses))
	await _reset()
	_spawn_row(1, 1.0)
	for n in 3:
		spawn_tough(OPEN_GROUND + Vector3((n - 1) * 1.1, 0.0, -7.2))
	horde.agents.speeds.fill(0.0)
	await _fire_once(&"bone_spear", {"splinters": 4.0})
	await frames(45)
	check("Splinter: the pieces fly on", _count_hurt() >= 3, "%d hurt" % _count_hurt())
	await _reset()
	_spawn_row(1, 1.0)
	await _fire_once(&"bone_spear", {"nails": 1.2})
	await _wait_for(func() -> bool: return _count_hurt() > 0, 60)
	check("Impale: it is held", horde.agents.hold_times[0] > 0.8, "%.2f s" % horde.agents.hold_times[0])
	await _reset()
	horde.spawn(0, OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	var other: int = spawn_tough(OPEN_GROUND + Vector3(3.0, 0.0, -7.0))
	horde.agents.speeds.fill(0.0)
	var serial: int = horde.agents.serials[other]
	await _fire_once(&"bone_spear", {"damage": 500.0, "below": 0.8})
	await frames(50)
	check("From Below: the next one is struck from the ground", horde.get_agent_health(horde.agents.find(serial)) < TOUGH)


func _test_bolt() -> void:
	section("Death Bolt")
	await _reset()
	horde.spawn(0, OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	horde.spawn(0, OPEN_GROUND + Vector3(1.5, 0.0, -7.0))
	horde.agents.speeds.fill(0.0)
	player.souls.current = 0
	var graves: Graves = Graves.find(self)
	graves.clear()
	await _fire_once(&"death_bolt", {"damage": 500.0, "grave": 1.0})
	await _wait_for(func() -> bool: return horde.get_count() < 2, 60)
	check("a kill gives a Soul", player.souls.current >= 1, "%d Souls" % player.souls.current)
	check("Open Grave: a grave is left", graves.count() == 1, "%d graves" % graves.count())
	await frames(40)
	check("and it goes no further", horde.get_count() == 1)
	await _fire_once(&"death_bolt", {"damage": 500.0})
	horde.spawn(0, OPEN_GROUND + Vector3(-1.0, 0.0, -8.0))
	horde.agents.speeds.fill(0.0)
	await frames(1)
	await _fire_once(&"death_bolt", {"damage": 500.0, "jumps": 1.0})
	check("Hungry: it goes on after a kill", await _wait_for(func() -> bool: return horde.get_count() == 0, 90))
	await _reset()
	_spawn_group(4, 1.5)
	horde.spawn(0, OPEN_GROUND + Vector3(0.0, 0.0, -3.0))
	horde.agents.speeds.fill(0.0)
	await _fire_once(&"death_bolt", {"damage": 500.0, "plague": 3.0})
	await frames(70)
	check("Plague: three small bolts for three others", _count_hurt() == 3, "%d hurt" % _count_hurt())


func _test_hands() -> void:
	section("Grave Hands")
	await _reset()
	_spawn_group(3, 0.9)
	await _fire_once(&"grave_hands", {"crush": 0.9})
	await _wait_for(func() -> bool: return _count_hurt() == 3, 60)
	check("they hold", horde.agents.hold_times[0] > 0.3, "%.2f s" % horde.agents.hold_times[0])
	var first: float = _get_losses()[0]
	await frames(80)
	check("Crush: they close once more", _get_losses()[0] > first * 1.7, "%.0f then %.0f" % [first, _get_losses()[0]])
	check("and sink back", _find_all("RisenHand").is_empty())
	await _reset()
	_spawn_group(2, 0.9)
	horde.agents.healths[0] = horde.agents.max_healths[0] * 0.2
	await _fire_once(&"grave_hands", {"drag": 0.25})
	await frames(110)
	check("Dragged Under: only the weak one is gone", horde.get_count() == 1, "%d left" % horde.get_count())
	await _reset()
	_spawn_group(12, 2.6)
	await _fire_once(&"grave_hands", {"again": 1.0, "radius": 2.7})
	await frames(70)
	check("They Keep Coming: more hands for others", _count_hurt() == 8, "%d hurt" % _count_hurt())


func _test_shards() -> void:
	section("Bone Shards")
	await _reset()
	_spawn_row(2, 1.5)
	await _fire_once(&"bone_shards", {"ricochet": 1.0})
	await frames(40)
	var losses: Array[float] = _get_losses()
	check("Ricochet: the second one, for less", losses[1] > 0.0 and losses[1] < losses[0], str(losses))
	await _reset()
	_spawn_row(1, 1.0)
	spawn_tough(OPEN_GROUND + Vector3(1.0, 0.0, -5.0))
	horde.agents.speeds.fill(0.0)
	for n in 5:
		await _fire_once(&"bone_shards", {"fifth": 3.0})
		await frames(16)
	check("Marrow Burst: the fifth hurts those around", _count_hurt() == 2, str(_get_losses()))
	await _reset()
	_use(&"bone_shards", 0, 0, 1).set("_cooldown_left", 99.0)
	_spawn_group(1, 0.5)
	for n in 6:
		await _fire_once(&"bone_shards", {"storm": 6.0})
	check("Bone Storm: the sixth throw goes all around", _find_all("BoneShot").size() >= 12, "%d shards" % _find_all("BoneShot").size())


func _test_skull() -> void:
	section("Skull Bomb")
	await _reset()
	_spawn_group(3, 0.8)
	await _fire_once(&"skull_bomb", {"bounces": 1.0})
	await _wait_for(func() -> bool: return _count_hurt() == 3, 90)
	var first: float = _get_losses()[0]
	await frames(50)
	check("Last Laugh: it goes off again", _get_losses().max() > first * 1.3, str(_get_losses()))
	await _reset()
	_spawn_group(3, 0.8)
	await _fire_once(&"skull_bomb", {"fire": 2.5})
	await _wait_for(func() -> bool: return _count_hurt() == 3, 90)
	first = _get_losses().max()
	await frames(60)
	check("Soul Fire: the ground burns", not _find_all("SoulPatch").is_empty() and _get_losses().max() > first)
	await frames(120)
	check("for a while", _find_all("SoulPatch").is_empty())
	await _reset()
	for n in 2:
		horde.spawn(0, OPEN_GROUND + Vector3(n * 0.6, 0.0, -6.0))
	var far: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -11.0))
	var serial: int = horde.agents.serials[far]
	horde.agents.speeds.fill(0.0)
	await _fire_once(&"skull_bomb", {"damage": 500.0, "heads": 3.0})
	await frames(110)
	check("Heads Will Roll: a skull of the dead flies on", horde.get_agent_health(horde.agents.find(serial)) < TOUGH)


## Fires a move once, with these numbers in place of its own.
func _fire_once(id: StringName, numbers: Dictionary) -> void:
	var ability: Ability = player.loadout.find(player.ability_pool.find(id))
	if ability == null:
		ability = TrainingBuild.set_ability(player, id, 0, 0, 1)
	ability.set("_cooldown_left", 99.0)
	# The swarm finds whoever was just put there from the next tick on.
	await frames(2)
	ability.get("_values").merge(numbers, true)
	ability._activate()


func _use(id: StringName, tier: int, form: int, rank: int) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, rank)
	ability.set("_cooldown_left", 0.03)
	return ability


func _reset() -> void:
	release_all()
	remove_abilities()
	for kind in IN_FLIGHT:
		for node in _find_all(kind):
			node.free()
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(6)


## One behind the other, from 5 m in front of the player on.
func _spawn_row(count: int, gap: float) -> void:
	for n in count:
		spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -5.0 - n * gap))
	horde.agents.speeds.fill(0.0)


func _spawn_group(count: int, radius: float) -> void:
	for n in count:
		var angle: float = TAU * n / count
		spawn_tough(OPEN_GROUND + Vector3(cos(angle) * radius, 0.0, -6.0 + sin(angle) * radius))
	horde.agents.speeds.fill(0.0)


func _get_losses() -> Array[float]:
	var losses: Array[float] = []
	for i in horde.get_count():
		losses.append(horde.agents.max_healths[i] - horde.get_agent_health(i))
	return losses


func _count_hurt() -> int:
	return _get_losses().filter(func(loss: float) -> bool: return loss > 0.1).size()


func _find_all(kind: String) -> Array[Node]:
	return get_tree().root.find_children("*", kind, true, false)


func _wait_for(is_done: Callable, limit: int) -> bool:
	for n in limit:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()
