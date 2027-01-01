class_name FireburstFuse
extends Node3D
## The moment before a Fireburst: fire breaks out of an enemy, more and more of
## it. It goes with the enemy, and stays where the enemy falls.
##
## Made in code by fireburst.gd: set the values and call light(). When the time
## is up it calls `on_end` with the place, and is gone.

## Seconds between two flames at first, and just before it bursts.
const _GAPS: Vector2 = Vector2(0.06, 0.018)
const _FLAME_TIME: float = 0.26

var foe: Foe
var seconds: float = 0.35
var on_end: Callable

var _age: float = 0.0
var _next_flame: float = 0.0


func light(source: Node) -> void:
	Level.of(source).add_child(self)
	global_position = foe.get_position()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _physics_process(delta: float) -> void:
	_age += delta
	global_position = foe.get_position()
	if _age < seconds:
		_burn(_age / seconds)
		return
	if on_end.is_valid():
		on_end.call(global_position)
	queue_free()


## Small flames lick out of its body, taller the closer it is to bursting.
func _burn(share: float) -> void:
	FireLights.offer(self, global_position + Vector3.UP, 1.2 * share)
	var size: float = foe.get_body_scale()
	while _next_flame <= _age:
		_next_flame += lerpf(_GAPS.x, _GAPS.y, share)
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var place: Vector3 = global_position + (out * 0.25 + Vector3.UP * randf_range(0.3, 1.3)) * size
		FlameBatch.of(self).add(place, lerpf(0.22, 0.42, share) * size, lerpf(0.5, 1.1, share) * size, out * 0.5, _FLAME_TIME)
		FireShed.of(self).flecks.add(place, out * 2.0 + Vector3.UP * randf_range(1.0, 4.0), randf_range(0.03, 0.07))
