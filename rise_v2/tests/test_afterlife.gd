extends "res://tests/aegis_pair_harness.gd"
## Tests the Afterlife Fusion (Soul + Aegis): the ghost and its limits, the
## three transformations, Locked Tomb, Give Up the Ghost and the class line.
## Run with: tests/run_all.sh afterlife

var rule: AfterlifeRule
var marks: MarkRules


func _run_tests() -> void:
	_listen()
	await _test_ghost()
	await _test_funeral_ring()
	await _test_dead_reflection()
	await _test_parting_breath()
	await _test_locked_tomb()
	await _test_give_up_the_ghost()
	await _test_class_line()


func _open(class_id: StringName = &"", tier: int = 0) -> void:
	await _start(&"afterlife", class_id, tier)
	rule = AfterlifeRule.find(self)
	marks = horde.status.marks


## Marked, and this share of its health left.
func _wound(foe: Foe, share: float) -> void:
	marks.mark_foe(foe)
	horde.agents.healths[foe.get_index()] = horde.agents.max_healths[foe.get_index()] * share


func _test_ghost() -> void:
	section("The ghost")
	for n in 3:
		await _open()
		var near: Foe = _still(1.0)
		var far: Foe = _still(6.0)
		var fading: Foe = _still(0.6, 0.8)
		_wound(fading, 0.1)
		await frames(10)
		check("a solid player marks nobody", not rule.is_ghost() and not _is_marked(near) and fading.is_alive())
		barrier.break_now(&"test", false)
		await frames(8)
		check("Broken, the player is a ghost", rule.is_ghost())
		check("it Marks whom it touches", _is_marked(near) and not _is_marked(far))
		check("and executes the Fading", not fading.is_alive() and rule.taken_count == 1)
		check("nobody stands in its way", (player.get_node("CrowdPush") as PlayerCrowdPush).get_push() == Vector3.ZERO)
		var before: float = health.get_current_health()
		_blow(near.get_index(), 5.0)
		check("a blow still hurts it", health.get_current_health() < before)
		var ticks: int = 0
		while rule.is_ghost() and ticks < 400:
			await physics_frame
			ticks += 1
		check("Broken still lasts five seconds", ticks > 270 and ticks < 310, "%d ticks" % ticks)
		check("then the player is solid", barrier.is_up() and (player.get_node("VisualRoot/Body") as Node3D).visible)
	await _open()
	for k in 60:
		_wound(_still(cos(k * 2.4) * 1.0, sin(k * 2.4) * 1.0), 0.05)
	var brute: Foe = _still_brute(0.9)
	_wound(brute, 0.05)
	barrier.break_now(&"test", false)
	await frames(40)
	check("forty a break at most", rule.taken_count == 40, "%d" % rule.taken_count)
	check("never a heavy one", brute.is_alive())
	await _open()
	player.traits.add(&"out_through_the_gap")
	var touched: Foe = _still(1.0)
	await frames(3)
	barrier.break_now(&"test", false)
	await frames(8)
	check("with Through the Gap it Brands", horde.status.has(touched.get_index(), Status.Kind.BRANDED))


func _test_funeral_ring() -> void:
	section("Funeral Ring")
	for n in 3:
		await _open()
		var half: Foe = _still(3.0)
		var plain: Foe = _still(3.0, 1.0)
		await frames(3)
		_take(&"bastion")
		check("a ring opens", await _wait_for(func() -> bool: return not _find_all("BastionRing").is_empty(), 60))
		var ring: BastionRing = _find_all("BastionRing")[0]
		silence_abilities()
		await frames(60)
		_wound(half, 0.45)
		_wound(plain, 0.6)
		check("at 45% it does not fade yet", not marks.is_foe_fading(half))
		barrier.break_now(&"test", false)
		await frames(10)
		check("the ring turns grey", ring.is_grey())
		check("then it fades at half health", marks.is_foe_fading(half) and not marks.is_foe_fading(plain))
		await frames(240)
		check("the ring stays while the player is a ghost", is_instance_valid(ring) and ring.left > 0.0 and rule.is_ghost())
		check("and ends when they are solid", await _wait_for(func() -> bool: return _find_all("BastionRing").is_empty(), 160))


func _test_dead_reflection() -> void:
	section("Dead Reflection")
	for n in 3:
		await _open()
		var striker: Foe = _still(1.4)
		var behind: Foe = _still(4.0)
		await frames(3)
		_take(&"mirror_ward")
		await _wait_for(func() -> bool: return not _find_all("WardMirror").is_empty(), 60)
		await frames(3)
		_blow(striker.get_index())
		await frames(3)
		check("the attacker is left Fading", striker.is_alive() and marks.is_foe_fading(striker))
		check("its soul runs into the crowd", await _wait_for(func() -> bool: return _hurt(behind) > 0.0, 60))
	await _open()
	var brute: Foe = _still_brute(1.4)
	await frames(3)
	_take(&"mirror_ward")
	await _wait_for(func() -> bool: return not _find_all("WardMirror").is_empty(), 60)
	await frames(3)
	_blow(brute.get_index())
	await frames(3)
	check("a heavy one is only Marked", _is_marked(brute) and not marks.is_foe_fading(brute))


