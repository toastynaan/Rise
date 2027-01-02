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
##   Ascent.begin()      a new run from the main menu
##   Ascent.resume()     the run that waits on disk. See SavedRun
##   Ascent.open_menu()  back to the main menu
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
const MENU: String = "res://scenes/menu/main_menu.tscn"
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
## True after travel() and in the practice places. That is for trying things out:
## it is never saved, and dying there does not end the saved run.
var _is_visit: bool = false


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
	if not _is_visit:
		SavedRun.write(_carried, depth, total_time, total_kills)
	_load_floor.call_deferred()


## Starts a new run on any floor, with random cards for the floors above it.
## For looking at a floor, not for playing.
func travel(to_depth: int) -> void:
	reset()
	depth = clampi(to_depth, 1, FLOORS.size())
	_wants_build = depth > 1
	_is_visit = true
	_load_floor()


## A new run, from the main menu. The one on disk is over.
func begin() -> void:
	reset()
	SavedRun.forget()
	_load_floor()


## Goes on with the run on disk, at the start of the floor it had reached.
func resume() -> void:
	var saved: Dictionary = SavedRun.read()
	if saved.is_empty():
		begin()
		return
	reset()
	depth = clampi(saved["depth"], 1, FLOORS.size())
	total_time = saved["seconds"]
	total_kills = saved["kills"]
	_carried = saved["carried"]
	var hero: Hero = Heroes.roster.find(saved["hero"])
	if hero != null:
		Heroes.choose(hero)
	_load_floor()


## The run is over, for better or worse. Told by RunDirector.
func end_run() -> void:
	if not _is_visit:
		SavedRun.forget()


## Leaves for the main menu. A saved run keeps waiting there.
func open_menu() -> void:
	reset()
	GamePause.reset()
	get_tree().change_scene_to_file(MENU)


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
	_is_visit = false


## Leaves the run for the training arena. "Restart run" in the arena's
## pause menu leads back to floor 1.
func open_training() -> void:
	reset()
	_is_visit = true
	GamePause.reset()
	get_tree().change_scene_to_file(TRAINING)


## Leaves the run for the practice yard, where single moves are tried out.
func open_practice() -> void:
	reset()
	_is_visit = true
	GamePause.reset()
	get_tree().change_scene_to_file(PRACTICE)


## Starts a new run from floor 1. In a level that is not a floor (the
## training arena) it goes to floor 1 too.
func restart() -> void:
	reset()
	SavedRun.forget()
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
	if get_tree().current_scene != null:
		travel(to_depth)
