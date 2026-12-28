extends "res://tests/test_harness.gd"
## Checks the player's body, the Risen: that it follows what the player does,
## that abilities move his arms, that his eyes show his power, and that he
## falls when he dies.

var _body: RisenBody
var _tree: AnimationTree


func _run_tests() -> void:
	_body = player.get_node("VisualRoot/Body")
	_tree = _body.get_node("AnimationTree")
	silence_abilities()
	await clear_horde()
	await place(Vector3(0.0, 0.1, 14.0))
	await _test_stances()
	await _test_casting()
	await _test_eyes()
	await _test_death()


func _test_stances() -> void:
	section("Stances")
	await frames(20)
	check("he stands", _body.motion.is_standing())
	Input.action_press("move_forward")
	await frames(40)
	check("he runs", _body.motion.stance == RisenMotion.Stance.GROUND and _body.motion.speed > 4.0, "%.1f m/s" % _body.motion.speed)
	(player.get_node("Jump") as PlayerJump).request()
	await frames(12)
	check("he jumps", _body.motion.stance == RisenMotion.Stance.AIR)
	await _wait_for_stance(RisenMotion.Stance.GROUND)
	check("he lands", _body.motion.stance == RisenMotion.Stance.GROUND)
	await frames(20)
	player.slide.press()
	await frames(12)
	check("he slides", _body.motion.stance == RisenMotion.Stance.SLIDE)
	player.slide.release()
	release_all()
	await _wait_for_stance(RisenMotion.Stance.GROUND)


func _test_casting() -> void:
	section("Casting")
	await frames(60)
	give(&"fireball")
	silence_abilities()
	var ability: Ability = player.loadout.find(player.ability_pool.find(&"fireball"))
	for listener in player.offense.after_fire:
		listener.call(ability)
	await frames(6)
	check("an ability raises one hand", _is_playing(&"cast_right") != _is_playing(&"cast_left"))


func _test_eyes() -> void:
	section("Eyes")
	await frames(120)
	var before: float = _body.look.power
	player.classes.tier = AbilityTier.COUNT - 1
	await frames(180)
	check("a higher class burns brighter", _body.look.power > before + 0.4, "%.2f to %.2f" % [before, _body.look.power])


func _test_death() -> void:
	section("Death")
	health.invulnerable = false
	health.kill()
	await frames(5)
	check("he falls", _body.motion.stance == RisenMotion.Stance.DEATH)
	check("his abilities stop", not player.loadout.can_process())
	await frames(150)
	check("the fire goes out", _body.look.get_glow() < 0.01, "%.2f" % _body.look.get_glow())


func _is_playing(gesture: StringName) -> bool:
	return _tree.get("parameters/%s/active" % gesture)


func _wait_for_stance(stance: RisenMotion.Stance) -> void:
	for i in 180:
		if _body.motion.stance == stance:
			return
		await physics_frame
