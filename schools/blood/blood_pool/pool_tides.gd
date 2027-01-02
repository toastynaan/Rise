class_name PoolTides
extends Node3D
## Red Tide: sends a wave out of a Blood Pool again and again. See RedTide.
##
## A child of the BloodPoolZone, which adds it.

## Seconds between two waves.
var every: float = 6.0
var hit: HitInfo

var _wait: float = 0.0
var _zone: BloodPoolZone


func _ready() -> void:
	_zone = get_parent() as BloodPoolZone


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and _zone.is_open():
		_wait = every
		_send()


func _send() -> void:
	var tide: RedTide = RedTide.new()
	tide.hit = hit
	tide.half_width = _zone.radius
	Level.of(self).add_child(tide)
	tide.launch(global_position, _pick_way())


## Toward the crowd around the pool.
func _pick_way() -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	var total: Vector3 = Vector3.ZERO
	for index in horde.query_circle(global_position, RedTide.DISTANCE):
		total += (horde.get_agent_position(index) - global_position).normalized()
	total.y = 0.0
	if total.length() < 0.5:
		return _zone.player.get_facing_direction()
	return total.normalized()
