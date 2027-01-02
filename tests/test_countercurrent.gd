extends "res://tests/aegis_harness.gd"
## Tests the Countercurrent Fusion (Aegis + Lightning): answers that numb,
## answers for running through the numb and their limit, the three
## transformations, Thunder Gate, Take the Bolt and its class steps.
## Run with: tests/run_all.sh countercurrent

var rule: CountercurrentRule
var shock: ShockRules
var _answers: int = 0


func _run_tests() -> void:
	_listen()
	shock = ShockRules.find(self)
	aegis.answered.connect(func(_b: AegisBlow, _f: Dictionary) -> void: _answers += 1)
	await _test_answer()
	await _test_run_through()
	await _test_rally()
	await _test_pulse()
	await _test_hammer()
	await _test_gate()
	await _test_bolt()
	await _test_class_steps()


## An ability with this Fusion's transformation, about to fire.
func _fused(id: StringName, rank: int = 1, form: int = 0) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, 3, form, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability

func _start(id: StringName = &"", tier: int = 0) -> void:
	await _begin(id, tier)
	for kind in ["LightningBall", "StormGate", "StormShield"]:
		for node in _find_all(kind):
			node.free()
	TrainingBuild.unlock_fusion(player, &"countercurrent")
	_use(&"mirror_ward", 0, 0, 1).set_physics_process(false)
	barrier.catchers.clear()
	_fresh_barrier()
	await frames(4)
	rule = CountercurrentRule.find(self)
	health.invulnerable = false


func _count_numb() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(shock.is_numb(index))
	return count


## A lane of enemies ahead, numb. The player runs down it.
func _run_lane(count: int, ticks: int) -> int:
	health.invulnerable = true
	for n in count:
		var index: int = spawn_tough(player.global_position + Vector3(0.25 * (n % 2), 0.0, -1.5 - 0.6 * n))
		horde.bodies.hold(index, 9.0)
		shock.make_numb(index, true)
		shock.let_through(index, 300)
	var before: int = rule.passes
	_answers = 0
	Input.action_press("move_forward")
	await frames(ticks)
	release_all()
	return rule.passes - before


func _test_answer() -> void:
	section("The answer leaves them Shocked and numb")
	for n in 3:
		await _start()
		var foe: int = _stand(Vector3(0.0, 0.0, -1.6))
		var left: int = _stand(Vector3(-1.0, 0.0, -1.9))
		var right: int = _stand(Vector3(1.0, 0.0, -1.9))
		var far: int = _stand(Vector3(0.0, 0.0, -7.0))
		_blow(foe)
		await frames(3)
		check("the striker and the two beside", shock.is_numb(foe) and shock.is_numb(left) and shock.is_numb(right) and not shock.is_numb(far))
		check("Shocked too", shock.is_shocked(foe) and shock.is_shocked(left) and shock.is_shocked(right))
		check("and not pushed", Vector2(horde.agents.knock_x[foe], horde.agents.knock_z[foe]).length() < 0.1)
	var boss: BigEnemy = _add_boss(player.global_position + Vector3(0.0, 0.0, -4.0))
	horde.strikes.last_striker = Foe.from_boss(boss)
	_open_player()
	health.take_damage(5.0)
	await frames(3)
	check("a boss is only Shocked", boss.status.has(Status.Kind.SHOCKED))
	boss.free()


func _test_run_through() -> void:
	section("Running through the numb")
	for n in 3:
		await _start()
		var before: float = barrier.get_current()
		var through: int = await _run_lane(10, 60)
		check("they are run through", through >= 6, str(through))
		check("no more than three answers a second", _answers >= 2 and _answers <= 4, str(_answers))
		check("the barrier loses nothing", barrier.get_current() >= before)
	await _start()
	for n in 6:
		horde.bodies.hold(spawn_tough(player.global_position + Vector3(0.0, 0.0, -1.5 - 0.6 * n)), 9.0)
	health.invulnerable = true
	var passes: int = rule.passes
	Input.action_press("move_forward")
	await frames(60)
	release_all()
	check("nothing for those that are not numb", rule.passes == passes, str(rule.passes - passes))


func _test_rally() -> void:
	section("Rally")
	for n in 3:
		await _start()
		health.invulnerable = true
		await _hold_crowd(player.global_position + Vector3(0.0, 0.0, -6.0), 8, 1.0)
		var ability: Ability = _fused(&"lightning_ball", 1)
		await _wait_for(func() -> bool: return not _find_all("LightningBall").is_empty(), 60)
		ability.set_physics_process(false)
		var ball: LightningBall = _find_all("LightningBall")[0]
		var first: float = ball.speed
		var least: int = 6
		for m in 900:
			if not is_instance_valid(ball) or ball.get("_rally") == null:
				break
			least = mini(least, (ball.get("_rally") as RallyFlight).bounces_left)
			await physics_frame
		check("it bounces off the barrier six times", least == 0, "%d left" % least)
		check("faster each time", is_instance_valid(ball) and ball.speed > first * 1.9, "%.0f to %.0f" % [first, ball.speed if is_instance_valid(ball) else 0.0])
	await _start()
	await _hold_crowd(player.global_position + Vector3(0.0, 0.0, -6.0), 8, 1.0)
	barrier.break_now(&"test")
	barrier.set("_broken_left", 9.0)
	var last: Ability = _fused(&"lightning_ball", 1)
	await _wait_for(func() -> bool: return not _find_all("LightningBall").is_empty(), 60)
	last.set_physics_process(false)
	await frames(200)
	var passing: LightningBall = _find_all("LightningBall")[0]
	check("while Broken it flies past", passing.get("_rally") != null and (passing.get("_rally") as RallyFlight).bounces_left == 6)


