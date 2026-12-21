class_name ArmyBrain
extends RefCounted
## Decides where each summon walks, and moves it.
##
## Owned by ArmySim. Each summon has a home: a place on a ring around the
## player. A few times a second it looks for something to do, in this
## order:
##   1. Commanded: charge the commanded point.
##   2. With the "army_seeks_well" trait: charge an open gravity well.
##   3. An enemy is near: melee summons walk to it. Ranged summons stay
##      home and shoot.
##   4. Otherwise: walk home.
## A summon left far behind is put back at its home.

## A summon looks for a new goal once in this many ticks.
const _RETHINK_TICKS: int = 6
## How far a summon notices enemies, in meters.
const _NOTICE_RANGE: float = 9.0
## Summons do not chase enemies further than this from the player.
const _FIGHT_LEASH: float = 15.0
## Further than this from the player, a summon is put back at its home.
const _LOST_RANGE: float = 28.0
## Further than this from home, a summon follows the swarm's flow field,
## which knows the way around walls to the player.
const _FLOW_RANGE: float = 7.0
const _MAX_CLIMB: float = 2.5
const _SEPARATION: float = 3.0
## How much the home ring widens as the army grows.
const _RING_GROWTH: float = 0.45

var _army: ArmySim
var _tick: int = 0


func _init(army: ArmySim) -> void:
	_army = army


func step(delta: float) -> void:
	_tick += 1
	var well: Vector3 = Vector3.INF
	if _army.player.traits.has(&"army_seeks_well"):
		well = Targeting.find_well(_army, _army.player.global_position, _LOST_RANGE)
	for index in _army.agents.count:
		if (index + _tick) % _RETHINK_TICKS == 0:
			_choose_goal(index, well)
		_move(index, delta)
	_separate(delta)


func _choose_goal(index: int, well: Vector3) -> void:
	var agents: HordeAgents = _army.agents
	var type: SummonType = _army.get_type(agents.type_ids[index])
	var position: Vector3 = agents.positions[index]
	var player_position: Vector3 = _army.player.global_position
	var angle: float = _army.home_angles[index]
	# A bigger army stands in a wider ring, so it does not hide the player.
	var ring: float = type.home_radius + sqrt(float(agents.count)) * _RING_GROWTH
	var home: Vector3 = player_position + Vector3(cos(angle), 0.0, sin(angle)) * ring

	var enemy: Vector3 = _find_enemy(position)
	_army.aims[index] = enemy
	if _army.is_commanded():
		_army.goals[index] = _army.command_point + Vector3(cos(angle), 0.0, sin(angle)) * 1.5
		return
	if position.distance_to(player_position) > _LOST_RANGE:
		_place(index, home)
		return
	if well.is_finite():
		_army.goals[index] = well
		return
	var may_chase: bool = type.attack != SummonType.Attack.RANGED
	if may_chase and enemy.is_finite() and enemy.distance_to(player_position) <= _FIGHT_LEASH:
		_army.goals[index] = enemy
	else:
		_army.goals[index] = home


## The nearest swarm enemy or boss the summon can notice, or Vector3.INF.
func _find_enemy(position: Vector3) -> Vector3:
	var horde: HordeSim = _army.horde
	var best: Vector3 = Vector3.INF
	var best_distance: float = _NOTICE_RANGE * _NOTICE_RANGE
	for enemy_index in horde.query_circle(position, _NOTICE_RANGE):
		var enemy_position: Vector3 = horde.get_agent_position(enemy_index)
		var distance: float = position.distance_squared_to(enemy_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy_position
	for boss in Hits.get_big_enemies(_army):
		var distance: float = position.distance_squared_to(boss.global_position)
		if distance < best_distance:
			best_distance = distance
			best = boss.global_position
	return best


func _move(index: int, delta: float) -> void:
	var agents: HordeAgents = _army.agents
	var type: SummonType = _army.get_type(agents.type_ids[index])
	var position: Vector3 = agents.positions[index]
	var to_goal: Vector3 = _army.goals[index] - position
	to_goal.y = 0.0
	var distance: float = to_goal.length()
	var aim: Vector3 = _army.aims[index]

	# Close enough: stand and face whatever there is to hit.
	if distance <= type.attack_range * 0.7:
		if aim.is_finite():
			_face(index, aim - position, delta)
		return
	var direction: Vector3 = to_goal / distance
	if distance > _FLOW_RANGE and not _army.is_commanded():
		var flow: Vector3 = _army.horde.get_flow_direction(position)
		if flow.length_squared() > 0.01:
			direction = flow
	var speed: float = type.speed
	if distance > _FLOW_RANGE:
		speed *= 1.4

	var step: Vector3 = direction * minf(speed * delta, distance)
	var nav: NavGrid = _army.horde.nav
	if _can_stand(nav, Vector3(position.x + step.x, position.y, position.z)):
		position.x += step.x
	if _can_stand(nav, Vector3(position.x, position.y, position.z + step.z)):
		position.z += step.z
	position.y = nav.height_at(position)
	agents.positions[index] = position
	agents.walk_phases[index] += step.length() * 2.2
	_face(index, direction, delta)


func _can_stand(nav: NavGrid, position: Vector3) -> bool:
	return nav.is_walkable_at(position) and nav.height_at(position) - position.y <= _MAX_CLIMB


func _face(index: int, direction: Vector3, delta: float) -> void:
	if direction.length_squared() < 0.0001:
		return
	var yaw: float = atan2(-direction.x, -direction.z)
	_army.agents.yaws[index] = lerp_angle(_army.agents.yaws[index], yaw, 1.0 - exp(-12.0 * delta))


## Puts a summon somewhere at once, with no walking in between.
func _place(index: int, position: Vector3) -> void:
	var nav: NavGrid = _army.horde.nav
	if not nav.is_walkable_at(position):
		position = _army.player.global_position
	position.y = nav.height_at(position)
	_army.agents.positions[index] = position
	_army.agents.previous_positions[index] = position
	_army.goals[index] = position


## Pushes overlapping summons apart, so the army does not stack up.
func _separate(delta: float) -> void:
	var agents: HordeAgents = _army.agents
	var positions: PackedVector3Array = agents.positions
	var radii: PackedFloat32Array = agents.radii
	var nav: NavGrid = _army.horde.nav
	for a in agents.count:
		for b in range(a + 1, agents.count):
			var offset: Vector3 = positions[a] - positions[b]
			offset.y = 0.0
			var reach: float = radii[a] + radii[b]
			var distance_squared: float = offset.length_squared()
			if distance_squared >= reach * reach or distance_squared < 0.0001:
				continue
			var push: Vector3 = offset.normalized() * _SEPARATION * delta
			if nav.is_walkable_at(positions[a] + push):
				positions[a] += push
			if nav.is_walkable_at(positions[b] - push):
				positions[b] -= push
