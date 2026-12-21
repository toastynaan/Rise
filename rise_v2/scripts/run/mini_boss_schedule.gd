class_name MiniBossSchedule
extends Node
## Sends adventurers onto the floor at set times on the raid clock.
##
## Add as a child of the RunDirector, named "MiniBosses".
##
## Each arrival is an AdventurerWave: one adventurer or a party. When the
## last one of a wave dies, it leaves a chest where it fell. Their health
## also grows with the floor (FloorPlan.boss_health).
##
## When the core breaks, the adventurers have what they came for: any
## still alive teleport out.

## The arrivals, earliest first.
@export var waves: Array[AdventurerWave] = []
## How far apart the members of a party arrive, in meters.
@export var party_spacing: float = 4.0

var _next: int = 0
var _alive: Array[BigEnemy] = []
## How many of each wave are still alive.
var _wave_left: Array[int] = []

@onready var _run: RunDirector = get_parent() as RunDirector


func _ready() -> void:
	_run.phase_changed.connect(_on_phase_changed)
	_wave_left.resize(waves.size())


func _physics_process(_delta: float) -> void:
	if _run.phase != RunDirector.Phase.RAID or _next >= waves.size():
		return
	# A wave that finds no open ground tries again on the next tick.
	if _run.time_left <= waves[_next].time_left and _spawn_wave(_next):
		_next += 1


## Returns false if the wave could not be placed.
func _spawn_wave(index: int) -> bool:
	var wave: AdventurerWave = waves[index]
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or wave.scenes.is_empty():
		return true
	var spot: Vector3 = horde.find_spot()
	if not spot.is_finite():
		return false
	for n in wave.scenes.size():
		var angle: float = TAU * n / wave.scenes.size()
		var place: Vector3 = spot + Vector3(cos(angle), 0.0, sin(angle)) * party_spacing * minf(n, 1.0)
		if not horde.is_reachable(place):
			place = spot
		_spawn(wave.scenes[n], place, wave.health_scale, index)
	GameEvents.announced.emit(wave.text)
	Sfx.play(&"boss_roar")
	return true


func _spawn(scene: PackedScene, place: Vector3, health_scale: float, wave_index: int) -> void:
	var enemy: BigEnemy = scene.instantiate() as BigEnemy
	Level.of(self).add_child(enemy)
	enemy.global_position = place
	enemy.reset_physics_interpolation()
	enemy.health.set_max_health(enemy.health.max_health * health_scale * Ascent.plan.boss_health)
	enemy.health.heal(enemy.health.max_health)
	enemy.died.connect(_on_died.bind(wave_index))
	_alive.append(enemy)
	_wave_left[wave_index] += 1
	GameEvents.boss_awakened.emit(enemy)


func _on_died(enemy: BigEnemy, wave_index: int) -> void:
	_alive.erase(enemy)
	_wave_left[wave_index] -= 1
	if _wave_left[wave_index] == 0:
		Chest.spawn(Level.of(self), enemy.global_position, CardRarity.Tier.RARE)


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase != RunDirector.Phase.BREACH:
		return
	for enemy in _alive:
		BlastRing.spawn(Level.of(self), enemy.global_position, 3.0)
		enemy.queue_free()
	_alive.clear()
