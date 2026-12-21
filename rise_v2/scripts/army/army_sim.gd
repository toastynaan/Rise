class_name ArmySim
extends Node3D
## The player's summons. Owns every summon and runs them once per physics
## tick.
##
## Attach to the Army root (scenes/army/army.tscn):
##
##   Army (Node3D)                      <- this script. In group "army".
##   └── Renderer (MultiMeshInstance3D) <- horde_renderer.gd, draws the summons
##
## Summons are stored like swarm enemies: rows in a HordeAgents, not
## nodes. The work of a tick is split between two helpers: ArmyBrain
## (where each summon goes) and ArmyCombat (attacking and being hurt).
##
## Necromancy abilities add summons with raise(). Find the army from any
## node with ArmySim.find(self). A level without an Army scene simply has
## no summons.

## The position of each summon type in `enemy_types`.
enum Unit { WARRIOR, ARCHER, COLOSSUS }

const GROUP: String = "army"

## The summon types, in the order of Unit. They are SummonType resources.
## The name matches HordeSim so both can share one renderer script.
@export var roster: EnemyRoster
@export var max_agents: int = 64

var agents: HordeAgents
## Where each summon is walking to.
var goals: PackedVector3Array = PackedVector3Array()
## What each summon wants to hit. Vector3.INF when nothing is near.
var aims: PackedVector3Array = PackedVector3Array()
## Each summon's place on the ring around the player, as an angle.
var home_angles: PackedFloat32Array = PackedFloat32Array()
var hurt_timers: PackedFloat32Array = PackedFloat32Array()

## Per-unit bonuses set by the abilities' upgrades: one entry per Unit.
var health_scales: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])
var damage_scales: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])
var rate_scales: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])
var area_scales: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])

## Set while the Command skill is in effect.
var command_point: Vector3 = Vector3.ZERO
var command_left: float = 0.0
var command_damage_scale: float = 1.0

## How long the last tick took, in milliseconds. For the debug overlay.
var step_msec: float = 0.0

var player: PlayerController
var horde: HordeSim

var _brain: ArmyBrain
var _combat: ArmyCombat
var _free_raises: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _next_angle: float = 0.0

## The types in the roster, by type id.
var enemy_types: Array[EnemyType]:
	get:
		return roster.types


static func find(node: Node) -> ArmySim:
	return node.get_tree().get_first_node_in_group(GROUP) as ArmySim


func _ready() -> void:
	add_to_group(GROUP)
	agents = HordeAgents.new(max_agents)
	goals.resize(max_agents)
	aims.resize(max_agents)
	home_angles.resize(max_agents)
	hurt_timers.resize(max_agents)
	_brain = ArmyBrain.new(self)
	_combat = ArmyCombat.new(self)
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if agents.count == 0 or player == null or horde == null or not horde.is_running():
		return
	command_left = maxf(command_left - delta, 0.0)
	for index in agents.count:
		agents.previous_positions[index] = agents.positions[index]
	var started: int = Time.get_ticks_usec()
	_brain.step(delta)
	_combat.step(delta)
	step_msec = (Time.get_ticks_usec() - started) / 1000.0


func get_count() -> int:
	return agents.count


func get_type(unit: int) -> SummonType:
	return enemy_types[unit] as SummonType


func count_of(unit: Unit) -> int:
	var total: int = 0
	for index in agents.count:
		if agents.type_ids[index] == unit:
			total += 1
	return total


## Adds one summon. Returns false when the army is full.
func raise(unit: Unit, position: Vector3) -> bool:
	var index: int = agents.add(position, unit, enemy_types[unit])
	if index == -1:
		return false
	agents.healths[index] *= health_scales[unit]
	if player != null:
		agents.healths[index] *= player.stats.get_summon_health_multiplier()
	goals[index] = position
	aims[index] = Vector3.INF
	# The golden angle spreads summons evenly round the player, however
	# many there are.
	_next_angle = fmod(_next_angle + 2.39996, TAU)
	home_angles[index] = _next_angle
	hurt_timers[index] = randf() * 0.5
	return true


## Removes a summon without it counting as a death.
func remove(index: int) -> void:
	var last: int = agents.count - 1
	goals[index] = goals[last]
	aims[index] = aims[last]
	home_angles[index] = home_angles[last]
	hurt_timers[index] = hurt_timers[last]
	agents.remove(index)


## Hurts every summon within `radius` of `center`.
func hurt_circle(center: Vector3, radius: float, damage: float) -> void:
	_combat.hurt_circle(center, radius, damage)


## Hurts every summon an attack of any shape covers. See ArmyCombat.
func hurt_matching(is_inside: Callable, damage: float) -> void:
	_combat.hurt_matching(is_inside, damage)


## Orders every summon to charge `point`. They hit harder until it ends.
func command(point: Vector3, seconds: float, damage_scale: float) -> void:
	command_point = point
	command_left = seconds
	command_damage_scale = damage_scale


func is_commanded() -> bool:
	return command_left > 0.0


## The positions of the `count` summons of one kind nearest to `origin`.
func get_nearest_positions(unit: Unit, origin: Vector3, count: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for index in _get_nearest(unit, origin, count):
		result.append(agents.positions[index])
	return result


## Takes the `count` nearest summons of one kind out of the army and
## returns where they stood. Used to throw them.
func take_units(unit: Unit, origin: Vector3, count: int) -> Array[Vector3]:
	var taken: Array[int] = _get_nearest(unit, origin, count)
	var result: Array[Vector3] = []
	for index in taken:
		result.append(agents.positions[index])
	# Highest index first, so removing one never moves another on the list.
	taken.sort()
	taken.reverse()
	for index in taken:
		remove(index)
	return result


## Free raises are spent before Souls. An upgrade gives some, and so does
## anything that should bring a summon back at no cost.
func add_free_raises(unit: Unit, amount: int) -> void:
	_free_raises[unit] += amount


func take_free_raise(unit: Unit) -> bool:
	if _free_raises[unit] <= 0:
		return false
	_free_raises[unit] -= 1
	return true


func _get_nearest(unit: Unit, origin: Vector3, count: int) -> Array[int]:
	var candidates: Array[int] = []
	for index in agents.count:
		if agents.type_ids[index] == unit and agents.healths[index] > 0.0:
			candidates.append(index)
	candidates.sort_custom(func(a: int, b: int) -> bool:
		return origin.distance_squared_to(agents.positions[a]) < origin.distance_squared_to(agents.positions[b]))
	return candidates.slice(0, count)


func _connect() -> void:
	player = PlayerController.find(self)
	horde = HordeSim.find(self)
