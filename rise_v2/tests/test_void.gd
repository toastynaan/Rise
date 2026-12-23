extends "res://tests/void_harness.gd"
## Tests the Void school: each ability at every tier and form, how enemies
## are moved, Corruption and its limit, bosses, the passives, the skills and
## every class step. Portals have their own file, test_portals.gd.
## Run with: tests/run_all.sh void

const ABILITIES: Array[StringName] = [&"void_orb", &"null_field", &"spatial_collapse", &"rift_prison"]


func _run_tests() -> void:
	await _test_tiers()
	await _test_moving()
	await _test_corruption()
	await _test_store()
	await _test_orb()
	await _test_field()
	await _test_collapse()
	await _test_prison()
	await _test_passives()
	await _test_rift_step()
	await _test_riftwalker()
	await _test_voidheart()


## Tough enemies near the player and in a group further off, with a Brute.
func _spawn_crowd() -> void:
	for n in 12:
		spawn_tough(OPEN_GROUND + _around(n, 12, 2.2))
	for n in 14:
		spawn_tough(Vector3(0.0, 0.0, -6.0) + _around(n, 14, 1.0 + n % 3))
	_spawn_brute(Vector3(4.0, 0.0, -3.0))


func _test_tiers() -> void:
	section("Every tier and form")
	for id: StringName in [&"void_orb", &"null_field", &"spatial_collapse", &"rift_prison", &"rift_portal"]:
		var definition: AbilityDefinition = player.ability_pool.find(id)
		var top: int = AbilityTier.Tier.LEGENDARY
		if not definition.get_options(AbilityTier.Tier.MYTHIC, []).is_empty():
			top = AbilityTier.Tier.MYTHIC
		check("%s has the ranks its top tier allows" % id, definition.get_total_ranks() >= AbilityTier.MAX_RANK[top], "%d ranks" % definition.get_total_ranks())
	for id in ABILITIES:
		for tier in 6:
			for form in 2:
				if (form == 1 and tier < 2) or (tier == 5 and id != &"void_orb"):
					continue
				await _reset()
				_spawn_crowd()
				_use(id, tier, form, 3)
				var dealt: bool = await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > 0.0, 150)
				await frames(45)
				check("%s, tier %d, form %d" % [id, tier, form], dealt and _is_everybody_safe(), "%.0f damage" % player.damage_log.get_amount(id))
				player.damage_log.get("_totals").clear()


func _test_moving() -> void:
	section("Moving")
	await _reset()
	var index: int = spawn_tough(Vector3(0.0, 0.0, -4.0))
	await frames(2)
	check("relocate", rift.relocate(index, Vector3(6.0, 0.0, -4.0)) and horde.get_agent_position(index).distance_to(Vector3(6.0, 0.0, -4.0)) < 0.1)
	check("once every two seconds", not rift.relocate(index, Vector3.ZERO) and rift.was_moved(index))
	var heard: Array[int] = [0]
	rift.moved.connect(func(moves: Array[RiftMove]) -> void: heard[0] += moves.size(), CONNECT_ONE_SHOT)
	await frames(2)
	check("the move is reported", heard[0] == 1)
	await frames(120)
	check("then again", rift.can_relocate(index))
	check("never into a wall", rift.relocate(index, Vector3(12.0, 0.0, 12.0)) and horde.nav.is_walkable_at(horde.get_agent_position(index)))
	var other: int = spawn_tough(Vector3(-15.0, 0.0, -20.0))
	await frames(2)
	var stood: Vector3 = horde.get_agent_position(other)
	var went: bool = rift.relocate(other, Vector3(-27.0, 0.0, -24.0))
	var landed: Vector3 = horde.get_agent_position(other)
	check("never into the closed room", not VAULT.has_point(Vector2(landed.x, landed.z)) and (went or landed == stood))
	check("never further than 25 m from the player", not rift.relocate(other, Vector3(-40.0, 0.0, 40.0)))
	var brute: int = _spawn_brute(Vector3(3.0, 0.0, -5.0))
	await frames(2)
	check("no heavy one", not rift.relocate(brute, Vector3.ZERO) and not rift.fold(brute, Vector3.ZERO))
	await _reset()
	for n in 30:
		spawn_tough(Vector3(0.0, 0.0, -5.0) + _around(n, 30, 1.0 + n % 4))
	await frames(2)
	var center: Vector3 = Vector3(0.0, 0.0, -5.0)
	var serials: Array[int] = rift.pack(rift.gather(center, 5.0), center, 0.6)
	await frames(20)
	check("a crowd is packed on one spot", serials.size() == 30 and _count_at(center, 2.1) == 30, "%d in it" % _count_at(center, 2.1))
	await frames(150)
	check("and walks on", _count_at(player.global_position, 6.0) == 30 and _is_everybody_safe())


