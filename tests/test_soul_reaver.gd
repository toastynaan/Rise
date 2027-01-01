extends "res://tests/test_harness.gd"
## Tests the Soul Reaver Fusion (Blood + Soul): healing that becomes Souls
## and Souls that pay for blood, the three transformations, Sunder, The
## Spilled Cup and the class line.
## Run with: tests/run_all.sh soul_reaver

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1

var marks: MarkRules


func _run_tests() -> void:
	marks = MarkRules.find(self)
	await _test_rule()
	await _test_reavers_kiss()
	await _test_wraith_leeches()
	await _test_two_cups()
	await _test_sunder()
	await _test_sunder_boss()
	await _test_spilled_cup()
	await _test_class_line()


func _test_rule() -> void:
	section("Healing above full health becomes Souls")
	await _reset()
	player.souls.current = 0
	player.blood.heal_share(0.06)
	await frames(150)
	check("six hundredths of blood healing give six Souls", absi(player.souls.current - 6) <= 1, str(player.souls.current))
	player.souls.current = 0
	for n in 180:
		player.souls.heal_trace(1.0)
		await physics_frame
	check("Soul healing does too, one a second", player.souls.current >= 2 and player.souls.current <= 5, str(player.souls.current))
	player.health.spend(40.0)
	await frames(10)
	player.souls.current = 0
	player.blood.heal_share(0.06)
	await frames(150)
	check("a hurt player is healed instead", player.souls.current == 0 and player.health.get_ratio() > 0.6)
	player.health.spend(player.health.max_health * 0.68)
	player.souls.current = 20
	var before: float = player.health.get_current_health()
	var strength: float = player.blood.pay(4.0)
	check("Souls pay for blood the player cannot spare", strength == 1.0 and player.souls.current < 20 and is_equal_approx(player.health.get_current_health(), before), str(player.souls.current))
	player.souls.current = 0
	check("with no Souls it is half as strong", player.blood.pay(4.0) == PlayerBlood.UNPAID_STRENGTH)
	player.health.heal(1000.0)
	TrainingBuild.unlock_fusion(player, &"live_blood")
	player.traits.remove(&"soul_reaver")
	await frames(3)
	player.blood.heal_share(0.06)
	await frames(150)
	check("nothing of this without the Fusion", player.souls.current == 0, str(player.souls.current))


func _test_reavers_kiss() -> void:
	section("Reaver's Kiss")
	await _reset()
	var foe: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.0)))
	_take(&"soul_drain", 3)
	var losses: Array[float] = []
	var share: float = 1.0
	for n in 4:
		await _until(func() -> bool: return foe.get_health_share() < share, 200)
		losses.append(share - foe.get_health_share())
		share = foe.get_health_share()
	check("each drain opens a wound", horde.wounds.get_count(foe.get_index()) >= 4, str(horde.wounds.get_count(foe.get_index())))
	check("and hurts more than the last", losses[1] > losses[0] and losses[3] > losses[1], str(losses))
	remove_abilities()


func _test_wraith_leeches() -> void:
	section("Wraith Leeches")
	await _reset()
	for n in 4:
		_spawn_still(OPEN_GROUND + Vector3(n * 1.5 - 2.0, 0.0, -6.0))
	_take(&"leech_swarm", 3)
	player.souls.current = 0
	await _until(func() -> bool: return _find("WraithShroud") != null, 200)
	check("they are wraiths", _find("WraithShroud") != null)
	await _until(func() -> bool: return player.souls.current >= 3, 500)
	check("each brings a Soul home", player.souls.current >= 3, str(player.souls.current))
	remove_abilities()


func _test_two_cups() -> void:
	section("Feast of Two Cups")
	for round_number in 3:
		await _reset()
		var beside: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(1.2, 0.0, -4.0)))
		for n in 4:
			var index: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -3.0 - n * 0.7))
			horde.agents.healths[index] = 1.0
			marks.mark(index)
		player.health.spend(30.0)
		player.souls.current = 50
		var health: float = player.health.get_current_health()
		_take(&"soul_devour", 3)
		await _until(func() -> bool: return horde.get_count() == 1, 400)
		remove_abilities()
		await frames(70)
		check("the devoured burst and wound the one beside", horde.wounds.get_count(beside.get_index()) >= 2)
		check("and their blood heals", player.health.get_current_health() > health + 1.5, "%.1f to %.1f" % [health, player.health.get_current_health()])


