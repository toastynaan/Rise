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
const NODES_TO_REMOVE: Array[String] = ["RestartOnPlayerDeath", "SandboxSetup", "TrainingMenu"]
const PLAYER_ACTIONS: Array[String] = ["move_forward", "move_back", "move_left", "move_right", "jump"]
## The health of an enemy made by spawn_tough().
const TOUGH: float = 100000.0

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


## True if this part of the file was asked for, as in run_all.sh force:tiers. Without a
## part every one is.
func wants(part: String) -> bool:
	var name_and_part: PackedStringArray = OS.get_cmdline_user_args()[0].split(":")
	return name_and_part.size() < 2 or name_and_part[1] == part


## Override this in each test file.
func _run_tests() -> void:
	pass


func _main() -> void:
	TrainingBuild.gives_resting_rules = true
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
	CardDealer.only_school = -1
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
## they had picked its card. With a tier it comes at that tier, with one of
## its two forms, and at `rank` (0 for the highest).
func give(id: StringName, tier: int = 0, form: int = 0, rank: int = 1) -> void:
	var wanted: AbilityDefinition = player.ability_pool.find(id)
	if tier > 0 or rank > 1:
		TrainingBuild.set_ability(player, id, tier, form, rank)
		return
	level_up.dealer.grant(wanted)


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


## Stops every automatic ability from firing.
func silence_abilities() -> void:
	for ability in player.loadout.get_abilities():
		ability.set_physics_process(false)


## Takes every ability away, and the school cards with them.
func remove_abilities() -> void:
	for ability in player.loadout.get_abilities().duplicate():
		player.loadout.remove(ability)
	player.loadout.set_all_school_cards({})


## Adds a Crawler with so much health (TOUGH) that nothing in a test
## kills it. Returns its number in the swarm.
func spawn_tough(position: Vector3) -> int:
	horde.spawn(0, position)
	var index: int = horde.get_count() - 1
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	return index


## Adds `count` Crawlers evenly around `center`.
func spawn_ring(count: int, center: Vector3, radius: float) -> void:
	for n in count:
		var angle: float = TAU * n / count
		horde.spawn(0, center + Vector3(cos(angle), 0.0, sin(angle)) * radius)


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
