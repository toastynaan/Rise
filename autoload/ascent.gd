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
##   Ascent.travel(4)    start on floor 4 with a ready-made build
##
## Floor 1 is the forest. The floors below are worlds built from a seed. See
## scripts/worlds/world_floor.gd.
##
## To start on another floor from a terminal: "-- floor=3 seed=42".

## Sent after the floor number went up. In the game the next floor's scene
## loads by itself. A test that built its level by hand swaps it here.
signal climbed(depth: int)

const FLOORS: Array[String] = [
	"res://scenes/floors/forest.tscn",
	"res://scenes/worlds/forgotten_kingdom.tscn",
	"res://scenes/worlds/hollow_depths.tscn",
	"res://scenes/worlds/eternal_crypt.tscn",
	"res://scenes/worlds/ember_realm.tscn",
	"res://scenes/worlds/astral_sanctum.tscn",
]
const TRAINING: String = "res://scenes/arenas/spike_arena.tscn"
const PRACTICE: String = "res://scenes/arenas/practice_yard.tscn"
const _PLANS: Array[FloorPlan] = [
	preload("res://resources/floors/floor_1.tres"),
	preload("res://resources/floors/floor_2.tres"),
	preload("res://resources/floors/floor_3.tres"),
	preload("res://resources/floors/floor_4.tres"),
	preload("res://resources/floors/floor_5.tres"),
	preload("res://resources/floors/floor_6.tres"),
]

var depth: int = 1
## Seconds and kills from the floors already left behind.
var total_time: float = 0.0
var total_kills: int = 0

var plan: FloorPlan:
	get:
		return _PLANS[clampi(depth, 1, _PLANS.size()) - 1]

var _carried: Dictionary = {}
## True after travel(): the player gets a build on arrival.
var _wants_build: bool = false


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("floor="):
			_start_at.call_deferred(int(argument.trim_prefix("floor=")))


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


## Starts a new run on any floor, with random cards for the floors above it.
## For looking at a floor, not for playing.
func travel(to_depth: int) -> void:
	reset()
	depth = clampi(to_depth, 1, FLOORS.size())
	_wants_build = depth > 1
	_load_floor()


## Whether the player still has to get the build of travel(). Asks once.
func take_wants_build() -> bool:
	var wants: bool = _wants_build
	_wants_build = false
	return wants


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
	_wants_build = false


## Leaves the run for the training arena. "Restart run" in the arena's
## pause menu leads back to floor 1.
func open_training() -> void:
	reset()
	GamePause.reset()
	get_tree().change_scene_to_file(TRAINING)


## Leaves the run for the practice yard, where single moves are tried out.
func open_practice() -> void:
	reset()
	GamePause.reset()
	get_tree().change_scene_to_file(PRACTICE)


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
		Descent.go(FLOORS[depth - 1], plan)


## Tests load their level by hand and have no current scene.
func _start_at(to_depth: int) -> void:
	await get_tree().process_frame
	if get_tree().current_scene != null and to_depth > 1:
		travel(to_depth)