func _test_sunder() -> void:
	section("Sunder")
	for round_number in 3:
		await _reset()
		var brute: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -6.0), BRUTE))
		_spawn_still(OPEN_GROUND + Vector3(6.0, 0.0, -6.0))
		_take(&"sunder", 0)
		await _until(func() -> bool: return _find("SunderedSoul") != null, 200)
		remove_abilities()
		var torn: SunderedSoul = _find("SunderedSoul")
		check("the soul of the tough one is torn out", torn != null and torn.body.get_key() == brute.get_key())
		await frames(3)
		check("the body is held", horde.bodies.has(brute.get_index(), HordeBodies.Flag.HELD))
		var share: float = brute.get_health_share()
		_hit(torn._soul, TOUGH * 0.1)
		await frames(3)
		check("what hurts the soul hurts the body", brute.get_health_share() < share - 0.05, "%.3f" % (share - brute.get_health_share()))
		_hit(torn._soul, TOUGH * 100.0)
		await frames(3)
		check("one great hit cannot kill through it", brute.is_alive())
		horde.agents.healths[brute.get_index()] = TOUGH
		share = brute.get_health_share()
		await _until(func() -> bool: return _find("SunderedSoul") == null, 400)
		await frames(3)
		check("the soul slams back and is gone", horde.get_count() == 2 and brute.get_health_share() < share, str(horde.get_count()))
	await _reset()
	var brute: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -6.0), BRUTE))
	_take(&"sunder", 0)
	await _until(func() -> bool: return _find("SunderedSoul") != null, 200)
	remove_abilities()
	player.souls.current = 0
	_hit(brute, TOUGH * 10.0)
	await frames(5)
	check("a body that dies sets its soul free", _find("SunderedSoul") == null and horde.get_count() == 0 and player.souls.current >= 3)


func _test_sunder_boss() -> void:
	section("Sunder and a boss")
	await _reset()
	var knight: BigEnemy = _add_knight(OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
	_take(&"sunder", 0)
	await _until(func() -> bool: return _find("SunderedSoul") != null, 200)
	remove_abilities()
	await frames(5)
	check("a boss walks at half speed", is_equal_approx(knight.status.get_speed_scale(), 0.5))
	var share: float = knight.health.get_ratio()
	_hit((_find("SunderedSoul") as SunderedSoul)._soul, 1.0e5)
	await frames(3)
	var lost: float = share - knight.health.get_ratio()
	check("one hit on its soul takes little of it", lost > 0.0 and lost < 0.04, "%.3f" % lost)
	knight.free()
	await frames(5)
	check("and it ends with the boss", _find("SunderedSoul") == null)


func _test_spilled_cup() -> void:
	section("The Spilled Cup")
	await _reset()
	TrainingBuild.set_class(player, &"soul_reaver", 1)
	var widths: Array[float] = []
	for souls: int in [0, 15, 50]:
		await _reset_field()
		player.souls.current = souls
		var foes: Array[Foe] = _add_row()
		await _press()
		await frames(2)
		var flood: CupFlood = _find("CupFlood")
		widths.append(flood.half_width)
		var left: int = player.souls.current
		check("%d Souls: it spends thirty at most" % souls, absi(left - maxi(souls - 30, 0)) <= 1, str(left))
		await _until(func() -> bool: return _find("CupFlood") == null, 200)
		check("%d Souls: it hits who stands in the way" % souls, foes.any(func(foe: Foe) -> bool: return foe.get_health_share() < 1.0))
		await frames(260)
		if souls == 50:
			var back: int = player.souls.current - left
			check("up to half of the Souls come back at full health", back >= 6 and back <= 19, str(back))
	check("more Souls make it wider", widths[0] < widths[1] and widths[1] < widths[2], str(widths))


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"soul_reaver", 5)
	player.souls.current = 50
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var weak: Array[Foe] = []
	for n in 6:
		var index: int = _spawn_still(OPEN_GROUND + way * 14.0 + Vector3(n * 0.8 - 2.0, 0.0, 0.0))
		horde.agents.healths[index] = TOUGH * 0.2
		weak.append(_foe(index))
	var near: Foe = _foe(_spawn_still(OPEN_GROUND + way * 6.0))
	await _press()
	await _until(func() -> bool: return _find("BottomlessCup") != null, 200)
	check("Mythic: a whirlpool stays where it ends", _find("BottomlessCup") != null)
	var share: float = near.get_health_share()
	await _until(func() -> bool: return _find("CupFlood") == null, 200)
	check("Epic: the flood runs back and hits again", near.get_health_share() < share)
	await _until(func() -> bool: return _find("BottomlessCup") == null, 400)
	check("the whirlpool drinks the Fading", weak.filter(func(foe: Foe) -> bool: return foe.is_alive()).size() <= 1)
	TrainingBuild.clear_class(player)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"soul_reaver")
	player.traits.add(&"soul_reaver")
	player.health.heal(1000.0)
	await _reset_field()


func _reset_field() -> void:
	await clear_horde()
	SpilledBlood.of(arena).drink(OPEN_GROUND, 100.0)
	await frames(65)
	place(OPEN_GROUND)
	await frames(6)


func _add_row() -> Array[Foe]:
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var foes: Array[Foe] = []
	for n in 24:
		foes.append(_foe(_spawn_still(OPEN_GROUND + way * (4.0 + n / 6 * 2.0) + way.cross(Vector3.UP) * (n % 6 - 2.5) * 0.7)))
	return foes


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _hit(foe: Foe, damage: float) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	foe.strike(hit, Vector3.ZERO)


func _foe(index: int) -> Foe:
	return Foe.from_swarm(horde, index)


func _find(kind: String) -> Node:
	for node in arena.find_children("*", kind, true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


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
	knight.get_node("AI").set_physics_process(false)
	return knight


func _until(is_done: Callable, most: int) -> void:
	for n in most:
		if is_done.call():
			return
		await physics_frame