func _test_corruption() -> void:
	section("Corrupted")
	await _reset()
	var index: int = spawn_tough(FAR_AWAY)
	await frames(1)
	rift.corrupt(index, 5.0, 0.2)
	rift.corrupt(index, 5.0, 0.15)
	check("the strongest share counts", is_equal_approx(rift.get_share(index), 0.2))
	horde.damage_agent(index, _make_hit(100.0), Vector3.ZERO)
	check("and raises every hit", is_equal_approx(TOUGH - horde.get_agent_health(index), 120.0), "%.1f" % (TOUGH - horde.get_agent_health(index)))
	rift.burden(index)
	check("a burden adds a tenth", is_equal_approx(rift.get_share(index), 0.3))
	rift.corrupt(index, 5.0, 0.5)
	rift.double_share(horde.agents.serials[index])
	check("sixty percent is the most", is_equal_approx(rift.get_share(index), 0.6))
	var knight: BigEnemy = _add_boss(FAR_AWAY + Vector3(3.0, 0.0, 0.0))
	await frames(2)
	rift.corrupt_boss(knight, 5.0, 0.3)
	rift.burden_boss(knight)
	await frames(2)
	var before: float = knight.health.get_current_health()
	knight.take_hit(_make_hit(100.0), Vector3.ZERO)
	check("the same for a boss", is_equal_approx(before - knight.health.get_current_health(), 140.0), "%.1f" % (before - knight.health.get_current_health()))
	knight.queue_free()


func _test_store() -> void:
	section("Out of the world and back")
	await _reset()
	for n in 12:
		spawn_tough(Vector3(0.0, 0.0, -5.0) + _around(n, 12, 1.5))
	await frames(2)
	horde.agents.healths[3] = 777.0
	horde.status.apply(3, Status.Kind.BURNING, 9.0, 0.0)
	var store: RiftStore = RiftStore.new(horde)
	for index in horde.query_circle(Vector3(0.0, 0.0, -5.0), 4.0):
		store.take(index)
	await frames(2)
	check("they are gone", horde.get_count() == 0 and store.get_count() == 12)
	store.let_out(Vector3(5.0, 0.0, -5.0))
	await frames(2)
	var is_kept: bool = false
	for index in horde.get_count():
		is_kept = is_kept or (is_equal_approx(horde.get_agent_health(index), 777.0) and horde.status.has(index, Status.Kind.BURNING))
	check("they are back, as they were", horde.get_count() == 12 and is_kept and _count_at(Vector3(5.0, 0.0, -5.0), 2.5) == 12)


