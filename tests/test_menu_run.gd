extends Node
## One run through the real scenes: from the main menu to floor 1, down to floor 2,
## back to the menu and on with "Continue Run". It loads no level of its own.

const _LONGEST_WAIT: int = 3000

var _failures: int = 0


func _ready() -> void:
	SavedRun.forget()
	get_tree().change_scene_to_file(Ascent.MENU)
	await _wait_for(Ascent.MENU)
	_check("the menu opens with a free mouse", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	Heroes.choose(Heroes.roster.find(&"the_snowbound"))
	Ascent.begin()
	await _wait_for(Ascent.FLOORS[0])
	var player: PlayerController = PlayerController.find(self)
	_check("Begin Ascent leads to floor 1 as the chosen character", player.get_node("VisualRoot/Body").scene_file_path == Heroes.current.body.resource_path)
	TrainingBuild.set_ability(player, &"water_orb", 2)
	Ascent.climb(player, RunDirector.find(self))
	await _wait_for(Ascent.FLOORS[1])
	_check("the way down saves the run", SavedRun.peek().get("depth", 0) == 2)
	GamePause.push()
	Ascent.open_menu()
	await _wait_for(Ascent.MENU)
	_check("the pause menu leads back", not get_tree().paused and Ascent.depth == 1)
	Ascent.resume()
	await _wait_for(Ascent.FLOORS[1])
	player = PlayerController.find(self)
	var held: Array[Ability] = player.loadout.get_abilities()
	_check("Continue Run goes on at floor 2 with the build", Ascent.depth == 2 and held.any(func(ability: Ability) -> bool: return ability.definition.id == &"water_orb" and ability.tier == 2), "%d moves" % held.size())
	RunDirector.find(self)._on_player_died()
	_check("death ends the saved run", SavedRun.peek().is_empty())
	print("\nFAILURES: ", _failures)
	get_tree().quit(mini(_failures, 1))


func _wait_for(path: String) -> void:
	for n in _LONGEST_WAIT:
		await get_tree().process_frame
		var scene: Node = get_tree().current_scene
		if scene != null and scene.scene_file_path == path and not Descent.is_travelling:
			break
	# The new player gets the build a few ticks after the level has started.
	for n in 30:
		await get_tree().physics_frame


func _check(what: String, passed: bool, note: String = "") -> void:
	if not passed:
		_failures += 1
	print("  %s  %s  %s" % ["PASS" if passed else "FAIL", what, note])
