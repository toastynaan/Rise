class_name WaveSpawner
extends Node3D
## Plays a list of enemy waves, one after the other.
##
## Add to a level and fill `waves`. Add Marker3D children where enemies
## should appear. Enemies are shared out over the markers in turn.
##
## Nothing happens until start() is called. A wave ends when every enemy in
## it is dead. The next wave starts rest_time seconds later. After the last
## wave, all_waves_cleared is sent.

signal wave_started(wave_number: int, wave_count: int)
signal all_waves_cleared

@export var waves: Array[WaveDefinition] = []
## Seconds between the end of one wave and the start of the next.
@export var rest_time: float = 3.0
## Enemies appear within this distance of their marker, in meters, so two
## enemies at one marker do not start inside each other.
@export var scatter: float = 1.5

var _wave_index: int = -1
var _enemies_alive: int = 0
var _next_marker: int = 0
var _markers: Array[Marker3D] = []


func _ready() -> void:
	for child: Node in get_children():
		if child is Marker3D:
			_markers.append(child as Marker3D)


func has_started() -> bool:
	return _wave_index >= 0


func is_cleared() -> bool:
	return _wave_index >= waves.size()


func get_enemies_alive() -> int:
	return _enemies_alive


## Starts the first wave. Calling it again does nothing.
func start() -> void:
	if not has_started():
		_start_next_wave()


func _start_next_wave() -> void:
	_wave_index += 1
	if is_cleared():
		all_waves_cleared.emit()
		return

	var wave: WaveDefinition = waves[_wave_index]
	for group: WaveGroup in wave.groups:
		for i in group.count:
			_spawn(group.enemy_scene)
	wave_started.emit(_wave_index + 1, waves.size())


func _spawn(enemy_scene: PackedScene) -> void:
	var marker: Marker3D = _markers[_next_marker]
	_next_marker = (_next_marker + 1) % _markers.size()

	var enemy: EnemyBody = enemy_scene.instantiate() as EnemyBody
	var offset: Vector3 = Vector3(randf_range(-scatter, scatter), 0.0, randf_range(-scatter, scatter))
	enemy.position = marker.position + offset
	add_child(enemy)

	_enemies_alive += 1
	enemy.get_health().died.connect(_on_enemy_died)
	# Wave enemies know where the player is from the start.
	enemy.get_ai().alert()


func _on_enemy_died() -> void:
	_enemies_alive -= 1
	if _enemies_alive > 0:
		return

	# `false` makes the timer wait while the game is paused.
	await get_tree().create_timer(rest_time, false).timeout
	_start_next_wave()