func _test_orb() -> void:
	section("Void Orb")
	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -6.0), 14, 2.5)
	_use(&"void_orb", 3, 0, 1)
	check("it leaves a seam", await _wait_for(func() -> bool: return not _find_all("RiftSeam").is_empty(), 200))
	silence_abilities()
	await _reset()
	await _hold_crowd(OPEN_GROUND, 30, 6.4)
	await _hold_crowd(OPEN_GROUND, 30, 7.2)
	_use(&"void_orb", 4, 0, 1)
	silence_abilities()
	var ability: Ability = player.loadout.find(player.ability_pool.find(&"void_orb"))
	ability.call(&"_refresh_moons")
	var moons: BlackMoons = ability.get("_moons")
	check("the moon swallows a few", await _wait_for(func() -> bool: return moons.count_held() >= 8, 300), "%d held" % moons.count_held())
	check("and lets all of them out", await _wait_for(func() -> bool: return moons.count_held() == 0, 1500) and horde.get_count() == 60, "%d of 60" % horde.get_count())
	await _reset()
	for n in 90:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + _around(n, 90, 5.6 + (n % 6) * 0.4)), 30.0)
	_use(&"void_orb", 5, 0, 1)
	silence_abilities()
	ability = player.loadout.find(player.ability_pool.find(&"void_orb"))
	ability.call(&"_refresh_moons")
	moons = ability.get("_moons")
	moons.set("_eclipse_wait", 0.0)
	check("Eclipse", await _wait_for(func() -> bool: return moons.is_eclipse_open(), 1300))
	await frames(170)
	check("it folds the crowd away", moons.count_held() > 40, "%d held" % moons.count_held())
	await frames(60)
	check("and it is over", moons.count_held() == 0 and horde.get_count() == 90 and _is_everybody_safe(), "%d of 90" % horde.get_count())


func _test_field() -> void:
	section("Null Field")
	await _reset()
	var index: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0))
	_use(&"null_field", 3, 0, 1)
	check("the push becomes a skip", await _wait_for(func() -> bool: return horde.get_agent_position(index).distance_to(OPEN_GROUND) > 5.5, 60), "%.1f m" % horde.get_agent_position(index).distance_to(OPEN_GROUND))
	var arrow: float = ArrowGuard.clip(self, OPEN_GROUND + Vector3(0.0, 1.0, -9.0), Vector3.BACK, 12.0)
	check("an arrow ends at its edge", arrow < 8.0 and ArrowGuard.clip(self, OPEN_GROUND + Vector3(0.0, 1.0, -9.0), Vector3.BACK, 12.0) == 12.0, "%.1f m" % arrow)
	await _reset()
	for n in 40:
		spawn_tough(OPEN_GROUND + _around(n, 40, 5.0 + (n % 3) * 0.4))
	var ability: Ability = _use(&"null_field", 4, 0, 1)
	ability.set("_pulses", 4)
	await _wait_for(func() -> bool: return int(ability.get("_pulses")) == 5, 60)
	silence_abilities()
	await frames(14)
	var on_ring: int = _count_at(OPEN_GROUND, 5.0) - _count_at(OPEN_GROUND, 2.4)
	check("Inversion makes a ring", on_ring >= 36, "%d on it" % on_ring)


func _test_collapse() -> void:
	section("Spatial Collapse")
	await _reset()
	var knight: BigEnemy = _add_boss(Vector3(0.0, 0.0, -5.0))
	await frames(2)
	await _hold_crowd(Vector3(0.0, 0.0, -5.0), 12, 2.5)
	var before: float = knight.health.get_current_health()
	var ability: Ability = _use(&"spatial_collapse", 3, 0, 1)
	await _wait_for(func() -> bool: return knight.health.get_current_health() < before, 90)
	await frames(10)
	var lost: float = before - knight.health.get_current_health()
	check("each body hurts the tough one", lost > ability.value("crush") * 2.0, "%.0f damage" % lost)
	knight.queue_free()
	await _reset()
	await _hold_crowd(Vector3(-6.0, 0.0, -5.0), 14, 1.6)
	await _hold_crowd(Vector3(6.0, 0.0, -5.0), 14, 1.6)
	_use(&"spatial_collapse", 4, 1, 1)
	check("two groups slam together", await _wait_for(func() -> bool: return _count_at(Vector3(0.0, 0.0, -5.0), 3.0) >= 24, 90), "%d there" % _count_at(Vector3(0.0, 0.0, -5.0), 3.0))
	await frames(80)
	check("and scatter", _count_at(Vector3(0.0, 0.0, -5.0), 1.6) < 12 and _is_everybody_safe())


