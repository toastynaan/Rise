extends "res://tests/test_harness.gd"
## The practice yard: moves, targets and keys, and that nothing in it reaches a
## real run.

const _YARD: String = "res://scenes/arenas/practice_yard.tscn"

var _yard: PracticeYard


func _get_scene_path() -> String:
	return _YARD


func _run_tests() -> void:
	_yard = arena as PracticeYard
	await _test_moves()
	await _test_keys()
	await _test_targets()
	await _test_safe()


func _test_moves() -> void:
	section("Every Fire move, at every tier and form")
	var moves: PracticeMoves = _yard.moves
	check("it opens on Fire", moves.school == Schools.School.FIRE, "%d moves" % moves.list.size())
	var wrong: PackedStringArray = PackedStringArray()
	for n in moves.list.size():
		for tier in AbilityTier.COUNT:
			moves.tier = tier
			for form in maxi(moves.get_forms().size(), 1):
				moves.step_form()
				await frames(2)
				if player.loadout.get_abilities().size() != 1 or player.loadout.find(moves.current) == null:
					wrong.append("%s %d" % [moves.current.id, tier])
		moves.step_move(1)
	check("the player holds that move and no other", wrong.is_empty(), ", ".join(wrong))


func _test_keys() -> void:
	section("Keys")
	var moves: PracticeMoves = _yard.moves
	moves.tier = 0
	var before: AbilityDefinition = moves.current
	await _press(KEY_DOWN)
	check("down: the next move", moves.current != before)
	await _press(KEY_RIGHT)
	check("right: a higher tier", moves.get_tier() > 0, AbilityTier.NAMES[moves.get_tier()])
	await _press(KEY_E)
	check("E: Blade comes right after Fire", moves.school == Schools.School.BLADE, "%d moves" % moves.list.size())
	check("its rebuilt moves come first", moves.is_rebuilt(moves.list[0]) and not moves.is_rebuilt(moves.list[-1]))
	await _press(KEY_Q)
	check("Q: back to Fire", moves.school == Schools.School.FIRE)
	await _press(KEY_M)
	check("M: slow motion", Engine.time_scale < 0.5)
	await _press(KEY_M)
	check("M again: full speed", Engine.time_scale == 1.0)
	await _press(KEY_N)
	check("N: night", _yard.is_night)
	await _press(KEY_N)


func _test_targets() -> void:
	section("Targets")
	_yard.moves.step_school(1)
	_yard.moves.step_school(-1)
	_yard.targets.never_die = true
	await _press(KEY_1)
	await frames(240)
	check("everyone stands on their spot", horde.get_count() == _yard.targets.spots.size(), "%d of %d" % [horde.get_count(), _yard.targets.spots.size()])
	check("they are hit, and the damage is counted", _yard.targets.get_damage_rate() > 0.0, "%.0f a second" % _yard.targets.get_damage_rate())
	check("nobody dies when they should not", _yard.targets.kills == 0)
	_yard.targets.never_die = false
	await _press(KEY_2)
	await frames(240)
	check("a walking crowd", horde.get_count() > 10, str(horde.get_count()))
	await _press(KEY_4)
	await frames(30)
	check("one strong enemy", get_tree().get_nodes_in_group(BigEnemy.GROUP).size() == 1 and horde.get_count() == 0)
	await _press(KEY_5)
	await frames(30)
	check("nobody", get_tree().get_nodes_in_group(BigEnemy.GROUP).is_empty() and horde.get_count() == 0)


func _test_safe() -> void:
	section("Nothing reaches a real run")
	var experience: Experience = player.get_node("Experience")
	check("no level was gained", experience.level == 1, str(experience.level))
	check("the player cannot die", health.invulnerable)
	Codex.save_enabled = true
	Codex.discover(&"practice_test")
	Codex.save_enabled = false
	check("no class counts as found", not Codex.is_discovered(&"practice_test"))
	player.global_position += Vector3(8.0, 0.0, 0.0)
	await _press(KEY_R)
	await frames(30)
	check("R: back at the start", player.global_position.distance_to(_yard.start) < 0.5)
	await _press(KEY_M)
	arena.free()
	check("slow motion ends with the yard", Engine.time_scale == 1.0)
	check("classes count again", not Codex.is_practice)


func _press(key: Key) -> void:
	for is_down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = is_down
		get_viewport().push_input(event)
		await frames(2)
