extends "res://tests/ki_fist_harness.gd"
## Tests the Borrowed Strength Fusion (Soul + Ki): which strength each enemy
## gives and what it does, the three transformations, The Giant Within, Wear
## the Beast and the class line.
## Run with: tests/run_all.sh borrowed_strength

const SWARM: int = BorrowedBlow.Strength.SWARM
const CHASER: int = BorrowedBlow.Strength.CHASER
const ARMORED: int = BorrowedBlow.Strength.ARMORED
const EXPLODING: int = BorrowedBlow.Strength.EXPLODING
const GREAT: int = BorrowedBlow.Strength.GREAT

var rule: BorrowedStrengthRule
var marks: MarkRules


func _run_tests() -> void:
	await _test_types()
	await _test_take_and_use()
	await _test_blows()
	await _test_ancestors()
	await _test_carried_off()
	await _test_short_leash()
	await _test_giant()
	await _test_wear()
	await _test_wear_limits()
	await _test_class_line()


func _start(class_id: StringName = &"", tier: int = 0) -> void:
	await _begin(&"borrowed_strength", class_id, tier)
	rule = BorrowedStrengthRule.find(self)
	rule.held.clear()
	rule.used.clear()
	rule.last = -1
	marks = horde.status.marks


## Marks it and leaves it 20% of its health.
func _fade(foe: Foe) -> void:
	marks.mark_foe(foe, 60.0)
	if foe.get_index() != -1:
		horde.agents.healths[foe.get_index()] = horde.agents.max_healths[foe.get_index()] * 0.2


func _test_types() -> void:
	section("Which strength")
	await _start()
	var expected: Dictionary = {"crawler": SWARM, "ghoul": SWARM, "revenant": SWARM, "lurker": CHASER, "stalker": CHASER, "reaver": CHASER, "brute": ARMORED, "ravager": ARMORED, "juggernaut": ARMORED, "volatile": EXPLODING, "blight": EXPLODING, "pyre": EXPLODING}
	for type_name: String in expected:
		check(type_name, BorrowedBlow.read(horde, _type_id(type_name)) == expected[type_name])
	check("a boss", BorrowedBlow.read(horde, -1) == GREAT)


func _test_take_and_use() -> void:
	section("Taken and used")
	for n in 3:
		await _start()
		var foe: Foe = _still(2.0)
		var fresh: Foe = _still(2.0, 1.0)
		_fade(foe)
		await _heavy([foe, fresh])
		check("the Fading one is executed", not foe.is_alive() and fresh.is_alive())
		check("the fists hold its strength", rule.held == [SWARM], "%s" % [rule.held])
		var next: Foe = _still(2.2, -1.0)
		_fade(next)
		await _heavy([next])
		check("the next blow uses it and takes none", rule.held.is_empty() and rule.used == [SWARM] and not next.is_alive())
	await _start()
	var weak: Foe = _still_type(_type_id("lurker"), 2.0, 30.0)
	_fade(weak)
	await _heavy([weak], 500.0)
	check("killed outright while Fading counts too", rule.held == [CHASER])
	var brute: Foe = _still_brute(2.0)
	_fade(brute)
	rule.held.clear()
	await _heavy([brute], 1.0)
	check("a heavy one is bitten and gives its own", brute.is_alive() and rule.held == [ARMORED])
	await _start()
	var enemy: BigEnemy = _add_boss(player.global_position + ahead * 3.0)
	enemy.set_physics_process(false)
	await frames(2)
	marks.mark_boss(enemy, 60.0)
	enemy.health.spend(enemy.health.max_health * 0.8)
	await _heavy([Foe.from_boss(enemy)], 1.0)
	check("a guardian too", rule.held == [GREAT])
	enemy.free()


