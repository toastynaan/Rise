extends Node
## Shared helpers for headless tests.
##
## A test file extends this script and overrides _run_tests(). The harness
## loads a level (the sandbox arena unless the test overrides
## _get_scene_path), runs the tests, prints the failure count and quits
## with exit code 0 (all passed) or 1.
##
## Test files are started by tests/run_test.gd, which adds the test as a
## node once the game has finished starting up.
##
## Run every test file with: tests/run_all.sh
## Run only some areas with:  tests/run_all.sh horde
##
## On load the level is made quiet: no enemies spawn, the player has no
## abilities, cannot be hurt and cannot pick up experience, and level-up
## questions answer themselves. A test switches on what it needs.

const ARENA_SCENE: String = "res://scenes/arenas/spike_arena.tscn"
## Arena nodes that would interfere with tests. They are removed on load.
const NODES_TO_REMOVE: Array[String] = ["RestartOnPlayerDeath", "SandboxSetup"]
const PLAYER_ACTIONS: Array[String] = ["move_forward", "move_back", "move_left", "move_right", "jump"]

var arena: Node3D
var player: PlayerController
var health: HealthComponent
var horde: HordeSim
var spawner: HordeSpawner
var gore: DeathDirector
var level_up: LevelUpFlow
var orbs: XpOrbs
var army: ArmySim

## Shortcuts, so a test can write `await physics_frame`.
var physics_frame: Signal:
	get:
		return get_tree().physics_frame

var _failures: int = 0


func _ready() -> void:
	_main()


## Override this in each test file.
func _run_tests() -> void:
	pass


func _main() -> void:
	await _load_arena()
	await _run_tests()
	release_all()
	print("\nFAILURES: ", _failures)
	if _failures > 0:
		get_tree().quit(1)
	else:
		get_tree().quit(0)


## Override to run the tests in a different level.
func _get_scene_path() -> String:
	return ARENA_SCENE


func _load_arena() -> void:
	# Tests must never write to the player's real save data.
	Codex.save_enabled = false
	var arena_scene: PackedScene = load(_get_scene_path())
	arena = arena_scene.instantiate() as Node3D
	for node_name in NODES_TO_REMOVE:
		if arena.has_node(node_name):
			arena.get_node(node_name).free()
	get_tree().root.add_child.call_deferred(arena)
	await arena.ready
	player = arena.get_node("Player")
	health = player.get_node("Health")
	horde = arena.get_node("Horde")
	spawner = horde.get_node("Spawner")
	gore = arena.get_node("Gore")
	army = arena.get_node("Army")
	# Wait until the arena has started. Nodes switch their processing on
	# when they become ready, which would undo an earlier switch-off.
	await physics_frame
	spawner.target_count = 0
	health.invulnerable = true
	orbs = arena.get_node("XpOrbs")
	orbs.pickup_radius = 0.0
	level_up = player.get_node("LevelUp")
	level_up.picker = func(_options: Array[ChoiceOption]) -> int: return 0
	player.get_node("CameraPivot").release_mouse()
	await frames(10)


func section(title: String) -> void:
	print("\n[", title, "]")


func check(label: String, passed: bool, detail: String = "") -> void:
	if passed:
		print("  PASS  ", label, "  ", detail)
	else:
		_failures += 1
		print("  FAIL  ", label, "  ", detail)


func info(text: String) -> void:
	print("  INFO  ", text)


## Waits for a number of physics ticks. 60 ticks = 1 second of game time.
func frames(count: int) -> void:
	for i in count:
		await physics_frame


func release_all() -> void:
	for action in PLAYER_ACTIONS:
		Input.action_release(action)


## Gives the player an ability, passive or movement skill by id, as if
## they had picked its card.
func give(id: StringName) -> void:
	level_up.dealer.grant(player.ability_pool.find(id))


## Picks an owned ability's upgrade card `times` times. Each card adds one
## step, to each of the ability's upgrades in turn.
func upgrade(id: StringName, times: int = 1) -> void:
	var definition: AbilityDefinition = player.ability_pool.find(id)
	for n in times:
		player.loadout.find(definition).upgrade_evenly(1)
		player.loadout.count_card(definition.school)


## Adds steps to one upgrade of an owned ability, for example
## raise(&"severing_slash", "pierce", 2).
func raise(id: StringName, stat: String, steps: int) -> void:
	player.loadout.find(player.ability_pool.find(id)).upgrade({stat: steps})


## Teleports the player and waits a few ticks.
func place(position: Vector3) -> void:
	release_all()
	player.global_position = position
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await frames(5)


## Removes every swarm enemy.
func clear_horde() -> void:
	spawner.target_count = 0
	var hit: HitInfo = HitInfo.new()
	hit.damage = 100000.0
	horde.damage_circle(Vector3.ZERO, 500.0, hit)
	await frames(3)


## The average flat distance from the swarm to the player.
func get_mean_distance() -> float:
	if horde.get_count() == 0:
		return 0.0
	var total: float = 0.0
	for i in horde.get_count():
		var offset: Vector3 = horde.get_agent_position(i) - player.global_position
		offset.y = 0.0
		total += offset.length()
	return total / horde.get_count()
