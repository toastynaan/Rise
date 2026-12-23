class_name ArmyBrain
extends RefCounted
## Decides where each summon walks, and moves it.
##
## Owned by ArmySim. Each summon looks for something to do, in this order:
##   0. It was told to run somewhere first (Summon.march_to).
##   1. An ArmyOrder gives it a place (Command, Encircle, a wedge, the
##      Shield Wall).
##   2. With the "grave_tide" trait: charge an open gravity well. One that
##      Force has just thrown fights where it landed.
##   3. Giants walk into the thickest group, or to the enemy that Pointing
##      Finger marks.
##   4. An enemy is near: melee summons walk to it. Archers stay home and
##      shoot. With Rear Guard they first look behind the player.
##   5. Otherwise it walks home, to its place on a ring around the player.
## A summon left far behind sinks into the floor and comes up at home.

## A summon looks for a new goal once in this many ticks.
const _RETHINK_TICKS: int = 8
## How far a summon notices enemies, in meters.
const _NOTICE_RANGE: float = 8.0
## Summons do not chase enemies further than this from the player.
const _FIGHT_LEASH: float = 13.0
## The same for warriors of the Death Guard.
const _GUARD_LEASH: float = 5.5
## Further than this from the player, a summon is brought back.
const _LOST_RANGE: float = 24.0
## Further than this from its goal, a summon hurries.
const _FAR: float = 7.0
const _HURRY: float = 1.5
## How fast the army charges into a well.
const _CHARGE: float = 1.35
const _MAX_CLIMB: float = 2.5
const _SEPARATION: float = 3.0
## How much the home ring widens as the army grows.
const _RING_GROWTH: float = 0.4
## Giants stand this far to the side, out of the camera's way.
const _GIANT_SIDE: float = 2.6
## How close an ordered summon must get to its place, in meters.
const _ORDER_SLACK: float = 0.35
## Rear Guard: how far behind the player an enemy counts as closing in.
const _REAR_RANGE: float = 9.0

var _army: ArmySim
var _tick: int = 0
## The enemy closest behind the player, for Rear Guard. INF for none.
var _rear_threat: Vector3 = Vector3.INF


func _init(army: ArmySim) -> void:
	_army = army


func step(delta: float) -> void:
	_tick += 1
	var well: Vector3 = Vector3.INF
	if _army.has_trait(&"grave_tide"):
		well = Targeting.find_well(_army, _army.player.global_position, _LOST_RANGE)
	if _tick % _RETHINK_TICKS == 0:
		_rear_threat = Vector3.INF
		if _army.has_rule(&"rear_guard"):
			_rear_threat = _find_rear_threat()
	var bosses: Array[BigEnemy] = Hits.get_big_enemies(_army)
	for n in _army.summons.size():
		var summon: Summon = _army.summons[n]
		if not summon.is_up() or summon.is_led:
			continue
		if (n + _tick) % _RETHINK_TICKS == 0:
			_think(summon, well, bosses)
		if summon.march_to.is_finite():
			_march(summon, delta)
			continue
		var order: ArmyOrder = _find_order(summon)
		if order != null:
			summon.goal = order.get_place(summon)
			_move(summon, delta, order.get_pace(), _ORDER_SLACK, order.is_strict())
		else:
			_move(summon, delta, _CHARGE if well.is_finite() else 1.0, summon.type.attack_range * 0.65, false)
	_separate(delta)


## The first active order that has a place for this summon.
func _find_order(summon: Summon) -> ArmyOrder:
	if summon.stay_left > 0.0 and not _army.command.is_active():
		return null
	for order in _army.orders:
		if order.is_active() and order.get_place(summon).is_finite():
			return order
	return null


func _think(summon: Summon, well: Vector3, bosses: Array[BigEnemy]) -> void:
	var origin: Vector3 = _army.player.global_position
	var home: Vector3 = _get_home(summon, origin)
	var enemy: Vector3 = _find_enemy(summon, bosses)
	summon.aim = enemy
	if summon.foe != null and enemy.is_finite():
		summon.goal = enemy
		return
	if summon.stay_left > 0.0 and not well.is_finite():
		summon.goal = summon.position
		if summon.type.attack != SummonType.Attack.RANGED and enemy.is_finite():
			summon.goal = enemy
		return
	if summon.position.distance_to(origin) > _LOST_RANGE and not _army.command.is_active():
		summon.sink(home if _army.horde.nav.is_walkable_at(home) else origin)
		return
	if well.is_finite():
		summon.goal = well
		return
	var leash: float = _FIGHT_LEASH
	if summon.unit == ArmySim.Unit.WARRIOR and _army.has_rule(&"death_guard") and not summon.is_passing():
		leash = _GUARD_LEASH
	summon.goal = home
	if _is_giant(summon):
		if _army.finger != null and _army.finger.position.distance_to(origin) <= leash + 4.0:
			summon.goal = _army.finger.position
			return
		if _army.crowd.is_finite() and _army.crowd.distance_to(origin) <= leash:
			summon.goal = _army.crowd
			return
	if summon.type.attack != SummonType.Attack.RANGED and enemy.is_finite() and enemy.distance_to(origin) <= leash:
		summon.goal = enemy


## Runs straight through the crowd, striking on the way.
func _march(summon: Summon, delta: float) -> void:
	summon.goal = summon.march_to
	var before: Vector3 = summon.position
	_move(summon, delta, 1.3, 0.5, true)
	if before.distance_squared_to(summon.position) < 0.0001:
		summon.march_to = Vector3.INF


func _is_giant(summon: Summon) -> bool:
	return summon.unit == ArmySim.Unit.COLOSSUS or summon.kind == ArmySim.Kind.CHAMPION