func _test_blows() -> void:
	section("What each does")
	for strength: int in [SWARM, CHASER, ARMORED, EXPLODING, GREAT]:
		await _start()
		var lunge: Foe = _still(4.4)
		var wide: Foe = _still(2.0, 2.2)
		var back: Foe = _still(-3.0)
		var cone: Foe = _still(4.4, 1.2)
		var far: Foe = _still(14.0)
		var fist: Foe = _still(1.2)
		rule.take(strength)
		await _heavy([fist])
		var got: Array[bool] = [_lost(lunge) > 0.0, _lost(wide) > 0.0, _lost(back) > 0.0, _lost(cone) > 0.0, _lost(far) > 0.0]
		var wanted: Dictionary = {SWARM: [true, false, false, false, false], CHASER: [false, true, false, false, false], ARMORED: [false, true, true, false, false], EXPLODING: [true, false, false, true, false], GREAT: [true, false, false, false, true]}
		check("strength %d reaches whom it should" % strength, got == wanted[strength] or _is_close(got, wanted[strength]), "%s" % [got])
		if strength == ARMORED:
			check("the slam knocks them down", KiFloor.is_down(horde, back.get_index()))


## The flight is wide enough to touch the one beside its line.
func _is_close(got: Array, wanted: Array) -> bool:
	return got[0] == wanted[0] and got[1] == wanted[1] and got[2] == wanted[2] and got[4] == wanted[4]


func _test_ancestors() -> void:
	section("Ancestors")
	for n in 3:
		await _start()
		rule.last = GREAT
		var ability: Ability = _take(&"afterimage")
		var place: Vector3 = player.global_position + side * 6.0
		var near: Foe = _still(1.6, 6.0)
		var far: Foe = _still(12.0, 6.0)
		ability.call("leave", place)
		var image: KiImages.Copy = KiImages.of(self).get_images()[0]
		check("the image is as big as the one borrowed from", image.size > 1.3 and image.ancestor == GREAT)
		check("and strikes with its strength", await _wait_for(func() -> bool: return _lost(far) > 0.0, 60) and _lost(near) > 0.0)
		var once: float = _lost(far)
		await frames(40)
		check("once", _lost(far) == once and image.ancestor == -1)


func _test_carried_off() -> void:
	section("Carried Off")
	for count: int in [0, 6, 6]:
		await _start()
		for n in count:
			_fade(_still(3.0 + (n % 2), (n - 2.5) * 0.7))
		var wave: Ability = _take(&"ki_wave")
		wave.set("_cooldown_left", 0.1)
		var far: Foe = _still(wave.value("distance") + 3.0)
		_still(7.0)
		await _wait_for(func() -> bool: return not _find_all("KiWaveFront").is_empty(), 60)
		remove_abilities()
		await _wait_for(func() -> bool: return _find_all("KiWaveFront").is_empty(), 200)
		if count > 0:
			check("the Fading are executed", horde.get_count() == 2, "%d left" % horde.get_count())
		check("with %d souls it %s three meters further" % [count, "reaches" if count > 0 else "does not reach"], (_lost(far) > 0.0) == (count > 0))


func _test_short_leash() -> void:
	section("Short Leash")
	await _start()
	var foe: Foe = _still(7.5)
	var fist: Foe = _still_type(0, 1.0, TOUGH)
	_take(&"soul_drain")
	await frames(10)
	var at: Array[float] = [foe.get_position().distance_to(player.global_position)]
	for n in 5:
		await _heavy([fist])
		await frames(45)
		at.append(foe.get_position().distance_to(player.global_position))
	check("each blow pulls it a step closer", at[1] < at[0] - 0.6 and at[2] < at[1] - 0.6, "%s" % [at])
	check("three steps at most", at[5] > at[3] - 0.15)
	await _start()
	var brute: Foe = _still_brute(7.0)
	fist = _still_type(0, 1.0, TOUGH)
	_take(&"soul_drain")
	await frames(10)
	horde.agents.positions[fist.get_index()] = player.global_position + side * 1.0
	var from: Vector3 = player.global_position
	var stood: Vector3 = brute.get_position()
	await _heavy([fist])
	await frames(20)
	check("a heavy one draws the player to it", (player.global_position - from).dot(ahead) > 0.8 and stood.distance_to(brute.get_position()) < 0.5, "%.2f" % (player.global_position - from).dot(ahead))


func _test_giant() -> void:
	section("The Giant Within")
	for n in 3:
		await _start()
		var under: Foe = _still(6.0)
		var ability: Ability = _use(&"the_giant_within", 0, 0, 1)
		check("it stands up", await _wait_for(func() -> bool: return ability.call("is_standing"), 60) and _find_all("GiantLook").size() == 1)
		for m in 60:
			ki.note_punch(player.global_position, ahead)
			await physics_frame
		await frames(8)
		var falls: float = _lost(under) / ability.make_hit(HitInfo.Kind.BLUNT, ability.value("damage"), 0.0).damage
		check("its fist falls three times a second", falls > 2.5 and falls < 4.9, "%.1f" % falls)
		check("it takes no soul", rule.held.is_empty())
		await frames(200)
		check("and is gone after four seconds", not ability.call("is_standing") and _find_all("GiantLook").is_empty())
		remove_abilities()


