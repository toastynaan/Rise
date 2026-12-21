class_name RunManager
extends Node
## Runs one play-through of a region, from arrival to the boss.
##
## Add one to a region scene and set the four nodes below. The order of a
## run:
##
##   EXPLORING -> the player walks into arena_trigger
##   WAVES     -> wave_spawner plays its waves. When all are cleared,
##                boss_gate opens.
##   BOSS      -> starts when the boss notices the player.
##   VICTORY   -> the boss died.
##   DEFEAT    -> the player died, in any state.
##
## The HUD listens to objective_changed and boss_fight_started. The run end
## screen listens to run_ended. Other scripts find this node with
## RunManager.find_in().

signal objective_changed(text: String)
signal boss_fight_started
signal run_ended(victory: bool)

enum State { EXPLORING, WAVES, BOSS, VICTORY, DEFEAT }

const GROUP: StringName = &"run_manager"

@export var arena_trigger: PlayerTrigger
@export var wave_spawner: WaveSpawner
@export var boss_gate: Gate
@export var boss: EnemyBody
## Shown in the objective text and on the boss health bar.
@export var boss_name: String = "Warden of the Wilds"

var _state: State = State.EXPLORING
var _objective: String = ""
var _elapsed_time: float = 0.0
var _kills: int = 0


## Returns the RunManager of the running scene, or null if it has none.
static func find_in(tree: SceneTree) -> RunManager:
	return tree.get_first_node_in_group(GROUP) as RunManager


func _ready() -> void:
	add_to_group(GROUP)
	arena_trigger.player_entered.connect(_on_arena_entered)
	wave_spawner.wave_started.connect(_on_wave_started)
	wave_spawner.all_waves_cleared.connect(_on_all_waves_cleared)
	boss.get_ai().state_changed.connect(_on_boss_state_changed)
	boss.get_health().died.connect(_on_boss_died)
	GameEvents.enemy_died.connect(_on_enemy_died)

	var player_health: HealthComponent = PlayerParts.find_health(get_tree())
	if player_health != null:
		player_health.died.connect(_on_player_died)
	_set_objective("Follow the path north to the ruined village.")


func _process(delta: float) -> void:
	if not is_over():
		_elapsed_time += delta


func get_state() -> State:
	return _state


func is_over() -> bool:
	return _state == State.VICTORY or _state == State.DEFEAT


func get_objective() -> String:
	return _objective


## Seconds played so far. Stops counting when the run ends.
func get_elapsed_time() -> float:
	return _elapsed_time


func get_kills() -> int:
	return _kills


func _set_objective(text: String) -> void:
	_objective = text
	objective_changed.emit(text)


func _on_arena_entered() -> void:
	if _state != State.EXPLORING:
		return
	_state = State.WAVES
	wave_spawner.start()


func _on_wave_started(wave_number: int, wave_count: int) -> void:
	_set_objective("Survive the ambush. Wave %d of %d." % [wave_number, wave_count])


func _on_all_waves_cleared() -> void:
	boss_gate.open()
	_set_objective("The north gate is open. Find the %s." % boss_name)


func _on_boss_state_changed(new_state: MeleeEnemyAI.State) -> void:
	if is_over() or _state == State.BOSS or new_state != MeleeEnemyAI.State.CHASE:
		return
	_state = State.BOSS
	_set_objective("Defeat the %s." % boss_name)
	boss_fight_started.emit()


func _on_boss_died() -> void:
	_end_run(State.VICTORY)


func _on_player_died() -> void:
	_end_run(State.DEFEAT)


func _on_enemy_died(_enemy: Node3D) -> void:
	_kills += 1


func _end_run(final_state: State) -> void:
	if is_over():
		return
	_state = final_state
	_set_objective("")
	run_ended.emit(final_state == State.VICTORY)
