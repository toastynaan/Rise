class_name HordeSpawner
extends Node
## Keeps the number of living swarm enemies at a target.
##
## Add as a child of Horde, named "Spawner".
##
## New enemies appear on walkable ground in a ring around the player, far
## enough away not to pop in at their feet. On a floor, RaidPacing sets
## `target_count`, `spawn_rate` and `heavy_share` from the raid clock.

@export var target_count: int = 300
## Most enemies added per second.
@export var spawn_rate: float = 80.0
@export var min_distance: float = 22.0
@export var max_distance: float = 40.0
## Chance that a new enemy is the second type in the Horde's list (the Brute).
@export_range(0.0, 1.0) var heavy_share: float = 0.06

var _sim: HordeSim
var _allowance: float = 0.0


func _ready() -> void:
	_sim = get_parent() as HordeSim


func _physics_process(delta: float) -> void:
	if not _sim.is_running():
		return
	_allowance = minf(_allowance + spawn_rate * delta, maxf(spawn_rate, 1.0))
	while _allowance >= 1.0 and _sim.get_count() < target_count:
		_allowance -= 1.0
		_spawn_one()


func _spawn_one() -> void:
	var spot: Vector3 = find_spot()
	# No open ground this time. The spawn is just delayed.
	if spot.is_finite():
		_sim.spawn(_pick_type(), spot)


## A place on walkable ground in the ring around the player that enemies
## can walk to the player from. Vector3.INF when none was found.
func find_spot() -> Vector3:
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	var center: Vector3 = Vector3.ZERO
	if player != null:
		center = player.global_position

	for attempt in 6:
		var angle: float = randf() * TAU
		var distance: float = randf_range(min_distance, max_distance)
		var spot: Vector3 = center + Vector3(cos(angle), 0.0, sin(angle)) * distance
		# Skip walls, and sealed rooms the enemy could never leave.
		if not _sim.is_reachable(spot):
			continue
		spot.y = _sim.nav.height_at(spot)
		return spot
	return Vector3.INF


func _pick_type() -> int:
	if _sim.enemy_types.size() > 1 and randf() < heavy_share:
		return 1
	return 0