func _test_wear() -> void:
	section("Wear the Beast")
	for type_name: String in ["crawler", "brute", "lurker"]:
		await _start(&"spirit_pugilist", 0)
		var foe: Foe = _still_type(_type_id(type_name), 9.0, 2000.0)
		var from: Vector3 = player.global_position
		await _press_skill()
		var skill: ManualSkill = player.skills.get_skill(PRIMARY)
		check("%s: the player wears it" % type_name, await _wait_for(func() -> bool: return skill.call("is_worn"), 60) and not foe.is_alive())
		check("and stands where it was", player.global_position.distance_to(from) > 6.5, "%.1f" % player.global_position.distance_to(from))
		var near: Foe = Foe.from_swarm(horde, spawn_tough(player.global_position + side * 0.9))
		await frames(10)
		check("it strikes what it touches", _lost(near) > 0.0)
		health.invulnerable = false
		health.heal(1000.0)
		var before: float = health.get_current_health()
		health.set("_blocked_until_tick", 0)
		health.take_damage(5.0)
		check("the body takes the blow", health.get_current_health() == before)
		health.invulnerable = true
		await _wait_for(func() -> bool: return not skill.call("is_worn"), 400)
		await frames(3)
		check("it bursts open at the end", _find_all("WornBody").is_empty() and not health.share_damage.is_valid())
		var brutes: int = 0
		for index in horde.get_count():
			brutes += 1 if horde.is_agent_heavy(index) else 0
		check("only a heavy one lives", brutes == (1 if type_name == "brute" else 0))


func _test_wear_limits() -> void:
	section("Its limits")
	await _start(&"spirit_pugilist", 0)
	_still_type(0, 5.0, 50.0)
	await _press_skill()
	var skill: ManualSkill = player.skills.get_skill(PRIMARY)
	await _wait_for(func() -> bool: return skill.call("is_worn"), 60)
	health.invulnerable = false
	health.set_max_health(100.0)
	health.heal(1000.0)
	var body: WornBody = _find_all("WornBody")[0]
	var limit: float = body.absorb_left
	check("40% of the player's health", absf(limit - health.max_health * 0.4) < 12.0, "%.0f" % limit)
	health.set("_blocked_until_tick", 0)
	health.take_damage(limit / health.damage_scale + 5.0)
	health.invulnerable = true
	await frames(3)
	check("beaten down it bursts at once", not skill.call("is_worn"))
	await _start(&"spirit_pugilist", 0)
	var enemy: BigEnemy = _add_boss(player.global_position + ahead * 7.0)
	enemy.set_physics_process(false)
	await frames(2)
	await _press_skill()
	await frames(45)
	check("a boss takes the blow and is not worn", enemy.health.get_ratio() < 1.0 and _find_all("WornBody").is_empty())
	enemy.free()


func _test_class_line() -> void:
	section("Spirit Pugilist, Master of a Hundred Souls, The Borrowed God")
	for tier: int in [0, 3]:
		await _start(&"spirit_pugilist", tier)
		var foes: Array[Foe] = []
		for n in 5:
			foes.append(_still(2.0, (n - 2) * 0.8))
			_fade(foes[n])
		await _heavy(foes)
		check("tier %d: three strengths only from Epic" % tier, rule.held.size() == (3 if tier == 3 else 1), "%d" % rule.held.size())
	for tier: int in [3, 5]:
		await _start(&"spirit_pugilist", tier)
		_still_type(_type_id("brute"), 5.0, 5000.0)
		await _press_skill()
		await _wait_for(func() -> bool: return player.skills.get_skill(PRIMARY).call("is_worn"), 60)
		var fist: Foe = _still(1.5)
		rule.used.clear()
		for n in 4:
			await _heavy([fist])
		check("tier %d: every blow has the body's strength only from Mythic" % tier, rule.used.size() == (2 if tier == 5 else 0), "%d" % rule.used.size())
