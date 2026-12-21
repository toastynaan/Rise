class_name HordeSim
extends Node3D
## The swarm. Owns every swarm enemy and runs them once per physics tick.
##
## Attach to the Horde root (scenes/horde/horde.tscn):
##
##   Horde (Node3D)                    <- this script. In group "horde".
##   ├── NavGrid (Node3D)              <- nav_grid.gd, floor heights and walls
##   ├── Renderer (MultiMeshInstance3D) <- horde_renderer.gd, draws the enemies
##   └── Spawner (Node)                <- horde_spawner.gd, keeps the count up
##
## Swarm enemies are rows in HordeAgents, not nodes. The work of a tick is
## split across helper scripts in this folder: HordeGrid, FlowField,
## HordeSeparation, HordeSteering and HordeDamage.
##
## Find the horde from any node with HordeSim.find(self). Attacks normally
## go through Hits, which also reaches bosses.

signal agent_killed(death: DeathInfo)

@export var enemy_types: Array[EnemyType] = []
@export var max_agents: int = 800
## How much flow-field rebuild work is done per tick, in cells.
@export var flow_cells_per_tick: int = 700

var agents: HordeAgents
var nav: NavGrid
## Time the last tick took, in milliseconds, smoothed for display.
var step_msec: float = 0.0
## Multiplies the health of newly spawned enemies. Set by the run director.
var health_scale: float = 1.0
## Multiplies the damage enemies deal to the player.
var damage_scale: float = 1.0
## Multiplies enemy walking speed.
var speed_scale: float = 1.0

var _grid: HordeGrid
var _flow: FlowField
var _separation: HordeSeparation
var _steering: HordeSteering
var _damage: HordeDamage
var _player: Node3D
var _player_health: HealthComponent


static func find(node: Node) -> HordeSim:
	return node.get_tree().get_first_node_in_group("horde") as HordeSim


func _ready() -> void:
	add_to_group("horde")
	nav = $NavGrid
	agents = HordeAgents.new(max_agents)
	_damage = HordeDamage.new(self)
	nav.changed.connect(_on_nav_changed)


func _physics_process(delta: float) -> void:
	if not nav.is_built:
		_start()
	nav.process_pending()

	var started: int = Time.get_ticks_usec()
	_damage.remove_dead()
	_grid.rebuild(agents)
	var player_position: Vector3 = _get_player_position()
	_flow.request(nav.cell_at(player_position))
	_flow.advance(flow_cells_per_tick)
	_separation.step(agents, _grid)
	_steering.speed_scale = speed_scale
	_steering.step(agents, _flow, _separation, player_position, delta)
	if _player_health != null and _steering.player_damage > 0.0:
		_player_health.take_damage(_steering.player_damage * damage_scale)
	var elapsed: float = float(Time.get_ticks_usec() - started) / 1000.0
	step_msec = lerpf(step_msec, elapsed, 0.1)


func is_running() -> bool:
	return _grid != null


func get_count() -> int:
	return agents.count


## Adds one enemy. Returns false when the horde is full.
func spawn(type_id: int, position: Vector3) -> bool:
	var index: int = agents.add(position, type_id, enemy_types[type_id])
	if index == -1:
		return false
	agents.healths[index] *= health_scale
	return true


func get_agent_position(index: int) -> Vector3:
	return agents.positions[index]


func get_agent_health(index: int) -> float:
	return agents.healths[index]


func is_agent_heavy(index: int) -> bool:
	return enemy_types[agents.type_ids[index]].is_heavy


## Living enemies within `radius` of `center`, flat on the ground. The
## array is reused, so read it before making another query.
func query_circle(center: Vector3, radius: float) -> PackedInt32Array:
	if not is_running():
		return PackedInt32Array()
	return _grid.query_circle(agents, center, radius)


## The living enemy nearest to `position`, or -1 if none is in range.
func find_nearest(position: Vector3, max_range: float) -> int:
	var best: int = -1
	var best_distance: float = max_range * max_range
	for i in agents.count:
		if agents.healths[i] <= 0.0:
			continue
		var distance: float = position.distance_squared_to(agents.positions[i])
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## Hits one enemy. `direction` is the flat direction the hit travels in.
func damage_agent(index: int, hit: HitInfo, direction: Vector3) -> void:
	_damage.hit(index, hit, direction)


## Hits every enemy in a circle, pushing each one away from the centre.
## Returns how many were hit.
func damage_circle(center: Vector3, radius: float, hit: HitInfo) -> int:
	var targets: PackedInt32Array = query_circle(center, radius)
	for index in targets:
		var away: Vector3 = agents.positions[index] - center
		away.y = 0.0
		if away.length_squared() < 0.0001:
			away = Vector3.FORWARD
		_damage.hit(index, hit, away.normalized())
	return targets.size()


## Drags every enemy in a circle toward its centre at up to `speed` m/s.
## Call every tick for as long as the pull should last.
func pull_circle(center: Vector3, radius: float, speed: float) -> void:
	for index in query_circle(center, radius):
		var inward: Vector3 = center - agents.positions[index]
		inward.y = 0.0
		var distance: float = inward.length()
		if distance < 0.4:
			agents.knock_x[index] = 0.0
			agents.knock_z[index] = 0.0
			continue
		var pull: float = speed * enemy_types[agents.type_ids[index]].knockback_scale
		agents.knock_x[index] = inward.x / distance * pull
		agents.knock_z[index] = inward.z / distance * pull


## True when swarm enemies standing at `position` have a path to the player.
func is_reachable(position: Vector3) -> bool:
	var cell: int = nav.cell_at(position)
	if cell == -1 or not is_running() or nav.walkable[cell] == 0:
		return false
	return _flow.distances[cell] != FlowField.UNREACHED


## The flat direction to walk from `position` to reach the player. Zero
## when there is no path. Bosses use this to find their way around walls.
func get_flow_direction(position: Vector3) -> Vector3:
	var cell: int = nav.cell_at(position)
	if cell == -1 or not is_running():
		return Vector3.ZERO
	var flat: Vector2 = _flow.direction_from(cell)
	return Vector3(flat.x, 0.0, flat.y)


func _start() -> void:
	nav.build()
	_grid = HordeGrid.new(nav, max_agents)
	_flow = FlowField.new(nav)
	_separation = HordeSeparation.new(nav, max_agents)
	_steering = HordeSteering.new(nav)
	_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player != null:
		_player_health = _player.get_node_or_null("Health") as HealthComponent


func _get_player_position() -> Vector3:
	if _player == null:
		return Vector3.ZERO
	return _player.global_position


func _on_nav_changed() -> void:
	if _flow != null:
		_flow.invalidate()
