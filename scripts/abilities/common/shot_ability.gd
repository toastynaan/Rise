extends Ability
## Fires bolts that burst on the first enemy they reach. Psychic Bolt,
## Fireball, Ice Shards and Soul Shards are this script
## with different numbers. The ability's school gives the bolts their colour, and its
## status (if it has one) rides on every burst.
##
## Values read from the data file: damage, cooldown, bolts, burst, range,
## force, speed, pierce (how many times one bolt bursts as it flies on
## through the crowd), spread (radians between the bolts of a fan), aim
## (see Aim), size (how big a bolt looks).

## What the bolts are fired at. The data file stores the number.
enum Aim {
	## A fan of bolts at the nearest enemy.
	NEAREST,
	## A fan of bolts at the middle of the thickest group.
	DENSEST,
	## Each bolt at a different random enemy in range.
	SCATTERED,
}

const _BOLT_HEIGHT: float = 1.1
const _GROUP_RADIUS: float = 3.5
## The widest a fan of bolts opens, in radians.
const _MAX_FAN: float = 2.6


## What the volley is aimed at. Set before _launch() is called.
var _target: Vector3 = Targeting.NONE


## Extra projectiles are bolts of the same volley.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var reach: float = value("range", 14.0)
	var own: int = _count_bolts()
	var bolts: int = own + get_extra_count()
	var aim: int = int(value("aim", 0.0))
	var horde: HordeSim = HordeSim.find(self)
	if aim == Aim.SCATTERED and horde != null:
		var in_range: PackedInt32Array = horde.query_circle(global_position, reach)
		if not in_range.is_empty():
			for n in bolts:
				set_share(n, own)
				_launch_at(Portals.aim(self, horde.get_agent_position(in_range[randi() % in_range.size()])))
			shot_share = 1.0
			Sfx.play(&"bolt", -5.0)
			return true

	var target: Vector3 = Targeting.nearest(self, global_position, reach)
	if aim == Aim.DENSEST:
		target = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	target = Portals.aim(self, target)
	if not Targeting.found(target):
		return false
	_target = _aim_ahead(target)
	var direction: Vector3 = _flat_direction_to(_target)
	if direction == Vector3.ZERO:
		return false
	var spread: float = minf(value("spread", 0.16), _MAX_FAN / bolts)
	for n in bolts:
		set_share(n, own)
		_launch(direction.rotated(Vector3.UP, get_fan_place(n, own) * spread))
	shot_share = 1.0
	Sfx.play(&"bolt", -5.0)
	return true


## The bolts of one volley, without the extra ones.
func _count_bolts() -> int:
	return maxi(int(value("bolts", 1.0)), 1)


## The damage of one burst. Override to add a bonus of the ability's own.
func _get_damage() -> float:
	return value("damage")


## Override to aim where the target will be when the bolt arrives.
func _aim_ahead(target: Vector3) -> Vector3:
	return target


## Flies it straight at the height of the target. Call after its launch().
func _aim_bolt(bolt: BoltShot, direction: Vector3) -> void:
	if Targeting.found(_target):
		bolt.aim_at(_get_over_floor(_get_landing(direction), _BOLT_HEIGHT))


## Every bolt of a fan flies as far as the one in its middle.
func _get_landing(direction: Vector3) -> Vector3:
	var place: Vector3 = global_position + direction * (_target - global_position).slide(Vector3.UP).length()
	place.y = _target.y
	return place


func _get_over_floor(place: Vector3, height: float) -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and horde.nav.is_walkable_at(place):
		place.y = horde.nav.height_at(place)
	return place + Vector3.UP * height


func _launch_at(target: Vector3) -> void:
	_target = target
	var direction: Vector3 = _flat_direction_to(target)
	if direction != Vector3.ZERO:
		_launch(direction)


func _launch(direction: Vector3) -> void:
	var bolt: BoltShot = BoltShot.new()
	bolt.color = get_color()
	bolt.speed = value("speed", bolt.speed)
	bolt.max_distance = value("range", 14.0) + 4.0
	bolt.burst_radius = scaled_area(value("burst", 0.9))
	bolt.bursts = maxi(int(value("pierce", 1.0)), 1)
	bolt.visual_radius = value("size", bolt.visual_radius)
	Level.of(self).add_child(bolt)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, _get_damage(), value("force", 9.0))
	bolt.launch(global_position + Vector3.UP * _BOLT_HEIGHT, direction, hit)
	_aim_bolt(bolt, direction)


func _flat_direction_to(target: Vector3) -> Vector3:
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return Vector3.ZERO
	return direction.normalized()
