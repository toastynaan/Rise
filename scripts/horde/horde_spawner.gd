class_name HordeSpawner
extends Node
## Keeps the number of living swarm enemies at a target.
##
## Add as a child of Horde, named "Spawner".
##
## New enemies appear on walkable ground in a ring around the player, far
## enough away not to pop in at their feet. On a floor, RaidPacing sets
## `target_count`, `spawn_rate` and `mix` from the raid clock.

## How many random spots find_spot() tries before it gives up.
const _ATTEMPTS: int = 8

@export var target_count: int = 300
## Most enemies added per second.
@export var spawn_rate: float = 80.0
@export var min_distance: float = 22.0
@export var max_distance: float = 40.0
## Chance that a new enemy is the second type in the Horde's list (the
## Brute). Only used while `mix` is empty, as in the sandbox arena.
@export_range(0.0, 1.0) var heavy_share: float = 0.06

## Each type's share of new enemies, by type id. Shares are weights and
## need not add up to 1. Filled by RaidPacing from the floor's plan.
var mix: PackedFloat32Array = PackedFloat32Array()

var _sim: HordeSim
var _allowance: float = 0.0


func _ready() -> void:
	_sim = get_parent() as HordeSim


func _physics_process(delta: float) -> void:
	if not _sim.is_running():
		return
	_allowance = minf(_allowance + spawn_rate * delta, maxf(spawn_rate, 1.0))
	while _allowance >= 1.0 and _sim.get_count() + _sim.status.rift.held_count < target_count:
		_allowance -= 1.0
		_spawn_one()


## Sends `count` more enemies at once, on top of the target.
func send_extra(count: int) -> void:
	for n in count:
		_spawn_one()


func _spawn_one() -> void:
	var spot: Vector3 = find_spot()
	# No open ground this time. The spawn is just delayed.
	if spot.is_finite():
		_sim.spawn(pick_type(), spot)


## A place on walkable ground in the ring around the player that enemies
## can walk to the player from. It looks for a spot with a wall between it
## and the player first. Vector3.INF when none was found.
##
## Give `toward` to look only on one side of the player: the spot is then
## within `spread` radians of that direction.
func find_spot(toward: Vector3 = Vector3.ZERO, spread: float = PI) -> Vector3:
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	var center: Vector3 = Vector3.ZERO
	if player != null:
		center = player.global_position
	var middle_angle: float = 0.0
	if toward.length_squared() > 0.0001:
		middle_angle = atan2(toward.z, toward.x)

	# A spot behind a wall is best. A spot in the open is kept as a second
	# choice, for a room too large to have a hidden one.
	var in_the_open: Vector3 = Vector3.INF
	for attempt in _ATTEMPTS:
		var angle: float = middle_angle + randf_range(-spread, spread)
		var distance: float = randf_range(min_distance, max_distance)
		var spot: Vector3 = center + Vector3(cos(angle), 0.0, sin(angle)) * distance
		# Skip walls, and sealed rooms the enemy could never leave.
		if not _sim.is_reachable(spot):
			continue
		spot.y = _sim.nav.height_at(spot)
		if not _sim.nav.has_clear_line(center, spot):
			return spot
		in_the_open = spot
	return in_the_open


## A type of enemy, by the shares in `mix`.
func pick_type() -> int:
	if mix.is_empty():
		if _sim.enemy_types.size() > 1 and randf() < heavy_share:
			return 1
		return 0
	var total: float = 0.0
	for share in mix:
		total += share
	var roll: float = randf() * total
	for type_id in mix.size():
		roll -= mix[type_id]
		if roll < 0.0:
			return type_id
	return 0
