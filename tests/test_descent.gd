extends Node
## Checks the way through the dungeon as the game does it: every floor is
## opened by leaving the one above through its seal, with the fade between
## them, and the build comes along. Run with: tests/run_all.sh descent
##
## "descent 3" starts on floor 3 with a ready-made build instead.

const _WAIT_SECONDS: float = 20.0

var _failures: int = 0


func _ready() -> void:
	_main()


func _main() -> void:
	Codex.save_enabled = false
	# As in the game: the floors are the current scene, one after the other.
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var first: int = 1
	if arguments.size() > 1:
		first = int(arguments[1])
	get_tree().change_scene_to_file(Ascent.FLOORS[0])
	if first > 1:
		while get_tree().current_scene == null:
			await get_tree().process_frame
		Ascent.travel(first)
	var level: int = 0
	for depth in range(first, Ascent.get_floor_count() + 1):
		if not await _arrive(depth):
			break
		var player: PlayerController = PlayerController.find(self)
		_check("floor %d: the build came along" % depth, player.experience.level >= level, "level %d, %d abilities" % [player.experience.level, player.loadout.get_abilities().size()])
		level = player.experience.level
		if depth == Ascent.get_floor_count():
			break
		RunDirector.find(self).escape()
	print("\nFAILURES: ", _failures)
	get_tree().quit(mini(_failures, 1))


## Waits until the floor is there and its raid has started.
func _arrive(depth: int) -> bool:
	var waited: float = 0.0
	while waited < _WAIT_SECONDS:
		await get_tree().process_frame
		waited += get_process_delta_time()
		var run: RunDirector = RunDirector.find(self)
		var player: PlayerController = PlayerController.find(self)
		if player != null and player.is_node_ready() and player.level_up.dealer != null and not player.level_up.picker.is_valid():
			player.level_up.picker = func(options: Array[ChoiceOption]) -> int: return randi_range(0, options.size() - 1)
		if Ascent.depth == depth and run != null and run.phase == RunDirector.Phase.RAID and not Descent.is_travelling:
			_check("floor %d opens" % depth, true, "%s after %.1f s" % [get_tree().current_scene.name, waited])
			return true
	var player: PlayerController = PlayerController.find(self)
	_check("floor %d opens" % depth, false, "level %s, scene %s" % [player and player.experience.level, get_tree().current_scene])
	return false


func _check(label: String, passed: bool, detail: String = "") -> void:
	if passed:
		print("  PASS  ", label, "  ", detail)
	else:
		_failures += 1
		print("  FAIL  ", label, "  ", detail)
