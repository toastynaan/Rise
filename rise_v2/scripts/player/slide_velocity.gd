class_name SlideVelocity
extends RefCounted
## The velocity of a sliding or coasting player, and what changes it: the
## slope, the ground, the air and the player's steering.
##
## Used by PlayerSlide, which decides when each of them counts. The numbers
## are in MovementFeel.

## The fall included, in m/s.
var value: Vector3 = Vector3.ZERO

var _feel: MovementFeel = MovementFeel.get_feel()


func get_flat() -> Vector3:
	return value.slide(Vector3.UP)


## The speed over the ground.
func get_speed() -> float:
	return get_flat().length()


## Sets the speed over the ground and leaves the fall alone.
func set_flat(flat: Vector3) -> void:
	value = Vector3(flat.x, value.y, flat.z)


func limit_flat(most: float) -> void:
	set_flat(get_flat().limit_length(most))


## Adds speed the way the player moves, in m/s.
func push(amount: float) -> void:
	value += get_flat().normalized() * amount


## One tick of sliding on ground with this normal. `loss_share` is the share
## of the usual loss.
func slide_on(normal: Vector3, loss_share: float, delta: float) -> void:
	value += (Vector3.DOWN * _feel.gravity).slide(normal) * delta
	var loss: float = _feel.friction + _feel.air_drag * value.length_squared()
	slow_down(loss * loss_share * delta, 0.0)


func fly(delta: float) -> void:
	limit_flat(maxf(get_speed() - _feel.air_loss * delta, 0.0))


## Takes `amount` off the speed, but never goes below `least`.
func slow_down(amount: float, least: float) -> void:
	var speed: float = value.length()
	value = value.limit_length(maxf(speed - amount, minf(speed, least)))


## Turns toward `steering`, slower at high speed. Steering back brakes.
func steer(steering: Vector3, run_speed: float, delta: float) -> void:
	var flat: Vector3 = get_flat()
	if steering.length() < 0.1 or flat.length() < 0.1:
		return
	var angle: float = flat.signed_angle_to(steering, Vector3.UP)
	if absf(angle) > PI * 0.6:
		slow_down(_feel.brake * delta, 0.0)
		return
	var rate: float = _feel.turn_rate * clampf(run_speed * 1.6 / flat.length(), 0.45, 1.0)
	value = value.rotated(Vector3.UP, clampf(angle, -rate * delta, rate * delta))
