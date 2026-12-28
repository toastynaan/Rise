class_name HordeSim
extends Node3D
## The swarm. Owns every swarm enemy and runs them once per physics tick.
##
## Attach to the Horde root (scenes/horde/horde.tscn):
##
##   Horde (Node3D)                    <- this script. In group "horde".
##   ├── NavGrid (Node3D)              <- nav_grid.gd, floor heights and walls
##   ├── Renderer (MultiMeshInstance3D) <- horde_renderer.gd, draws the enemies
##   ├── Spawner (Node)                <- horde_spawner.gd, keeps the count up
##   └── DeathBlasts (Node)            <- death_blasts.gd, enemies that explode
##
## Swarm enemies are rows in HordeAgents, not nodes. The work of a tick is
## split across helper scripts in this folder: HordeGrid, FlowField,
## HordeSeparation, HordeSteering, HordeDamage, HordeStatus and
## HordeBodies.
##
## Find the horde from any node with HordeSim.find(self). Attacks normally
## go through Hits, which also reaches bosses.

signal agent_killed(death: DeathInfo)

## How close to a decoy the player is still hurt by blows aimed at it.
const _DECOY_REACH: float = 1.0

## The enemy types this swarm can hold. See EnemyRoster.
@export var roster: EnemyRoster
@export var max_agents: int = 800
## How much flow-field rebuild work is done per tick, in cells.
@export var flow_cells_per_tick: int = 700
## How many steps from the player the shared path map reaches. 0 covers the
## whole level. A large level needs a limit. See FlowField.
@export var flow_reach: int = 0
## Enemies further from the player than this, in meters, are brought back
## ahead of them. 0 never does. See HordeStragglers.
@export var straggler_range: float = 0.0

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
var _stragglers: HordeStragglers
var _separation: HordeSeparation
var _steering: HordeSteering
var _damage: HordeDamage
## Status effects on the swarm: burning, frozen and the rest.
var status: HordeStatus
## What happens to living bodies: limbs lost, thrown, held, on the floor.
var bodies: HordeBodies
## The wounds of the Blood school, on the swarm and on bosses.
var wounds: Wounds
## Enemies that cannot find the player for a moment.
var lost: LostEnemies
## Blows with a wind-up, whose turn it is to strike, and blows that miss.
var strikes: HordeStrikes
## Leaps, throws, spells and whatever else some types do. And their shields.
var tricks: HordeTricks
var shields: HordeShields
## What the swarm says.
var voices: HordeVoices
## How fast time passes for the swarm. 1 is normal.
var tempo: float = 1.0
## Solid bodies the swarm walks around: the player's summons.
var blockers: HordeBlockers = HordeBlockers.new()
## Extra damage by where an enemy stands and how hurt it is.
var hit_bonus: HitBonus = HitBonus.new()
var _player: Node3D
var _spawner: HordeSpawner
var _player_health: HealthComponent

## The types in the roster, by type id.
var enemy_types: Array[EnemyType]:
	get:
		return roster.types


static func find(node: Node) -> HordeSim:
	return node.get_tree().get_first_node_in_group("horde") as HordeSim


func _ready() -> void:
	add_to_group("horde")
	nav = $NavGrid
	_spawner = $Spawner
	agents = HordeAgents.new(max_agents)
	_damage = HordeDamage.new(self)
	status = HordeStatus.new(self)
	wounds = Wounds.new(self)
	bodies = HordeBodies.new(self)
	lost = LostEnemies.new(self)
	strikes = HordeStrikes.new(self)
	tricks = HordeTricks.new(self)
	shields = HordeShields.new(self)
	_stragglers = HordeStragglers.new(self)
	voices = HordeVoices.new()
	voices.name = "Voices"
	add_child(voices)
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
	status.step(delta)
	wounds.step()
	lost.step(delta)
	bodies.step(delta * tempo)
	_stragglers.step(player_position, delta)
	strikes.hold()
	tricks.step(player_position, delta * tempo)
	_separation.step(agents, _grid)
	blockers.step(agents, _grid, nav, _separation, player_position)
	_steering.speed_scale = speed_scale
	_steering.step(agents, _flow, _separation, player_position, delta * tempo)
	bodies.settle(_steering)
	status.rift.settle(delta)
	if _player_health != null and _steering.player_damage > 0.0 and _is_decoy_near(player_position):
		strikes.last_striker = null
		_player_health.take_damage(_steering.player_damage * damage_scale)
	strikes.step(_steering, player_position, delta * tempo)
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
	agents.max_healths[index] = agents.healths[index]
	agents.shields[index] *= health_scale
	return true


