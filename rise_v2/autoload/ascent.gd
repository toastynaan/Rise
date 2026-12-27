extends Node
## Carries one run down the dungeon, floor by floor. Registered as the
## autoload "Ascent".
##
## It knows which floor the run is on, holds that floor's FloorPlan, and
## keeps the player's build while the next floor loads.
##
##   Ascent.depth        1 on the first floor
##   Ascent.plan         the numbers for this floor
##   Ascent.climb(...)   leave this floor for the next
##
## Floor 1 is the forest. The others use the old stone floor until their own
## worlds are built: then change their entry in FLOORS.

## Sent after the floor number went up. In the game the next floor's scene
## loads by itself. A test that built its level by hand swaps it here.
signal climbed(depth: int)

const FLOORS: Array[String] = [
	"res://scenes/floors/forest.tscn",
	"res://scenes/floors/floor_01.tscn",
	"res://scenes/floors/floor_01.tscn",
]
const TRAINING: String = "res://scenes/arenas/spike_arena.tscn"
const _PLANS: Array[FloorPlan] = [
	preload("res://resources/floors/floor_1.tres"),
	preload("res://resources/floors/floor_2.tres"),
	preload("res://resources/floors/floor_3.tres"),
]

var depth: int = 1
## Seconds and kills from the floors already left behind.
var total_time: float = 0.0
var total_kills: int = 0

var plan: FloorPlan:
	get:
		return _PLANS[clampi(depth, 1, _PLANS.size()) - 1]

var _carried: Dictionary = {}


func get_floor_count() -> int:
	return FLOORS.size()


func is_last_floor() -> bool:
	return depth >= FLOORS.size()


## Leaves the floor: keeps the player's build and loads the next one.
func climb(player: PlayerController, run: RunDirector) -> void:
	_carried = PlayerSnapshot.save(player)
	total_time += run.elapsed
	total_kills += run.kills
	depth += 1
	_load_floor.call_deferred()


## True when a build is waiting to be handed back to the player.
func has_carried() -> bool:
	return not _carried.is_empty()


## Gives the carried build to the new floor's player.
func restore(player: PlayerController) -> void:
	PlayerSnapshot.restore(player, _carried)
	_carried = {}


## Forgets the run. The next floor loaded is floor 1 with a new build.
func reset() -> void:
	depth = 1
	total_time = 0.0
	total_kills = 0
	_carried = {}


## Leaves the run for the training arena. "Restart run" in the arena's
## pause menu leads back to floor 1.
func open_training() -> void:
	reset()
	GamePause.reset()
	get_tree().change_scene_to_file(TRAINING)


## Starts a new run from floor 1. In a level that is not a floor (the
## training arena) it goes to floor 1 too.
func restart() -> void:
	reset()
	GamePause.reset()
	var tree: SceneTree = get_tree()
	tree.change_scene_to_file(FLOORS[0])


func _load_floor() -> void:
	GamePause.reset()
	climbed.emit(depth)
	if get_tree().current_scene != null:
		get_tree().change_scene_to_file(FLOORS[depth - 1])
