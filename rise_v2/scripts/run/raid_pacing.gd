class_name RaidPacing
extends Node
## Decides how many enemies the floor holds and how tough they are, from
## the raid clock.
##
## Add as a child of the RunDirector, named "Pacing".
##
## During the raid:
##   Enemies alive    `start_count` rising to `peak_count` over `ramp_time`.
##   Spawn speed      `start_rate` rising to `peak_rate` enemies per second.
##   Brutes           none until `brute_start`, then rising to `brute_share`.
##   Enemy health     +`health_per_minute` each minute.
##
## After the core breaks every limit comes off, and every `surge_interval`
## seconds the swarm gets faster, tougher and hits harder.

@export var start_count: int = 15
@export var peak_count: int = 300
## Seconds from the start of the raid to the peak (10:00 down to 3:00).
@export var ramp_time: float = 420.0
@export var start_rate: float = 2.5
@export var peak_rate: float = 22.0
## Seconds into the raid before Brutes appear (7:30 left).
@export var brute_start: float = 150.0
@export_range(0.0, 1.0) var brute_share: float = 0.08
@export var health_per_minute: float = 0.08

@export_group("Core breach")
@export var breach_count: int = 800
@export var breach_rate: float = 90.0
@export var surge_interval: float = 10.0
@export var surge_speed: float = 0.1
@export var surge_health: float = 0.35
@export var surge_damage: float = 0.25

var _horde: HordeSim
var _spawner: HordeSpawner

@onready var _run: RunDirector = get_parent() as RunDirector


func _ready() -> void:
	_connect.call_deferred()


func _physics_process(_delta: float) -> void:
	if _spawner == null:
		return
	match _run.phase:
		RunDirector.Phase.RAID:
			_pace_raid()
		RunDirector.Phase.BREACH:
			_pace_breach()
		_:
			_spawner.target_count = 0


func _pace_raid() -> void:
	var progress: float = clampf(_run.elapsed / ramp_time, 0.0, 1.0)
	# Squaring keeps the first minutes thin and saves the flood for the end.
	_spawner.target_count = roundi(lerpf(start_count, peak_count, progress * progress))
	_spawner.spawn_rate = lerpf(start_rate, peak_rate, progress)
	_spawner.heavy_share = brute_share * clampf((_run.elapsed - brute_start) / (ramp_time - brute_start), 0.0, 1.0)
	_horde.health_scale = 1.0 + health_per_minute * _run.elapsed / 60.0


func _pace_breach() -> void:
	var breach_elapsed: float = _run.collapse_time - _run.collapse_left
	var surges: float = 1.0 + floorf(breach_elapsed / surge_interval)
	_spawner.target_count = mini(breach_count, _horde.max_agents)
	_spawner.spawn_rate = breach_rate
	_spawner.heavy_share = brute_share * 1.5
	_horde.speed_scale = 1.0 + surge_speed * surges
	_horde.damage_scale = 1.0 + surge_damage * surges
	_horde.health_scale = 1.0 + health_per_minute * _run.floor_time / 60.0 + surge_health * surges


func _connect() -> void:
	_horde = HordeSim.find(self)
	if _horde != null:
		_spawner = _horde.get_node_or_null("Spawner") as HordeSpawner
	if _spawner != null:
		_spawner.target_count = 0
