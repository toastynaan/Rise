extends Ability
## Psychic Bolt (Force). Fires bolts at the nearest enemy. Each one knocks
## its target back into the enemies behind it.
##
## Values read from the data file: damage, cooldown, bolts, burst, range,
## force, pierce (with the Lance form: how many times one bolt bursts as
## it flies on through the crowd).

const _BOLT_HEIGHT: float = 1.1
## How far apart extra bolts are, in radians.
const _SPREAD: float = 0.16


func _activate() -> bool:
	var target: Vector3 = Targeting.nearest(self, global_position, value("range", 16.0))
	if not Targeting.found(target):
		return false
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return false
	direction = direction.normalized()

	var bolts: int = int(value("bolts", 1.0))
	for n in bolts:
		_launch(direction.rotated(Vector3.UP, (n - (bolts - 1) * 0.5) * _SPREAD))
	Sfx.play(&"bolt", -5.0)
	return true


func _launch(direction: Vector3) -> void:
	var bolt: BoltShot = BoltShot.new()
	bolt.burst_radius = scaled_area(value("burst", 0.9))
	bolt.bursts = maxi(int(value("pierce", 1.0)), 1)
	Level.of(self).add_child(bolt)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	bolt.launch(global_position + Vector3.UP * _BOLT_HEIGHT, direction, hit)
