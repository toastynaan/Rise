class_name EmberBolt
extends BoltShot
## One ember of Ember Shot in flight. It hits one enemy, not everyone around it.
##
## Made in code by ember_shot.gd: set the values of BoltShot and these, then
## call launch() and aim_at().

## It reaches an enemy a little further off than the one it has touched.
const _REACH: float = 1.1
const _LENGTH: float = 11.0
const _SPARKS: int = 7

## Whom it is shot at.
var foe: Foe
## Hornets: how sharply it turns after its target, in radians a second.
var turn_speed: float = 0.0
## Kindler: the hit for an enemy that burns already.
var hot_hit: HitInfo
## Called with the place of an enemy that it has killed.
var on_kill: Callable

var _look: FireStreak
## Those it has gone through.
var _struck: Array[int] = []


func _physics_process(delta: float) -> void:
	if turn_speed > 0.0 and foe.is_alive() and not foe.get_key() in _struck:
		_turn_to(foe.get_position() + Vector3.UP, turn_speed * delta)
	super(delta)


func _turn_to(place: Vector3, most: float) -> void:
	var way: Vector3 = (place - global_position).slide(Vector3.UP)
	if way.length() < 0.5:
		return
	_direction = _direction.rotated(Vector3.UP, clampf(_direction.signed_angle_to(way.normalized(), Vector3.UP), -most, most))
	aim_at(place)


func fly(delta: float) -> void:
	super(delta)
	_look.fly(get_velocity())


func _burst() -> void:
	var flecks: ShedBatch = FireShed.of(self).flecks
	for n in _SPARKS:
		var aside: Vector3 = Vector3(randf() - 0.5, randf(), randf() - 0.5)
		flecks.add(global_position, aside * 7.0 - _direction * 2.0, randf_range(0.03, 0.07))
	var struck: Foe = _find_struck()
	if struck == null:
		return
	_struck.append(struck.get_key())
	var hit: HitInfo = _hit
	if hot_hit != null and _is_burning(struck):
		hit = hot_hit
	var place: Vector3 = struck.get_position()
	struck.strike(hit, _direction)
	if on_kill.is_valid() and not struck.is_alive():
		on_kill.call(place)


## The nearest enemy that it has not gone through yet.
func _find_struck() -> Foe:
	for boss in Hits.get_big_enemies(self):
		if boss.get_flat_distance_to(global_position) <= boss.radius + _TOUCH_RADIUS and not -boss.get_instance_id() in _struck:
			return Foe.from_boss(boss)
	if _horde == null:
		return null
	var best: int = -1
	var nearest: float = INF
	for index in _horde.query_circle(global_position, _REACH):
		var far: float = _horde.agents.positions[index].distance_squared_to(global_position)
		if far < nearest and not _horde.agents.serials[index] in _struck:
			nearest = far
			best = index
	return Foe.from_swarm(_horde, best) if best != -1 else null


func _is_burning(struck: Foe) -> bool:
	if struck.get_boss() != null:
		return struck.get_boss().status.has(Status.Kind.BURNING)
	return _horde.status.burn.is_burning(struck.get_index())


func _add_visual() -> void:
	_look = FireStreak.make(visual_radius, visual_radius * _LENGTH)
	add_child(_look)
	_look.fly(get_velocity())


func _process(_delta: float) -> void:
	FireLights.offer(self, global_position, 0.35)