func _test_prison() -> void:
	section("Rift Prison")
	await _reset()
	for n in 10:
		spawn_tough(Vector3(0.0, 0.0, -7.0) + _around(n, 10, 1.4))
	await _hold_crowd(Vector3(0.0, 0.0, -16.0), 14, 1.5)
	_use(&"rift_prison", 0, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("RiftCell").is_empty(), 60)
	var cell: RiftCell = _find_all("RiftCell")[0] as RiftCell
	silence_abilities()
	var inside: int = _count_at(cell.global_position, cell.radius)
	await frames(100)
	check("nobody walks out", _count_at(cell.global_position, cell.radius) >= inside, "%d of %d" % [_count_at(cell.global_position, cell.radius), inside])
	cell.refills = true
	var hit: HitInfo = _make_hit(TOUGH * 2.0)
	horde.damage_circle(cell.global_position, 1.8, hit)
	await frames(30)
	check("the dead are replaced", _count_at(cell.global_position, cell.radius) >= mini(inside, 8), "%d inside" % _count_at(cell.global_position, cell.radius))
	await _reset()
	var knight: BigEnemy = _add_boss(Vector3(0.0, 0.0, -3.0))
	await frames(2)
	_use(&"rift_prison", 4, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("RiftCell").is_empty(), 60)
	silence_abilities()
	cell = _find_all("RiftCell")[0] as RiftCell
	await frames(60)
	check("a boss is sealed in", cell.is_inside(knight.global_position) and knight.global_position.distance_to(cell.global_position) < cell.radius)
	check("its blows stay inside", RiftCell.blocks(self, knight.global_position, cell.global_position + Vector3(0.0, 0.0, 8.0)))
	check("so do its arrows", ArrowGuard.clip(self, knight.global_position, Vector3.BACK, 20.0) < 2.0 * cell.radius)
	check("its Corruption counts twice", is_equal_approx(knight.status.get_power(Status.Kind.CORRUPTED) + knight.status.corrupt_extra, 0.4), "%.2f" % (knight.status.get_power(Status.Kind.CORRUPTED) + knight.status.corrupt_extra))
	await frames(90)
	check("for two seconds", not RiftCell.blocks(self, knight.global_position, player.global_position + Vector3(0.0, 0.0, 9.0)))
	knight.queue_free()
	cell.duration = 99.0
	await frames(3)
	check("the cell still seals after its boss has died", RiftCell.blocks(self, cell.global_position, cell.global_position + Vector3(0.0, 0.0, 9.0)))
	cell.free()


func _test_passives() -> void:
	section("Passives")
	await _reset()
	give(&"lost")
	give(&"tears")
	await frames(3)
	var index: int = spawn_tough(Vector3(0.0, 0.0, -4.0))
	await frames(1)
	rift.relocate(index, Vector3(4.0, 0.0, -6.0))
	check("Lost", horde.lost.is_lost(index))
	await clear_horde()
	index = spawn_tough(Vector3(0.0, 0.0, -5.0))
	spawn_tough(Vector3(0.0, 0.0, -6.6))
	await frames(1)
	rift.corrupt(index, 5.0, 0.1)
	horde.damage_agent(index, _make_hit(TOUGH * 2.0), Vector3.ZERO)
	var tears: TraitRule = player.get_node("VoidRules/Tears")
	check("the Corrupted leave a tear", int(tears.call(&"count")) == 1)
	check("the next one is sent back", await _wait_for(func() -> bool: return horde.get_count() == 1 and rift.was_moved(0), 110))


