class_name PracticeTargets
extends Node
## What there is to hit in the practice yard, and how hard it is being hit.
##
## Add to the yard as a Node named "Targets". The keys are in PracticeYard. It
## expects a HordeSim, whose spawner it runs.
##
## Standing enemies are a YardCrowd: each one that falls is back after a second
## or two, on the same spot.

signal changed

enum Kind { STANDING, WALKING, HORDE, STRONG, NOBODY }

const NAMES: Array[String] = ["Standing", "Walking", "Horde", "One strong", "Nobody"]
const _CROWDS: Dictionary = {Kind.WALKING: 25, Kind.HORDE: 150}
const _STRONG: PackedScene = preload("res://scenes/enemies/knight.tscn")
const _STRONG_AWAY: float = 9.0
const _STRONG_WAIT: float = 2.0
## The health of an enemy that never dies.
const _TOUGH: float = 1000000.0
## The damage shown is that of the last few seconds.
const _WINDOW: float = 5.0

## Where the standing enemies are, and where they look.
@export var spots: PackedVector3Array = PackedVector3Array()
@export var looks_at: Vector3 = Vector3.ZERO

var kind: Kind = Kind.STANDING
var never_die: bool = false
## Enemies that have fallen since the move or the targets changed.
var kills: int = 0

var _player: PlayerController
var _horde: HordeSim
var _crowd: YardCrowd
var _strong: BigEnemy
var _strong_wait: float = 0.0
## The total damage at each tick of the window. The oldest is replaced.
var _totals: PackedFloat64Array = PackedFloat64Array()
var _ticks: int = 0


func _ready() -> void:
	_totals.resize(roundi(_WINDOW * Engine.physics_ticks_per_second))
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if _horde == null or not _horde.is_running():
		return
	_totals[_ticks % _totals.size()] = _player.damage_log.get_total()
	_ticks += 1
	if never_die:
		_toughen()
	if kind == Kind.STRONG:
		_keep_strong(delta)


## Takes away who is there, and puts others in their place.
func put(wanted: Kind) -> void:
	kind = wanted
	_clear()
	_horde.get_node("Spawner").target_count = _CROWDS.get(kind, 0)
	if kind == Kind.STANDING:
		_add_crowd()
	_strong_wait = 0.0
	count_again()
	changed.emit()


func toggle_never_die() -> void:
	never_die = not never_die
	put(kind)


## Starts the numbers from nothing, for another move.
func count_again() -> void:
	kills = 0
	_ticks = 0


## Damage a second over the last few seconds.
func get_damage_rate() -> float:
	var held: int = mini(_ticks, _totals.size())
	if held < 2:
		return 0.0
	var newest: float = _totals[(_ticks - 1) % _totals.size()]
	var oldest: float = _totals[(_ticks - held) % _totals.size()]
	return (newest - oldest) * Engine.physics_ticks_per_second / (held - 1)


func _connect() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)
	_horde.agent_killed.connect(func(_death: DeathInfo) -> void: kills += 1)
	put(kind)


func _clear() -> void:
	if _crowd != null:
		_crowd.free()
		_crowd = null
	if is_instance_valid(_strong):
		_strong.queue_free()
	_strong = null
	if not _horde.is_running():
		return
	for index in _horde.get_count():
		_horde.take_out(index)


func _add_crowd() -> void:
	_crowd = YardCrowd.new()
	_crowd.spots = spots
	_crowd.looks_at = looks_at
	_crowd.least_wait = 1.0
	_crowd.most_wait = 2.0
	add_child(_crowd)


func _toughen() -> void:
	var agents: HordeAgents = _horde.agents
	for index in agents.count:
		if agents.healths[index] > 0.0:
			agents.healths[index] = _TOUGH
			agents.max_healths[index] = _TOUGH
	if is_instance_valid(_strong) and not _strong.health.is_dead():
		_strong.health.set_ratio(1.0)


## A new one comes a moment after the last has fallen.
func _keep_strong(delta: float) -> void:
	if is_instance_valid(_strong) and not _strong.health.is_dead():
		return
	_strong_wait -= delta
	if _strong_wait > 0.0:
		return
	_strong_wait = _STRONG_WAIT
	_strong = _STRONG.instantiate() as BigEnemy
	Level.of(self).add_child(_strong)
	_strong.global_position = _horde.nav.ground.put(_player.global_position + SkillAim.get_flat_direction(_player) * _STRONG_AWAY)
	_strong.died.connect(func(_enemy: BigEnemy) -> void: kills += 1)
