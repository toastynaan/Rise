class_name RaidPacing
extends Node
## Decides how many enemies the floor holds and how tough they are, from
## the raid clock.
##
## Add as a child of the RunDirector, named "Pacing".
##
## During the raid:
##   Enemies alive    `start_count` rising to `peak_count` over `ramp_time`,
##                    bent by `ramp_curve`.
##   Spawn speed      `start_rate` rising to `peak_rate` enemies per second
##                    over the whole clock.
##   Brutes           none until `brute_start`, then rising to `brute_share`.
##   Enemy health     multiplied by `health_growth` every minute.
##   Enemy damage     multiplied by `damage_growth` every minute.
##   Enemy speed      multiplied by `speed_growth` every minute.
##
## The spawn speed is what a strong build is really fighting: the faster
## it kills, the more arrive. The alive count is only the ceiling.
##
## After the core breaks every limit comes off, and every `surge_interval`
## seconds the swarm gets faster, tougher and hits harder.

@export var start_count: int = 30
@export var peak_count: int = 300
## Seconds from the start of the raid to the peak count (10:00 to 3:00).
@export var ramp_time: float = 420.0
## 1 is a straight rise. Higher keeps the first minutes thin and saves
## the flood for the end.
@export var ramp_curve: float = 1.5
@export var start_rate: float = 4.0
@export var peak_rate: float = 36.0
## Seconds into the raid before Brutes appear (7:30 left).
@export var brute_start: float = 150.0
@export_range(0.0, 1.0) var brute_share: float = 0.12
## 1.22 means enemies have 22% more health each minute, about seven times
## as much by the end of the clock. A build has to keep raising its
## damage to go on killing in one hit.
@export var health_growth: float = 1.22
## 1.05 means enemies hit 5% harder each minute, about 1.6 times as hard
## by the end of the clock.
@export var damage_growth: float = 1.05
## 1.015 means enemies move 1.5% faster each minute. By the end of the clock
## Lurkers outrun a player who has put nothing into Agility.
@export var speed_growth: float = 1.015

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
	var count_progress: float = clampf(_run.elapsed / ramp_time, 0.0, 1.0)
	var clock_progress: float = clampf(_run.elapsed / _run.floor_time, 0.0, 1.0)
	_spawner.target_count = roundi(lerpf(start_count, peak_count, pow(count_progress, ramp_curve)))
	_spawner.spawn_rate = lerpf(start_rate, peak_rate, clock_progress)
	_spawner.heavy_share = brute_share * clampf((_run.elapsed - brute_start) / (_run.floor_time - brute_start), 0.0, 1.0)
	_horde.health_scale = _get_health_scale(_run.elapsed)
	_horde.damage_scale = pow(damage_growth, _run.elapsed / 60.0)
	_horde.speed_scale = pow(speed_growth, _run.elapsed / 60.0)


func _pace_breach() -> void:
	var breach_elapsed: float = _run.collapse_time - _run.collapse_left
	var surges: float = 1.0 + floorf(breach_elapsed / surge_interval)
	_spawner.target_count = mini(breach_count, _horde.max_agents)
	_spawner.spawn_rate = breach_rate
	_spawner.heavy_share = brute_share * 1.5
	_horde.speed_scale = pow(speed_growth, _run.floor_time / 60.0) * (1.0 + surge_speed * surges)
	_horde.damage_scale = pow(damage_growth, _run.floor_time / 60.0) * (1.0 + surge_damage * surges)
	_horde.health_scale = _get_health_scale(_run.floor_time) * (1.0 + surge_health * surges)


func _get_health_scale(seconds: float) -> float:
	return pow(health_growth, seconds / 60.0)


func _connect() -> void:
	_horde = HordeSim.find(self)
	if _horde != null:
		_spawner = _horde.get_node_or_null("Spawner") as HordeSpawner
	if _spawner != null:
		_spawner.target_count = 0
