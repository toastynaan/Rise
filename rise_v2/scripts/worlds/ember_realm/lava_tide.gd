class_name LavaTide
extends Node
## The clock of the lava. Every so often all the lava of the world rises for a
## few seconds and floods the marked low ground, see SurgeBasin. The ground
## shakes and the basins show how high it will stand before it comes.
##
## All basins flood together, so that the player learns one rhythm and can lead
## the swarm into the nearest one in time. When the floor collapses the tide
## comes much more often.
##
## One in the level, added by EmberRealm as "LavaTide".

const _WARNING: float = 3.6
const _HOLD: float = 5.0
const _EBB: float = 1.2
## The rivers swell by this much.
const _RIVER_RISE: float = 0.30
const _CALM_SHINE: float = 0.72
const _HIGH_SHINE: float = 1.25
## The first times it is said out loud as well.
const _TELLS: int = 2

@export var first_at: float = 28.0
@export var interval: float = 30.0
@export var breach_interval: float = 14.0

var is_high: bool = false
var tides: int = 0

var _wait: float = 0.0
var _run: RunDirector
var _hazard: WorldHazard
var _tween: Tween


func _ready() -> void:
	_wait = first_at
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if _run == null or _tween != null or not (_run.phase == RunDirector.Phase.RAID or _run.phase == RunDirector.Phase.BREACH):
		return
	_wait -= delta
	if _run.phase == RunDirector.Phase.BREACH:
		_wait = minf(_wait, breach_interval)
	if _wait <= 0.0:
		start()


## The whole tide: warning, flood, ebb.
func start() -> void:
	tides += 1
	if tides <= _TELLS:
		GameEvents.announced.emit("THE LAVA RISES")
	Sfx.play(&"breach", -11.0)
	GameEvents.camera_shake_requested.emit(0.35)
	for basin in _get_basins():
		basin.warn(_WARNING)
	_tween = create_tween()
	_tween.tween_method(_set_river, 0.0, 1.0, _WARNING)
	_tween.tween_callback(_flood)
	_tween.tween_interval(_HOLD)
	_tween.tween_callback(_ebb)
	_tween.tween_method(_set_river, 1.0, 0.0, _EBB)
	_tween.tween_callback(_finish)


func _flood() -> void:
	is_high = true
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"blast", -9.0)
	for basin in _get_basins():
		basin.flood()


func _ebb() -> void:
	is_high = false
	for basin in _get_basins():
		basin.ebb(_EBB)


func _finish() -> void:
	_tween = null
	_wait = interval


func _set_river(share: float) -> void:
	if _hazard == null:
		return
	_hazard.surface = EmberLook.LAVA_LEVEL + _RIVER_RISE * share
	_hazard.material.set_shader_parameter("shine", lerpf(_CALM_SHINE, _HIGH_SHINE, share))


func _get_basins() -> Array[SurgeBasin]:
	var result: Array[SurgeBasin] = []
	for node in get_tree().get_nodes_in_group(SurgeBasin.GROUP):
		result.append(node as SurgeBasin)
	return result


func _connect() -> void:
	_run = RunDirector.find(self)
	_hazard = Level.of(self).get_node_or_null("Hazard") as WorldHazard
