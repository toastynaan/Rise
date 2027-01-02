class_name BloodBoltShot
extends BoltShot
## One Blood Bolt in flight: a fast drop with a long tail that bends after its
## target. With Bloodhound it goes through, turns around and hits once more.
##
## Made in code by blood_bolt.gd: set the values of BoltShot and these, then call
## launch() and aim_at().

const _CHEST: float = 1.0
const _TOUCH: float = 0.75
const _LONGEST: float = 1.6
## Bloodhound: how far it flies on before it turns, and how sharply it does.
const _PAST: float = 1.6
const _HOUND_TURN: float = 17.0

var prey: Prey
## How fast it bends after its target, in radians a second.
var turn_speed: float = 5.0
var hits_left: int = 1
## Called with the enemy it has hit.
var on_hit: Callable

var _way: Vector3 = Vector3.FORWARD
var _time: float = 0.0
var _past: float = 0.0
var _tail: BloodTail


func launch(origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	super(origin, direction, hit)
	_way = direction


func aim_at(place: Vector3) -> void:
	_way = (place - global_position).normalized()


func get_velocity() -> Vector3:
	return _way * speed


func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	super(place, direction, more_range)
	_way = direction
	prey = null


func _physics_process(delta: float) -> void:
	_time += delta
	fly(delta)
	_travelled += speed * delta
	_past -= speed * delta
	if _has_reached_wall():
		_break(-_way)
	elif prey != null and prey.is_alive() and _past <= 0.0 and _is_at(prey):
		_strike(prey)
	elif prey == null and _has_reached_enemy():
		var other: Prey = Prey.nearest(self, global_position, _TOUCH + 0.6)
		if other != null:
			_strike(other)
	elif _travelled >= max_distance or _time > _LONGEST:
		_break(_way)


func fly(delta: float) -> void:
	if prey != null and not prey.is_alive():
		# The next one behind it, if there is one.
		prey = Prey.nearest(self, global_position, 5.0)
	if prey != null and _past <= 0.0:
		var wanted: Vector3 = (_get_chest(prey) - global_position).normalized()
		var angle: float = _way.angle_to(wanted)
		if angle > 0.001 and angle < PI - 0.01:
			_way = _way.slerp(wanted, minf(turn_speed * delta / angle, 1.0)).normalized()
	_place_before = global_position
	global_position += _way * speed * delta


func _get_chest(of: Prey) -> Vector3:
	return of.get_place() + Vector3.UP * _CHEST * of.get_size()


func _is_at(of: Prey) -> bool:
	var chest: Vector3 = _get_chest(of)
	return Geometry3D.get_closest_point_to_segment(chest, _place_before, global_position).distance_to(chest) < _TOUCH * maxf(of.get_size(), 1.0)


func _strike(target: Prey) -> void:
	if burst_radius > 0.0:
		# The circle hits its target too.
		Hits.circle(self, target.get_place(), burst_radius, _hit)
		BloodFx.ring(self, target.get_place(), burst_radius)
	else:
		target.strike(_hit, _way.slide(Vector3.UP).normalized())
	if on_hit.is_valid():
		on_hit.call(target)
	hits_left -= 1
	if hits_left <= 0:
		_break(_way)
		return
	BloodSplash.hit(self, global_position, _way, 0.6)
	prey = target
	_past = _PAST
	turn_speed = _HOUND_TURN


func _break(way: Vector3) -> void:
	BloodSplash.hit(self, global_position, way, visual_radius * 7.0)
	_tail.let_go()
	queue_free()


func _add_visual() -> void:
	_tail = BloodTail.pull(visual_radius, visual_radius * 17.0)
	_tail.has_head = true
	add_child(_tail)