func _test_parting_breath() -> void:
	section("Parting Breath")
	for n in 3:
		await _open()
		var first: Foe = _still(5.0)
		var second: Foe = _still(5.0, 2.0)
		await frames(3)
		_take(&"soul_devour").set("_cooldown_left", 99.0)
		await frames(3)
		_wound(first, 0.1)
		barrier.break_now(&"test", false)
		await frames(5)
		check("it devours as the barrier breaks", not first.is_alive())
		await _wait_for(func() -> bool: return barrier.get_broken_left() < 0.2, 400)
		check("not in between", second.is_alive())
		_wound(second, 0.1)
		await _wait_for(func() -> bool: return barrier.is_up(), 60)
		await frames(5)
		check("and as it returns", not second.is_alive())


func _test_locked_tomb() -> void:
	section("Locked Tomb")
	for n in 3:
		await _open()
		var first: Foe = _still(7.0)
		for k in 16:
			_still(7.0 + cos(k * 2.4) * 2.0, sin(k * 2.4) * 2.0)
		var outside: Foe = _still(3.0, 4.0)
		for index in range(1, horde.get_count()):
			horde.agents.healths[index] -= 5.0
		await frames(3)
		_take(&"locked_tomb").set("_cooldown_left", 0.03)
		check("a tomb closes", await _wait_for(func() -> bool: return not _find_all("TombOfLight").is_empty(), 60))
		var tomb: TombOfLight = _find_all("TombOfLight")[0]
		check("round the toughest and ten more", tomb.get_inside().size() == 11, "%d" % tomb.get_inside().size())
		var inside: Array[Foe] = tomb.get_inside().duplicate()
		silence_abilities()
		await frames(50)
		var before: float = _hurt(inside[3])
		_blow(outside.get_index())
		await frames(3)
		check("a blow echoes inside", _hurt(inside[3]) > before and tomb.echo_count == 1)
		check("and Marks them", _is_marked(inside[3]))
		_wound(inside[3], 0.1)
		_wound(inside[4], 0.1)
		barrier.break_now(&"test", false)
		await frames(3)
		check("the doors burst and the Fading are executed", not inside[3].is_alive() and tomb.executed_count == 2, "%d" % tomb.executed_count)
		check("the rest walk free", inside[5].is_alive())
		check("the tomb goes", await _wait_for(func() -> bool: return _find_all("TombOfLight").is_empty(), 60))
	await _open()
	var brute: Foe = _still_brute(7.0)
	await frames(3)
	_take(&"locked_tomb")
	await _wait_for(func() -> bool: return not _find_all("TombOfLight").is_empty(), 60)
	check("a heavy one is held", horde.agents.hold_times[brute.get_index()] > 0.0)
	await frames(75)
	check("for one second", horde.agents.hold_times[brute.get_index()] <= 0.0)
	await _open()
	var boss: BigEnemy = _still_boss(7.0)
	await frames(3)
	_take(&"locked_tomb")
	await _wait_for(func() -> bool: return not _find_all("TombOfLight").is_empty(), 60)
	check("a boss is Marked", marks.is_boss_marked(boss))
	var lost: float = _hurt(Foe.from_boss(boss))
	_blow(-1)
	await frames(4)
	check("and hears the echo", _hurt(Foe.from_boss(boss)) > lost)
	boss.free()


func _test_give_up_the_ghost() -> void:
	section("Give Up the Ghost")
	for n in 3:
		await _open(&"ghostguard")
		var beside: Foe = _still(0.0, 3.0)
		var from: Vector3 = player.global_position
		await _press_skill()
		check("the player is Broken at once", barrier.is_broken())
		await frames(40)
		var flown: float = RiftSpots.flat_distance(player.global_position, from)
		check("they fly 12 m", absf(flown - 12.0) < 1.5, "%.1f m" % flown)
		check("the suit stands where they were", _find_all("EmptySuit").size() == 1 and RiftSpots.flat_distance((_find_all("EmptySuit")[0] as Node3D).global_position, from) < 0.6)
		await frames(130)
		var suit: EmptySuit = _find_all("EmptySuit")[0]
		check("it answers once a second", suit.answered_count == 3, "%d" % suit.answered_count)
		# Its answers have pushed that one away. Others would have come since.
		horde.agents.positions[beside.get_index()] = from + side * 2.0
		var before: float = _hurt(beside)
		await _wait_for(func() -> bool: return _find_all("EmptySuit").is_empty(), 60)
		await frames(2)
		check("and breaks like a barrier", _hurt(beside) > before and barrier.is_broken())
		await _press_skill()
		await frames(5)
		check("Broken already: only the flight", _find_all("EmptySuit").is_empty())
		await frames(40)


func _test_class_line() -> void:
	section("The class line")
	for n in 3:
		await _open(&"ghostguard", 3)
		var marked: Foe = _still(7.0)
		var plain: Foe = _still(7.0, 2.0)
		barrier.break_now(&"test", false)
		await _wait_for(func() -> bool: return barrier.get_broken_left() < 0.2, 400)
		marks.mark_foe(marked)
		await _wait_for(func() -> bool: return barrier.is_up(), 60)
		await frames(3)
		check("Twice-Sworn Knight: the Marked are answered", _hurt(marked) > 0.0 and _hurt(plain) == 0.0)
	await _open(&"ghostguard", 5)
	for k in 16:
		_still(9.0 + k % 4 * 0.5, k / 4 * 0.5)
	barrier.break_now(&"test", true)
	await frames(3)
	var suits: Array[Node] = _find_all("EmptySuit")
	check("the last step: every break leaves a suit", suits.size() == 1)
	var from: Vector3 = (suits[0] as Node3D).global_position
	await frames(90)
	check("and it walks at the crowd", RiftSpots.flat_distance((suits[0] as Node3D).global_position, from) > 3.0)
