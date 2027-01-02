class_name WaterBoltShot
extends BoltShot
## One Water Bolt in flight. It hits one enemy, not everyone around it.
##
## Made in code by water_bolt.gd: set the values of BoltShot and these, then call
## launch() and aim_at().

const _REACH: float = 1.1
const _TAIL: float = 2.3
const _SPRAY_REACH: float = 2.8
const _SPRAY_ANGLE: float = 0.6
const _SKIP_REACH: float = 6.5
const _DROP_GAP: float = 0.35

## Spray: what it does to those behind the one it hits. Null for none.
var spray_hit: HitInfo
## Skipping Stone: how many more enemies it bounces to.
var skips: int = 0

var _tail: BloodTail
var _drop_due: float = 0.0
## Those it has hit.
var _struck: Dictionary = {}


func _physics_process(delta: float) -> void:
	super(delta)
	# The tail stays behind and tears.
	if is_queued_for_deletion():
		_tail.let_go()


func fly(delta: float) -> void:
	super(delta)
	_drop_due += speed * delta
	if _drop_due >= _DROP_GAP:
		_drop_due = 0.0
		WaterFx.spray(self, global_position, get_velocity() * 0.35, 1.0)


func _burst() -> void:
	WaterFx.hit(self, global_position, _direction, 1.0 + visual_radius)
	Sfx.play(&"water_hit", -12.0)
	var foe: Foe = _find_foe(global_position, _REACH)
	if foe == null:
		return
	_struck[foe.get_key()] = true
	var place: Vector3 = foe.get_position()
	foe.strike(_hit, _direction)
	if spray_hit != null:
		_spray(place)
	if skips > 0 and _skip(place):
		skips -= 1
		bursts += 1


## What is left of it flies on over those behind.
func _spray(place: Vector3) -> void:
	for index in _horde.query_circle(place, _SPRAY_REACH):
		var offset: Vector3 = (_horde.agents.positions[index] - place).slide(Vector3.UP)
		if offset.length() > 0.3 and offset.angle_to(_direction) < _SPRAY_ANGLE and not _struck.has(_horde.agents.serials[index]):
			_horde.damage_agent(index, spray_hit, offset.normalized())
	var shed: WaterShed = WaterShed.of(self)
	for n in 7:
		var way: Vector3 = _direction.rotated(Vector3.UP, randf_range(-_SPRAY_ANGLE, _SPRAY_ANGLE))
		shed.jets.add(global_position, way * randf_range(7.0, 13.0) + Vector3.UP * randf_range(0.0, 2.5), randf_range(0.04, 0.07), 0.0, WaterFx.get_ground(self, global_position))


## It bounces to the nearest enemy it has not hit. False if there is none.
func _skip(place: Vector3) -> bool:
	var next: Foe = _find_foe(place, _SKIP_REACH)
	if next == null:
		return false
	var way: Vector3 = (next.get_position() - global_position).slide(Vector3.UP)
	if way.length() < 0.2:
		return false
	rotate_y(_direction.signed_angle_to(way.normalized(), Vector3.UP))
	_direction = way.normalized()
	_travelled = 0.0
	_next_burst_at = 0.0
	aim_at(next.get_position() + Vector3.UP)
	return true


## The nearest enemy that it has not hit yet, or null.
func _find_foe(place: Vector3, reach: float) -> Foe:
	for boss in Hits.get_big_enemies(self):
		if boss.get_flat_distance_to(place) <= boss.radius + reach and not _struck.has(-boss.get_instance_id()):
			return Foe.from_boss(boss)
	var best: int = -1
	var nearest: float = INF
	for index in _horde.query_circle(place, reach):
		var far: float = _horde.agents.positions[index].distance_squared_to(place)
		if far < nearest and not _struck.has(_horde.agents.serials[index]):
			nearest = far
			best = index
	return Foe.from_swarm(_horde, best) if best != -1 else null


func _add_visual() -> void:
	var ball: WaterBall = WaterBall.make(visual_radius)
	ball.scale = Vector3(1.0, 1.0, 1.9)
	add_child(ball)
	ball.basis = Basis.looking_at(_direction) * ball.basis
	_tail = WaterRope.tail(visual_radius * 0.95, _TAIL)
	add_child(_tail)
