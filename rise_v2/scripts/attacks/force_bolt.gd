class_name ForceBolt
extends BoltShot
## A Psychic Bolt in flight. It throws what it hits, and can bounce off
## walls, plow a path with its target or carry it away.
##
## Made in code by the Psychic Bolt ability. Set the values below as well
## as those of BoltShot, then call launch().

## How close to the bolt its target has to be, in meters.
const _TARGET_REACH: float = 1.2
const _SEARCH_RANGE: float = 14.0

## How many enemies the target mows down as it flies.
var plow_count: int = 0
## How often the bolt bounces off a wall, toward the nearest enemy.
var bounces: int = 0
## True for a bolt that carries its target along. See Bulldozer.
var bulldozes: bool = false
## Souls of Marked enemies it still knocks out without bursting.
var souls_left: int = 0
## The hit of the crowd a Bulldozer drives into a wall.
var crush_hit: HitInfo
## True for a bolt that crushes its target from both sides. See Vise.
var is_vise: bool = false


func _physics_process(delta: float) -> void:
	var before: Vector3 = global_position
	global_position += _direction * speed * delta
	_travelled += speed * delta
	if _horde == null:
		return
	if not _horde.nav.is_walkable_at(global_position):
		_burst()
		if bounces <= 0:
			queue_free()
			return
		bounces -= 1
		global_position = before
		_bounce()
	elif souls_left > 0 and _knock_soul():
		pass
	elif _travelled >= _next_burst_at and _has_reached_enemy():
		if bulldozes and _start_bulldozer():
			queue_free()
			return
		_burst()
		bursts -= 1
		_next_burst_at = _travelled + maxf(burst_radius * 1.5, 1.5)
		if bursts <= 0:
			queue_free()
	elif _travelled >= max_distance:
		queue_free()


## Hits everything in the burst. The enemy in front flies straight on.
func _burst() -> void:
	var target: int = _find_target()
	if is_vise:
		target = _crush(target)
	elif target != -1:
		var throw: Vector3 = (_direction + Vector3.UP * _hit.lift) * _hit.force
		if not _can_lose_soul(target):
			_horde.bodies.force.plow(target, throw, plow_count, _hit.impact_damage, _hit.source)
		_horde.damage_agent(target, _hit, _direction)
	for index in _horde.query_circle(global_position, burst_radius):
		if index != target:
			var away: Vector3 = _horde.get_agent_position(index) - global_position
			away.y = 0.0
			_horde.damage_agent(index, _hit, (away.normalized() + _direction * 0.7).normalized())
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= burst_radius + enemy.radius:
			enemy.take_hit(_hit, _direction)
	var gore: DeathDirector = DeathDirector.find(self)
	if gore != null:
		gore.push_dead(global_position, burst_radius, _hit.force * 0.6)
	ForceFx.burst(self, Vector3(global_position.x, _horde.nav.height_at(global_position), global_position.z), maxf(burst_radius, 1.1))
	Sfx.play(&"impact", -10.0)


## Vise. Returns the enemy it closed on, which the burst then leaves out.
func _crush(target: int) -> int:
	var foe: Foe = Foe.from_swarm(_horde, target) if target != -1 else null
	if foe == null:
		for enemy in Hits.get_big_enemies(self):
			if enemy.get_flat_distance_to(global_position) <= burst_radius + enemy.radius:
				foe = Foe.from_boss(enemy)
	if foe != null:
		Vise.close_on(self, foe, _hit, _direction)
	return target


## Straight Through. Hits only the enemy in front, whose soul goes with the
## push. The bolt flies on.
func _knock_soul() -> bool:
	var target: int = _find_target()
	if target == -1 or not _can_lose_soul(target):
		return false
	souls_left -= 1
	max_distance += 1.0
	_next_burst_at = _travelled + 1.0
	_horde.damage_agent(target, _hit, _direction)
	SoulFx.ring(self, _horde.nav.height_at(global_position) * Vector3.UP + RiftSpots.flat(global_position), 1.0)
	return true


func _can_lose_soul(index: int) -> bool:
	var rule: OutOfBodyRule = _horde.bodies.force.souls
	return rule != null and _horde.status.marks.is_marked(index) and rule.can_leave(Foe.from_swarm(_horde, index))


func _find_target() -> int:
	var best: int = -1
	var best_distance: float = INF
	for index in _horde.query_circle(global_position, _TARGET_REACH):
		var distance: float = global_position.distance_squared_to(_horde.get_agent_position(index))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


## Turns toward the nearest enemy, or straight back if there is none.
func _bounce() -> void:
	var target: Vector3 = Targeting.nearest(self, global_position, _SEARCH_RANGE)
	var direction: Vector3 = -_direction
	if Targeting.found(target):
		direction = target - global_position
		direction.y = 0.0
	if direction.length_squared() > 0.01:
		_direction = direction.normalized()
	_face()
	_next_burst_at = _travelled
	max_distance = _travelled + _SEARCH_RANGE
	ForceFx.beam(self, global_position, global_position + _direction * 2.0, 0.12)


func _start_bulldozer() -> bool:
	var target: int = _find_target()
	if target == -1 or _horde.is_agent_heavy(target):
		return false
	var dozer: Bulldozer = Bulldozer.new()
	dozer.direction = _direction
	dozer.crush_hit = crush_hit
	Level.of(self).add_child(dozer)
	dozer.global_position = _horde.get_agent_position(target)
	dozer.reset_physics_interpolation()
	return true


## A bright seed in a ball of bent air, with a tapered trail.
func _add_visual() -> void:
	# A small bright core inside a dimmer glow, so the edge is soft.
	for layer: Vector2 in [Vector2(0.18, 0.9), Vector2(0.3, 0.35), Vector2(0.45, 0.2)]:
		var core: SphereMesh = SphereMesh.new()
		core.radius = visual_radius * layer.x
		core.height = visual_radius * layer.x * 2.0
		add_child(ForceLook.make_visual(core, ForceLook.glow(layer.y)))
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = visual_radius * 1.1
	ball.height = visual_radius * 2.2
	add_child(ForceLook.make_visual(ball, ForceLook.air(0.07, 0.9)))
	add_child(ForceLook.make_trail(visual_radius * 0.8, 1.6 + visual_radius * 3.0))
	_face()


func _face() -> void:
	rotation.y = atan2(-_direction.x, -_direction.z)