func get_agent_position(index: int) -> Vector3:
	return agents.positions[index]


func get_agent_health(index: int) -> float:
	return agents.healths[index]


func is_agent_heavy(index: int) -> bool:
	return enemy_types[agents.type_ids[index]].is_heavy


## The shape of its body, for effects that copy it.
func get_body(index: int) -> BodyKind:
	return BodyKind.of(enemy_types[agents.type_ids[index]])


## Living enemies within `radius` of `center`, flat on the ground.
##
## The result is the caller's own copy. Hitting an enemy from the list can
## start another query (a kill can spray the enemies behind it), and that
## must not change the list being walked.
func query_circle(center: Vector3, radius: float) -> PackedInt32Array:
	if not is_running():
		return PackedInt32Array()
	return _grid.query_circle(agents, center, radius).duplicate()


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


## Open ground out of the player's sight that an enemy can walk to them
## from. Vector3.INF when none was found. See HordeSpawner.find_spot().
func find_spot(toward: Vector3 = Vector3.ZERO, spread: float = PI) -> Vector3:
	return _spawner.find_spot(toward, spread)


## Makes one enemy walk toward `place` for some ticks, whatever the player
## does. Adventurers draw the swarm to themselves with it.
func lure(index: int, place: Vector3, ticks: int) -> void:
	var way: Vector3 = (place - agents.positions[index]).slide(Vector3.UP).normalized()
	agents.flow_x[index] = way.x
	agents.flow_z[index] = way.z
	agents.lured_ends[index] = Engine.get_physics_frames() + ticks


## Sends `count` more enemies at the player at once. See HordeSpawner.
func send_extra(count: int) -> void:
	_spawner.send_extra(count)


## Hits one enemy. `direction` is the flat direction the hit travels in.
func damage_agent(index: int, hit: HitInfo, direction: Vector3) -> void:
	_damage.hit(index, hit, direction)


## Takes an enemy out of the swarm without killing it. Only for RiftStore.
func take_out(index: int) -> void:
	_damage.take_out(index)


## Lets an enemy that is already dead fall. Only for HordeBodies.
func finish_agent(index: int, hit: HitInfo, direction: Vector3) -> void:
	_damage.finish(index, hit, direction)


## Hits every enemy in a circle, pushing each one away from the centre.
## Returns how many were hit.
func damage_circle(center: Vector3, radius: float, hit: HitInfo) -> int:
	return _damage.hit_circle(query_circle(center, radius), center, hit)


## Drags every enemy in a circle toward its centre at up to `speed` m/s.
## Call every tick for as long as the pull should last.
func pull_circle(center: Vector3, radius: float, speed: float) -> void:
	_damage.pull(query_circle(center, radius), center, speed)


## Makes the swarm hunt a place instead of the player. Null ends it.
func set_decoy(place: Variant) -> void:
	if _steering != null:
		_steering.decoy = place


## Makes enemies that carry a state hurt the player less. 1 is normal.
func set_state_damage_scale(scale_factor: float) -> void:
	if _steering != null:
		_steering.state_damage_scale = scale_factor


## True when swarm enemies standing at `position` have a path to the player.
func is_reachable(position: Vector3) -> bool:
	var cell: int = nav.cell_at(position)
	if cell == -1 or not is_running() or nav.walkable[cell] == 0:
		return false
	return _flow.distances[cell] != FlowField.UNREACHED


## True while the player stands somewhere the swarm has no way to.
func is_player_shut_in() -> bool:
	return is_running() and _flow.is_shut_in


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
	_flow.reach = flow_reach
	_separation = HordeSeparation.new(nav, max_agents)
	_steering = HordeSteering.new(nav)
	_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player != null:
		_player_health = _player.get_node_or_null("Health") as HealthComponent


## An enemy that strikes at a decoy only hurts a player who stands there.
func _is_decoy_near(player_position: Vector3) -> bool:
	if _steering.decoy == null:
		return true
	var decoy: Vector3 = _steering.decoy
	return decoy.distance_to(player_position) < _DECOY_REACH


## One swarm enemy strikes the player. Returns false if the blow missed. Only
## for HordeStrikes.
func hurt_player(harm: float) -> bool:
	if _player_health == null or not _is_decoy_near(_get_player_position()):
		return true
	return _player_health.take_damage(harm * damage_scale)


func _get_player_position() -> Vector3:
	if _player == null:
		return Vector3.ZERO
	return _player.global_position


func _on_nav_changed() -> void:
	if _flow != null:
		_flow.invalidate()