## A bigger army stands in a wider ring, so it does not hide the player.
func _get_home(summon: Summon, origin: Vector3) -> Vector3:
	if _is_giant(summon):
		# Giants walk ahead, where they never stand before the camera.
		var ahead: Vector3 = SkillAim.get_flat_direction(_army.player)
		var side: Vector3 = ahead.cross(Vector3.UP) * signf(sin(summon.home_angle) + 0.001) * _GIANT_SIDE
		return origin + ahead * summon.type.home_radius + side
	var ring: float = summon.type.home_radius + sqrt(float(_army.summons.size())) * _RING_GROWTH
	return origin + Vector3(cos(summon.home_angle), 0.0, sin(summon.home_angle)) * ring


## What the summon should strike: usually the nearest enemy.
func _find_enemy(summon: Summon, bosses: Array[BigEnemy]) -> Vector3:
	if summon.foe != null:
		if summon.foe.is_alive():
			return summon.foe.get_position()
		summon.foe = null
	var horde: HordeSim = _army.horde
	var position: Vector3 = summon.position
	var reach: float = maxf(_NOTICE_RANGE, summon.type.attack_range)
	if summon.type.attack == SummonType.Attack.RANGED:
		if _army.finger != null and _army.finger.position.distance_to(position) <= reach:
			return _army.finger.position
		if _rear_threat.is_finite() and _rear_threat.distance_to(position) <= reach:
			return _rear_threat
	# Most summons in a fight touch an enemy or stand close to one, which
	# saves the wide search.
	var best: Vector3 = _nearest_in(horde, summon.body.touching, position)
	if not best.is_finite():
		best = _nearest_in(horde, horde.query_circle(position, 3.0), position)
	if not best.is_finite():
		best = _nearest_in(horde, horde.query_circle(position, reach), position)
	var best_distance: float = reach * reach
	if best.is_finite():
		best_distance = position.distance_squared_to(best)
	for boss in bosses:
		var distance: float = position.distance_squared_to(boss.global_position)
		if distance < best_distance:
			best_distance = distance
			best = boss.global_position
	return best


func _nearest_in(horde: HordeSim, candidates: PackedInt32Array, position: Vector3) -> Vector3:
	var best: Vector3 = Vector3.INF
	var best_distance: float = INF
	for index in candidates:
		if index >= horde.agents.count or horde.agents.healths[index] <= 0.0:
			continue
		var place: Vector3 = horde.agents.positions[index]
		var distance: float = position.distance_squared_to(place)
		if distance < best_distance:
			best_distance = distance
			best = place
	return best


func _find_rear_threat() -> Vector3:
	var origin: Vector3 = _army.player.global_position
	var back: Vector3 = -_army.player.get_facing_direction()
	var behind: PackedInt32Array = PackedInt32Array()
	for index in _army.horde.query_circle(origin + back * _REAR_RANGE * 0.5, _REAR_RANGE * 0.6):
		if (_army.horde.get_agent_position(index) - origin).dot(back) > 0.5:
			behind.append(index)
	return _nearest_in(_army.horde, behind, origin)


## Walks toward the summon's goal. `slack` is how close is close enough.
## A strict order is followed even through a strike.
func _move(summon: Summon, delta: float, pace: float, slack: float, is_strict: bool) -> void:
	var position: Vector3 = summon.position
	var to_goal: Vector3 = summon.goal - position
	to_goal.y = 0.0
	var distance: float = to_goal.length()
	var turn: float = 1.0 - exp(-12.0 * delta)
	if distance <= slack or (summon.strike_age >= 0.0 and not is_strict):
		if summon.aim.is_finite():
			summon.face(summon.aim - position, turn)
		return
	var direction: Vector3 = to_goal / distance
	var speed: float = summon.type.speed * pace * summon.haste
	var nav: NavGrid = _army.horde.nav
	if distance > _FAR:
		speed *= _HURRY
		# The swarm's flow field knows the way around walls to the player.
		if not is_strict and not nav.has_clear_line(position, summon.goal):
			var flow: Vector3 = _army.horde.get_flow_direction(position)
			if flow.length_squared() > 0.01:
				direction = flow

	var step: Vector3 = direction * minf(speed * delta, distance)
	if _can_stand(nav, Vector3(position.x + step.x, position.y, position.z)):
		position.x += step.x
	if _can_stand(nav, Vector3(position.x, position.y, position.z + step.z)):
		position.z += step.z
	position.y = nav.height_at(position)
	summon.position = position
	summon.walk_phase += step.length() * 2.4 / summon.size
	summon.face(direction, turn)


func _can_stand(nav: NavGrid, position: Vector3) -> bool:
	return nav.is_walkable_at(position) and nav.height_at(position) - position.y <= _MAX_CLIMB


## Pushes overlapping summons apart, so the army does not stack up. Half
## of them look around each tick.
func _separate(delta: float) -> void:
	var summons: Array[Summon] = _army.summons
	var nav: NavGrid = _army.horde.nav
	var push_length: float = _SEPARATION * delta * 2.0
	for a in range(_tick % 2, summons.size(), 2):
		var first: Summon = summons[a]
		if not first.is_solid:
			continue
		var place: Vector3 = first.position
		for second in summons:
			var x: float = place.x - second.position.x
			var z: float = place.z - second.position.z
			var reach: float = first.body.radius + second.body.radius + 0.1
			var gap: float = x * x + z * z
			if gap >= reach * reach or gap < 0.0001 or not second.is_solid:
				continue
			var share: float = push_length / sqrt(gap)
			var push: Vector3 = Vector3(x * share, 0.0, z * share)
			if nav.is_walkable_at(place + push):
				place += push
			if nav.is_walkable_at(second.position - push):
				second.position -= push
		first.position = place
