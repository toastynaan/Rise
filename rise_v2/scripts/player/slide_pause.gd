class_name SlidePause
extends RefCounted
## The time in which a skill such as the dash moves the player and the slide
## has to wait. It remembers the speed from before, which is never lost.
##
## Owned by PlayerSlide.

## True until the player has their own speed back.
var is_on: bool = false
## What the player coasted with before the last skill, in m/s. 0 on foot.
var speed_before: float = 0.0

var _feel: MovementFeel = MovementFeel.get_feel()


## A skill moves the player from now on, who coasted with `speed`.
func start(speed: float) -> void:
	if not is_on:
		is_on = true
		speed_before = speed


## Call every tick once the skill is over. What is left of its speed, `flat`,
## fades as on foot, down to the speed from before it. Returns what the player
## coasts on with then, or zero. `slides_on` is true if a slide takes the
## skill's speed over instead.
func end(flat: Vector3, slides_on: bool, run_speed: float, delta: float) -> Vector3:
	if not slides_on and speed_before > run_speed:
		if flat.length() > speed_before + _feel.ground_acceleration * delta:
			return Vector3.ZERO
		flat = flat.limit_length(speed_before)
		if flat.length() > run_speed:
			is_on = false
			return flat
	is_on = false
	return Vector3.ZERO