func _test_rift_step() -> void:
	section("Rift Step")
	await _reset()
	TrainingBuild.set_class(player, &"voidheart", 0)
	player.traits.remove(&"borrowed_ground")
	for n in 5:
		spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -8.0) + _around(n, 5, 0.6))
	Input.action_press("move_forward")
	await frames(3)
	var from: Vector3 = player.global_position
	player.skills.press(MOVEMENT)
	await frames(2)
	release_all()
	var moved: float = from.distance_to(player.global_position)
	check("eight meters on", moved > 7.5 and moved < 8.7, "%.1f m" % moved)
	check("those who stood there trade places", _count_at(from, 2.2) >= 4 and rift.is_corrupted(0), "%d there" % _count_at(from, 2.2))
	# The corner of the closed room lies ahead.
	await place(Vector3(-18.5, 0.0, -24.0))
	await frames(5)
	player.skills.get_skill(MOVEMENT).make_ready()
	Input.action_press("move_left")
	await frames(2)
	player.skills.press(MOVEMENT)
	await frames(2)
	release_all()
	check("never into the closed room", not VAULT.has_point(Vector2(player.global_position.x, player.global_position.z)), "%s" % player.global_position)
	for n in 12:
		await place(Vector3(-12.0 + n * 2.0, 0.0, 10.0))
		player.skills.get_skill(MOVEMENT).make_ready()
		Input.action_press("move_back" if n % 2 == 0 else "move_forward")
		await frames(2)
		player.skills.press(MOVEMENT)
		await frames(3)
		release_all()
		if not horde.is_reachable(player.global_position):
			check("the player always stands on open floor", false, "%s" % player.global_position)
	await place(OPEN_GROUND)


func _test_riftwalker() -> void:
	section("Riftwalker")
	await _reset()
	TrainingBuild.set_class(player, &"riftwalker", 0)
	await frames(2)
	for n in 12:
		spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0) + _around(n, 12, 0.8))
	check("Displacement", await _wait_for(func() -> bool: return _count_moved() > 0, 60))
	await frames(100)
	check("one every two seconds", _count_moved() == 1)
	await _reset()
	TrainingBuild.set_class(player, &"riftwalker", 1)
	player.traits.remove(&"displacement")
	await frames(2)
	var index: int = spawn_tough(Vector3(0.0, 0.0, -3.0))
	for n in 4:
		spawn_tough(Vector3(6.0, 0.0, -8.0) + _around(n, 4, 0.8))
	await frames(1)
	horde.status.apply(index, Status.Kind.CHILLED, 6.0, 0.4)
	rift.relocate(index, Vector3(6.0, 0.0, -8.0))
	await frames(3)
	var chilled: int = 0
	for n in horde.get_count():
		chilled += int(horde.status.has(n, Status.Kind.CHILLED))
	check("Carrier", chilled == 3, "%d chilled" % chilled)
	await _reset()
	TrainingBuild.set_class(player, &"riftwalker", 2)
	await _hold_crowd(Vector3(0.0, 0.0, -14.0), 10, 1.5)
	player.skills.press(MOVEMENT)
	await frames(5)
	check("Left Open", Portals.find(self) != null and Portals.find(self).all.size() == 1 and Portals.find(self).all[0].near.distance_to(OPEN_GROUND) < 0.6)
	await _reset()
	TrainingBuild.set_class(player, &"riftwalker", 3)
	var brute: int = _spawn_brute(Vector3(0.0, 0.0, -8.0))
	horde.bodies.hold(brute, 9.0)
	horde.spawn(0, OPEN_GROUND + Vector3(0.0, 0.0, -1.2))
	check("No Vacancy", await _wait_for(func() -> bool: return player.damage_log.get_amount(&"no_vacancy") > 60.0, 60) and horde.get_count() <= 2)
	await _reset()
	TrainingBuild.set_class(player, &"riftwalker", 4)
	player.traits.remove(&"displacement")
	await frames(2)
	var aimed: Vector3 = SkillAim.get_ground_point(player, 20.0)
	await _hold_crowd(aimed, 14, 2.0)
	var other: Vector3 = RiftSpots.find_open(horde, OPEN_GROUND + Vector3(0.0, 0.0, 9.0))
	await _hold_crowd(other, 10, 1.5)
	var fallen: Array[int] = [0]
	horde.bodies.landed.connect(func(_index: int, _place: Vector3, _speed: float, _wall: bool) -> void: fallen[0] += 1)
	player.skills.press(PRIMARY)
	await frames(200)
	check("Black Hole", player.damage_log.get_amount(&"black_hole") > 100.0)
	check("White Hole", fallen[0] >= 8 and _is_everybody_safe(), "%d fell" % fallen[0])


