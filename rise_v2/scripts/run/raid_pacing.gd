class_name RaidPacing
extends Node
## Decides how many enemies the floor holds, which types, and how tough
## they are, from the raid clock and the floor's plan.
##
## Add as a child of the RunDirector, named "Pacing".
##
## The numbers for the raid are in the floor's FloorPlan (Ascent.plan):
## how many enemies, how fast they arrive and how much they grow by the
## minute. Which types make up the swarm is in the FloorCast. A banner tells the player when
## the growing starts.
##
## The numbers here are for after the clock runs out. Every limit comes off,
## and every `surge_interval` seconds the swarm gets faster, tougher and
## hits harder.

@export var breach_count: int = 800
@export var breach_rate: float = 90.0
@export var surge_interval: float = 10.0
@export var surge_speed: float = 0.1
@export var surge_health: float = 0.35
@export var surge_damage: float = 0.25

var _horde: HordeSim
var _spawner: HordeSpawner
var _plan: FloorPlan
var _cast: FloorCast
var _has_announced_growth: bool = false

@onready var _run: RunDirector = get_parent() as RunDirector


func _ready() -> void:
	_plan = Ascent.plan
	_cast = FloorCast.current()
	EnemyAttacks.damage_scale = _plan.boss_damage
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
	var count_progress: float = clampf(_run.elapsed / _plan.ramp_time, 0.0, 1.0)
	var clock_progress: float = clampf(_run.elapsed / _run.floor_time, 0.0, 1.0)
	_spawner.target_count = roundi(lerpf(_plan.start_count, _plan.peak_count, pow(count_progress, _plan.ramp_curve)))
	_spawner.spawn_rate = lerpf(_plan.start_rate, _plan.peak_rate, clock_progress)
	_cast.fill_mix(_spawner.mix, _run.elapsed, _run.floor_time)
	_horde.health_scale = _plan.get_health_scale(_run.elapsed)
	_horde.damage_scale = _plan.get_damage_scale(_run.elapsed)
	_horde.speed_scale = _plan.get_speed_scale(_run.elapsed)
	if not _has_announced_growth and _run.elapsed >= _plan.growth_delay:
		_has_announced_growth = true
		GameEvents.announced.emit("THE DUNGEON STIRS  ·  ENEMIES GROW STRONGER")


func _pace_breach() -> void:
	var breach_elapsed: float = _run.collapse_time - _run.collapse_left
	var surges: float = 1.0 + floorf(breach_elapsed / surge_interval)
	_spawner.target_count = mini(breach_count, _horde.max_agents)
	_spawner.spawn_rate = breach_rate
	_cast.fill_mix(_spawner.mix, _run.floor_time, _run.floor_time)
	_horde.speed_scale = _plan.get_speed_scale(_run.floor_time) * (1.0 + surge_speed * surges)
	_horde.damage_scale = _plan.get_damage_scale(_run.floor_time) * (1.0 + surge_damage * surges)
	_horde.health_scale = _plan.get_health_scale(_run.floor_time) * (1.0 + surge_health * surges)


func _connect() -> void:
	_horde = HordeSim.find(self)
	if _horde != null:
		_spawner = _horde.get_node_or_null("Spawner") as HordeSpawner
	if _spawner != null:
		_spawner.target_count = 0
		_spawner.mix.resize(_horde.enemy_types.size())
