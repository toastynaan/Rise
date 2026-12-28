class_name RunDirector
extends Node
## Runs one floor from start to finish: the phases, the raid clock, the
## objective, and how the floor ends: with the way down to the next floor,
## or with the end of the run.
##
## Which floor this is, and the build carried into it, come from Ascent.
##
## Add to a floor scene as a Node named "Run". In group "run". Its
## children do the work that depends on the clock:
##
##   Run (Node)                  <- this script
##   ├── Pacing (Node)           <- raid_pacing.gd, how many enemies and how tough
##   ├── Parties (Node)          <- adventurer_parties.gd, who else is on their way
##   ├── LurkerPacks (Node)      <- pack_spawns.gd, fast packs from behind
##   └── Elites (Node)           <- pack_spawns.gd, the Volatile elites
##
## The forest's schedule is written in tools/forest_run.gd. The old stone
## floor has "MiniBosses" (mini_boss_schedule.gd) in place of "Parties", and
## its schedule is in tools/floor_01_run.gd.
##
## Phases:
##   CORE_ROOM  Nothing spawns. Ends when the player takes a power from
##              the core (CoreAltar calls start_raid). Every floor starts
##              here.
##   RAID       The clock counts down from `floor_time`.
##   BREACH     The clock hit zero. The floor collapses in `collapse_time`
##              seconds. The way down stays open until then.
##   ENDED      The floor is over: the run ended (see Outcome), or the
##              player is on the way down to the next floor.

signal phase_changed(phase: Phase)
signal run_ended(outcome: Outcome)

enum Phase { CORE_ROOM, RAID, BREACH, ENDED }
enum Outcome { ESCAPED, KILLED, CORE_BROKEN }

const GROUP: String = "run"
const GUARDIAN_GROUP: String = "guardian"

## Seconds on the raid clock.
@export var floor_time: float = 600.0
## Seconds between the end of the clock and the end of the floor.
@export var collapse_time: float = 60.0

var phase: Phase = Phase.CORE_ROOM
var time_left: float = 0.0
var collapse_left: float = 0.0
## Seconds since the raid began.
var elapsed: float = 0.0
var kills: int = 0

var _guardian: BigEnemy
var _guardian_is_dead: bool = false
var _guardian_is_awake: bool = false
var _player: PlayerController


static func find(node: Node) -> RunDirector:
	return node.get_tree().get_first_node_in_group(GROUP) as RunDirector


func _ready() -> void:
	add_to_group(GROUP)
	time_left = floor_time
	collapse_left = collapse_time
	GameEvents.player_died.connect(_on_player_died)
	GameEvents.boss_awakened.connect(_on_boss_awakened)
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	match phase:
		Phase.RAID:
			elapsed += delta
			time_left -= delta
			if time_left <= 0.0:
				_begin_breach()
		Phase.BREACH:
			elapsed += delta
			collapse_left -= delta
			if collapse_left <= 0.0:
				_end(Outcome.CORE_BROKEN)
				_player.health.kill()


## Called by the CoreAltar once the player has taken their first power.
func start_raid() -> void:
	if phase == Phase.CORE_ROOM:
		_set_phase(Phase.RAID)


## True once the floor guardian is dead and the way down is open.
func is_exit_open() -> bool:
	return _guardian_is_dead


## Called by the ExitSeal when the player steps onto the open way down.
## On the last floor that takes the dungeon core and wins the run. On any
## other it leads to
## the next floor.
func escape() -> void:
	if phase != Phase.RAID and phase != Phase.BREACH:
		return
	if Ascent.is_last_floor():
		_end(Outcome.ESCAPED)
	else:
		_set_phase(Phase.ENDED)
		Sfx.play(&"level_up")
		Ascent.climb(_player, self)


func get_objective_text() -> String:
	if phase == Phase.CORE_ROOM:
		return "Take a power"
	var text: String = "Find the one who holds the seal. The way down is behind them."
	if _guardian != null:
		text = "Find %s. The way down is behind them." % _guardian.display_name
	if _guardian_is_dead and Ascent.is_last_floor():
		text = "The dungeon core is open. Take it."
	elif _guardian_is_dead:
		text = "The way down is open. Go deeper."
	elif _guardian_is_awake:
		text = "Kill %s" % _guardian.display_name
	if phase == Phase.BREACH:
		return "THE FLOOR IS COLLAPSING  ·  " + text
	return text


func _begin_breach() -> void:
	time_left = 0.0
	_set_phase(Phase.BREACH)
	GameEvents.announced.emit("THE FLOOR IS COLLAPSING")
	GameEvents.camera_shake_requested.emit(1.0)
	Sfx.play(&"breach")


func _end(outcome: Outcome) -> void:
	if phase == Phase.ENDED:
		return
	_set_phase(Phase.ENDED)
	run_ended.emit(outcome)


func _set_phase(new_phase: Phase) -> void:
	phase = new_phase
	phase_changed.emit(new_phase)


func _connect() -> void:
	_player = PlayerController.find(self)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.agent_killed.connect(_on_agent_killed)
	_guardian = _place_guardian()
	if _guardian != null:
		_guardian.died.connect(_on_guardian_died)
		_guardian.health.set_max_health(_guardian.health.max_health * Ascent.plan.boss_health)
		_guardian.health.heal(_guardian.health.max_health)
	if Ascent.has_carried():
		_arrive()


## The boss of this floor, from its FloorCast. It always takes the place of the
## one that stands in the level, even of the same kind: a built level saves the
## old boss's name and size with it.
func _place_guardian() -> BigEnemy:
	var placed: BigEnemy = get_tree().get_first_node_in_group(GUARDIAN_GROUP) as BigEnemy
	var wanted: PackedScene = FloorCast.current().guardian
	if placed == null or wanted == null:
		return placed
	var boss: BigEnemy = wanted.instantiate() as BigEnemy
	var usual_name: StringName = placed.name
	placed.name = &"Placed"
	placed.remove_from_group(GUARDIAN_GROUP)
	boss.name = usual_name
	placed.add_sibling(boss)
	boss.global_transform = placed.global_transform
	placed.queue_free()
	return boss


## The player has come down from the floor above. Hands their build back.
func _arrive() -> void:
	# One tick, so that every part of the new Player has finished starting.
	await get_tree().physics_frame
	Ascent.restore(_player)
	GameEvents.announced.emit("FLOOR %d  ·  %s" % [Ascent.depth, Ascent.plan.display_name.to_upper()])


func _on_agent_killed(_death: DeathInfo) -> void:
	kills += 1


func _on_boss_awakened(enemy: BigEnemy) -> void:
	if enemy == _guardian:
		_guardian_is_awake = true


func _on_guardian_died(_enemy: BigEnemy) -> void:
	_guardian_is_dead = true
	GameEvents.announced.emit("THE SEAL IS BROKEN")


func _on_player_died() -> void:
	_end(Outcome.KILLED)