func _test_voidheart() -> void:
	section("Voidheart")
	await _reset()
	TrainingBuild.set_class(player, &"voidheart", 0)
	await _hold_crowd(Vector3(0.0, 0.0, -8.0), 20, 2.0)
	check("Borrowed Ground", await _wait_for(func() -> bool: return _count_moved() == 8, 150), "%d moved" % _count_moved())
	await frames(14)
	check("to the player's feet", _count_at(player.global_position, 5.0) == 8, "%d there" % _count_at(player.global_position, 5.0))
	await _reset()
	TrainingBuild.set_class(player, &"voidheart", 1)
	player.traits.remove(&"borrowed_ground")
	await frames(2)
	var index: int = spawn_tough(Vector3(0.0, 0.0, -4.0))
	for n in 4:
		spawn_tough(Vector3(5.0, 0.0, -4.0) + _around(n, 4, 0.6))
	await frames(1)
	rift.relocate(index, Vector3(5.0, 0.0, -4.0))
	await frames(2)
	horde.damage_agent(index, _make_hit(100.0), Vector3.ZERO)
	await frames(2)
	check("Overlap", player.damage_log.get_amount(&"overlap") > 100.0, "%.0f damage" % player.damage_log.get_amount(&"overlap"))
	await _reset()
	TrainingBuild.set_class(player, &"voidheart", 2)
	await _hold_crowd(Vector3(0.0, 0.0, -8.0), 24, 2.0)
	check("No Room", await _wait_for(func() -> bool: return player.damage_log.get_amount(&"no_room") > 0.0, 500))
	await _reset()
	TrainingBuild.set_class(player, &"voidheart", 3)
	var brute: int = _spawn_brute(Vector3(0.0, 0.0, -6.0))
	horde.bodies.hold(brute, 20.0)
	var bait: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, 1.2))
	var rule: TraitRule = player.get_node("VoidRules/ShortDistance")
	check("Short Distance finds one", await _wait_for(func() -> bool: return rule.call(&"get_target") != null, 150))
	horde.damage_agent(bait, _make_hit(500.0), Vector3.ZERO)
	await frames(3)
	check("a near blow lands on it", TOUGH - horde.get_agent_health(brute) >= 500.0)
	await _reset()
	TrainingBuild.set_class(player, &"voidheart", 0)
	player.traits.remove(&"borrowed_ground")
	await frames(2)
	for n in 20:
		spawn_tough(OPEN_GROUND + _around(n, 20, 3.5))
	await frames(2)
	player.skills.press(PRIMARY)
	await frames(3)
	check("Pocket Dimension", horde.get_count() == 0)
	check("they fall out again", await _wait_for(func() -> bool: return horde.get_count() == 20, 260))
	await frames(90)
	check("on their feet", _is_everybody_safe() and player.damage_log.get_amount(&"pocket_dimension") > 0.0)
	await _reset()
	TrainingBuild.set_class(player, &"voidheart", 4)
	player.traits.remove(&"borrowed_ground")
	await frames(2)
	for n in 20:
		horde.spawn(0, OPEN_GROUND + _around(n, 20, 3.0))
	await frames(2)
	player.skills.press(PRIMARY)
	check("Dead Star", await _wait_for(func() -> bool: return not _find_all("DeadStar").is_empty(), 260))
	await frames(110)
	check("its bodies die in it", horde.get_count() == 0, "%d left" % horde.get_count())
	await _reset()
	TrainingBuild.set_class(player, &"voidheart", 5)
	player.traits.remove(&"borrowed_ground")
	await frames(2)
	index = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -3.9))
	await frames(5)
	var before: float = horde.get_agent_position(index).distance_to(player.global_position)
	await frames(30)
	var gained: float = before - horde.get_agent_position(index).distance_to(player.global_position)
	var usual: float = horde.agents.speeds[index] * 0.5
	check("The Long Yard", gained > usual * 0.2 and gained < usual * 0.5, "%.2f m where %.2f is usual" % [gained, usual])


func _count_moved() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(rift.was_moved(index))
	return count
