extends Node
## Shared helpers for headless tests.
##
## A test file extends this script and overrides _run_tests(). The harness
## loads the graybox arena, runs the tests, prints the failure count and
## quits with exit code 0 (all passed) or 1.
##
## A test of another scene also overrides _get_scene_path() and
## _get_nodes_to_remove(). See test_region.gd.
##
## Test files are started by tests/run_test.gd, which adds the test as a
## node once the game has finished starting up.
##
## Run every test file with: tests/run_all.sh
## Run only some areas with:  tests/run_all.sh movement combat
##
## The player's automatic weapons are switched off when the arena loads, so
## they do not disturb other tests. A test that needs them turns `blades`
## back on with blades.set_physics_process(true).

const ARENA_SCENE: String = "res://scenes/arenas/graybox_arena.tscn"
const GRUNT_SCENE: String = "res://scenes/enemies/grunt.tscn"
## Arena nodes that would interfere with tests. They are removed on load.
const NODES_TO_REMOVE: Array[String] = ["EnemySpawner", "RestartOnPlayerDeath", "LevelUpScreen"]
const PLAYER_ACTIONS: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right", "sprint", "dodge", "jump",
]
const DEFAULT_PITCH_DEGREES: float = -18.0

var arena: Node3D
var player: PlayerController
var walk: PlayerWalk
var dodge: PlayerDodge
var combat: PlayerCombat
var ability: PlayerAbility
var blades: OrbitingBlades
var rig: CameraRig
var arm: SpringArm3D
var camera: Camera3D

## Shortcuts, so a test can write `await physics_frame`.
var physics_frame: Signal:
	get:
		return get_tree().physics_frame
var process_frame: Signal:
	get:
		return get_tree().process_frame

var _failures: int = 0


func _ready() -> void:
	# Keep running while the level-up screen pauses the game.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main()


## Override this in each test file.
func _run_tests() -> void:
	pass


## Override to test a scene other than the graybox arena. The scene must
## have the player as a child named "Player".
func _get_scene_path() -> String:
	return ARENA_SCENE


## Override together with _get_scene_path(): the scene's nodes that would
## interfere with tests.
func _get_nodes_to_remove() -> Array[String]:
	return NODES_TO_REMOVE


func _main() -> void:
	await _load_arena()
	await _run_tests()
	release_all()
	print("\nFAILURES: ", _failures)
	if _failures > 0:
		get_tree().quit(1)
	else:
		get_tree().quit(0)


func _load_arena() -> void:
	var arena_scene: PackedScene = load(_get_scene_path())
	arena = arena_scene.instantiate() as Node3D
	for node_name in _get_nodes_to_remove():
		arena.get_node(node_name).free()
	get_tree().root.add_child.call_deferred(arena)
	await arena.ready
	player = arena.get_node("Player")
	walk = player.get_node("Walk")
	dodge = player.get_node("Dodge")
	combat = player.get_node("Combat")
	ability = player.get_node("Ability")
	blades = player.get_node("AutoWeapons/OrbitingBlades")
	# Wait until the arena has started. Nodes switch their processing on when
	# they become ready, which would undo an earlier switch-off.
	await physics_frame
	blades.set_physics_process(false)
	rig = player.get_node("CameraPivot")
	arm = rig.get_node("SpringArm3D")
	camera = arm.get_node("Camera3D")
	await frames(60)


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


## Teleports the player, points the camera, and waits for things to settle.
func place(position: Vector3, camera_yaw_degrees: float = 0.0) -> void:
	release_all()
	player.global_position = position
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	look(camera_yaw_degrees, DEFAULT_PITCH_DEGREES)
	rig.snap_to_target()
	await frames(30)


func look(yaw_degrees: float, pitch_degrees: float) -> void:
	rig.set_look_angles(deg_to_rad(yaw_degrees), deg_to_rad(pitch_degrees))


## Holds an action for a number of seconds. The action stays held afterwards;
## place() and release_all() let go of it.
func hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await frames(int(seconds * 60.0))


## Presses and releases an action, like a quick key tap. It sends real
## input events, because PlayerInput listens for events.
func tap(action: String) -> void:
	_send_action(action, true)
	await frames(1)
	_send_action(action, false)


func _send_action(action: String, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


## Adds a Grunt to the arena. With thinking = false its AI does not run, so
## it stands still like a training dummy. It can still be hit and killed.
func spawn_grunt(position: Vector3, thinking: bool = true) -> EnemyBody:
	return await spawn_enemy(GRUNT_SCENE, position, thinking)


## Adds any enemy scene to the arena. See spawn_grunt() for `thinking`.
func spawn_enemy(scene_path: String, position: Vector3, thinking: bool = true) -> EnemyBody:
	var enemy_scene: PackedScene = load(scene_path)
	var enemy: EnemyBody = enemy_scene.instantiate() as EnemyBody
	enemy.position = position
	arena.add_child(enemy)
	if not thinking:
		enemy.get_node("AI").set_physics_process(false)
	await frames(10)
	return enemy


## Requests a sword attack and waits until that attack is over.
func attack_and_wait() -> void:
	combat.request_attack()
	while not combat.is_attacking():
		await physics_frame
	while combat.is_attacking():
		await physics_frame