func _test_pulse() -> void:
	section("Second Pulse")
	for n in 3:
		await _start()
		var field: Ability = _fused(&"lightning_area", 1)
		field.set("_cooldown_left", 1000.0)
		var edge: int = _stand(Vector3(5.8, 0.0, -2.0))
		var through: int = await _run_lane(3, 25)
		check("the field strikes twice as far", through > 0 and _lost(edge) > 0.0, "%d, %.0f" % [through, _lost(edge)])


func _test_hammer() -> void:
	section("Thunder Hammer")
	for n in 3:
		await _start()
		var hammer: Ability = _fused(&"retribution", 3, 1)
		hammer.set("_cooldown_left", 1000.0)
		await _run_lane(5, 50)
		var counted: int = rule.passes - int(hammer.get("_seen_passes"))
		hammer.make_ready()
		await frames(2)
		var all: Array = AegisHammers.of(self).get_drops()
		check("a hammer for each, up to the limit", all.size() == 1 + mini(counted, int(hammer.value("most"))), "%d for %d" % [all.size(), counted])
		hammer.set_physics_process(false)
		check("the target is Shocked", all.size() > 0 and (all[0] as AegisHammers.Drop).hit.status == Status.Kind.SHOCKED)
		await frames(90)


## How many an awake gate has struck. -1 for none that is awake.
func _gate_struck() -> int:
	var all: Array[Node] = _find_all("StormGate")
	return (all[0] as StormGate).struck.size() if not all.is_empty() and (all[0] as StormGate).is_awake else -1


func _test_gate() -> void:
	section("Thunder Gate")
	for n in 3:
		await _start()
		await place(Vector3(0.0, 0.0, 6.0))
		health.invulnerable = true
		for m in 8:
			spawn_tough(player.global_position + Vector3(m * 0.4 - 1.4, 0.0, 2.5 + m % 2))
		Input.action_press("move_forward")
		await frames(3)
		var ability: Ability = _use(&"thunder_gate", 0, 0, 1)
		check("the gate slams down", await _wait_for(func() -> bool: return not _find_all("StormGate").is_empty(), 60))
		ability.set_physics_process(false)
		var gate: StormGate = _find_all("StormGate")[0]
		check("it sleeps", not gate.is_awake and gate.struck.is_empty())
		check("running through wakes it", await _wait_for(func() -> bool: return _gate_struck() >= 0, 150))
		await frames(20)
		release_all()
		check("those who follow are struck", await _wait_for(func() -> bool: return _gate_struck() >= 3, 200), str(_gate_struck()))
		check("and numb", _count_numb() >= 1, str(_count_numb()))


func _test_bolt() -> void:
	section("Take the Bolt")
	for n in 3:
		await _start(&"stormguard")
		health.invulnerable = true
		for m in 70:
			horde.bodies.hold(spawn_tough(player.global_position + _around(m, 70, 5.0 + 1.5 * (m % 4))), 9.0)
		await frames(2)
		player.skills.press(PRIMARY)
		await frames(2)
		check("it costs a fifth of the barrier", absf(barrier.get_share() - 0.8) < 0.03, "%.2f" % barrier.get_share())
		check("sixty go numb", _count_numb() == 60, str(_count_numb()))
		await frames(100)
		check("for two seconds", _count_numb() == 60, str(_count_numb()))
		await frames(25)
		check("no longer", _count_numb() == 0, str(_count_numb()))
	await _start(&"stormguard")
	player.skills.press(PRIMARY)
	var through: int = await _run_lane(12, 70)
	check("every one is answered in that time", _answers >= through - 1 and _answers > 5, "%d of %d" % [_answers, through])
	await _start(&"stormguard")
	var near: int = _stand(Vector3(5.0, 0.0, 0.0))
	var far: int = _stand(Vector3(-8.0, 0.0, 0.0))
	barrier.break_now(&"test", false)
	await frames(40)
	player.skills.press(PRIMARY)
	await frames(2)
	check("while Broken it reaches half as far", shock.is_numb(near) and not shock.is_numb(far))


func _test_class_steps() -> void:
	section("Struck in Passing and The Shield of Storms")
	for n in 3:
		await _start(&"stormguard", 3)
		player.skills.press(PRIMARY)
		var through: int = await _run_lane(6, 45)
		horde.damage_agent(0, _make_hit(0.0), Vector3.ZERO)
		var before: float = _lost(0)
		await _wait_for(func() -> bool: return _lost(0) > before + 20.0, 150)
		check("a bolt falls on those run through", through > 2 and _lost(0) > before + 20.0, "%d, %.0f" % [through, _lost(0) - before])
	for n in 3:
		await _start(&"stormguard", 5)
		var foe: int = _stand(Vector3(0.0, 0.0, -2.0))
		player.skills.press(PRIMARY)
		await frames(3)
		var shield: StormShield = _find_all("StormShield")[0]
		for m in 40:
			_blow(foe, 0.5)
			await frames(5)
		check("each blow calls a bolt, one in 0.8 seconds", shield.bolts >= 3 and shield.bolts <= 5, str(shield.bolts))
		check("it goes after six seconds", await _wait_for(func() -> bool: return _find_all("StormShield").is_empty(), 240))
