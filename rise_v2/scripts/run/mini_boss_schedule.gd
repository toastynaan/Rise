class_name MiniBossSchedule
extends Node
## Sends adventurers onto the floor at set times on the raid clock.
##
## Add as a child of the RunDirector, named "MiniBosses".
##
## When the core breaks, the adventurers have what they came for: any
## still alive teleport out.

## The scene to spawn. Its root must be a BigEnemy.
@export var adventurer_scene: PackedScene
## Clock readings, in seconds left, at which one arrives.
@export var arrival_times: Array[float] = [420.0, 270.0, 120.0]
@export var arrival_text: String = "AN ADVENTURER HAS ENTERED THE FLOOR"

var _next: int = 0
var _alive: Array[BigEnemy] = []

@onready var _run: RunDirector = get_parent() as RunDirector


func _ready() -> void:
	_run.phase_changed.connect(_on_phase_changed)


func _physics_process(_delta: float) -> void:
	if _run.phase != RunDirector.Phase.RAID or _next >= arrival_times.size():
		return
	if _run.time_left <= arrival_times[_next]:
		_next += 1
		_spawn()


func _spawn() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or adventurer_scene == null:
		return
	var spawner: HordeSpawner = horde.get_node("Spawner") as HordeSpawner
	var spot: Vector3 = spawner.find_spot()
	if not spot.is_finite():
		return
	var enemy: BigEnemy = adventurer_scene.instantiate() as BigEnemy
	Level.of(self).add_child(enemy)
	enemy.global_position = spot
	enemy.reset_physics_interpolation()
	enemy.died.connect(_alive.erase)
	_alive.append(enemy)
	GameEvents.announced.emit(arrival_text)
	GameEvents.boss_awakened.emit(enemy)
	Sfx.play(&"boss_roar")


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase != RunDirector.Phase.BREACH:
		return
	for enemy in _alive:
		BlastRing.spawn(Level.of(self), enemy.global_position, 3.0)
		enemy.queue_free()
	_alive.clear()
