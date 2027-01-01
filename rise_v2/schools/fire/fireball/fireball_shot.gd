class_name FireShot
extends BoltShot
## A Fireball in flight: how it flies, and what it bursts on. What it looks
## like is in look/, and what its burst sets off is up to fireball.gd, through
## `on_burst`.
##
## Made in code by fireball.gd. Set the values of BoltShot as well, then call
## launch(). After that it does one of two things:
##   lob_to(place)   it is thrown: it flies in an arc, falls, and bursts on
##                   the first body, wall, rock or floor it really touches
##   aim_at(place)   it flies straight at it, without falling. The forms that
##                   are beams, spears or go through rifts need that

## Every fireball in flight is in this group.
const GROUP: String = "fire_shots"
## How fast a thrown one falls, in m/s². Higher: a rounder arc.
const _FALL: float = 30.0
## How much higher it is thrown uphill. 0: as flat as on level ground.
const _CLIMB_LOFT: float = 1.6
## It can fly this far past its mark, for example over a cliff.
const _OVERSHOOT: float = 25.0
## With this many fireballs in the air, no more are cut in two.
const _MOST_IN_AIR: int = 40

## Called with the place of the burst.
var on_burst: Callable
## Split Sun, with Searing Edge: a hanging line in its way cuts the fireball
## in two, and `on_split` is called with this shot. It can happen this many
## times to one fireball and its halves.
var splits: int = 0
var on_split: Callable
## The lines that have cut it.
var crossed: Array[HangingLine] = []

## True once it has been through a rift. Its burst does not go through again.
var has_crossed: bool = false

## Until this tick it flies through enemies: a Furnace Heart has it.
var _drawn_until: int = 0
## How far it may fly when it is not thrown.
var _level_distance: float = 0.0
var _look: FireballLook


## Throws it, so that it comes down at `place`. Call after launch().
func lob_to(place: Vector3) -> void:
	var way: Vector3 = place - global_position
	var flat: Vector3 = way.slide(Vector3.UP)
	if flat.length() < 0.3:
		return
	# Uphill it is thrown higher and slower. Otherwise it would fly along the
	# slope and look as if it rode on the ground.
	var climb: float = maxf(way.y, 0.0) / flat.length()
	speed /= 1.0 + climb * _CLIMB_LOFT
	var seconds: float = flat.length() / speed
	_direction = flat.normalized()
	_rise = way.y / seconds + 0.5 * _FALL * seconds
	_fall = _FALL
	_level_distance = max_distance
	max_distance = flat.length() + _OVERSHOOT
	_look.fly(get_velocity(), _fall)
	reset_physics_interpolation()


## Something took it out of its arc. From here it flies straight.
func _stop_falling() -> void:
	if _fall == 0.0:
		return
	_fall = 0.0
	_rise = 0.0
	max_distance = _level_distance


## Flies on just as `other` does now. For the halves of one that was cut.
func follow(other: FireShot) -> void:
	_rise = other._rise
	_fall = other._fall
	_level_distance = max_distance


func get_direction() -> Vector3:
	return _direction


func _physics_process(delta: float) -> void:
	if splits > 0 and get_tree().get_nodes_in_group(GROUP).size() < _MOST_IN_AIR and _is_cut(global_position, global_position + _direction * speed * delta):
		on_split.call(self)
		queue_free()
		return
	super(delta)


func fly(delta: float) -> void:
	super(delta)
	if _look != null:
		_look.fly(get_velocity(), _fall)


func _is_cut(from: Vector3, to: Vector3) -> bool:
	var rule: SearingEdgeRule = SearingEdgeRule.find(self)
	var line: HangingLine = rule.find_crossed(from, to, crossed) if rule != null else null
	if line != null:
		crossed.append(line)
	return line != null


func _enter_tree() -> void:
	add_to_group(GROUP)


## Turns its flight toward `place` by up to `most` radians.
func bend(place: Vector3, most: float) -> void:
	var way: Vector3 = place - global_position
	way.y = 0.0
	if way.length() < 0.3:
		return
	var turn: float = clampf(_direction.signed_angle_to(way.normalized(), Vector3.UP), -most, most)
	_direction = _direction.rotated(Vector3.UP, turn)
	rotate_y(turn)


## It bursts on nobody until it has flown this far.
func fly_over(distance: float) -> void:
	_next_burst_at = distance


## A Furnace Heart draws it in. Call every tick.
func draw_in(place: Vector3, most: float) -> void:
	_drawn_until = Engine.get_physics_frames() + 2
	_stop_falling()
	bend(place, most)
	aim_at(place)


func _has_reached_enemy() -> bool:
	return Engine.get_physics_frames() > _drawn_until and super()


func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	# The far side may be higher or lower.
	_stop_falling()
	super(place, direction, more_range)
	has_crossed = true


func _burst() -> void:
	FireCrossing.is_crossed = has_crossed
	_burst_here()
	FireCrossing.is_crossed = false


func _burst_here() -> void:
	super._burst()
	FireballImpact.play(self, global_position, get_velocity(), burst_radius)
	Sfx.play(&"blast", -14.0)
	if on_burst.is_valid():
		on_burst.call(global_position)


func _add_visual() -> void:
	_look = FireballLook.make(visual_radius)
	add_child(_look)
	_look.fly(get_velocity())


func _process(_delta: float) -> void:
	FireLights.offer(self, global_position, 1.2)
