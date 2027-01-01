class_name FireShot
extends BoltShot
## A Fireball in flight: how it flies, and what it bursts on. What it looks
## like is in look/, and what its burst sets off is up to fireball.gd, through
## `on_burst`.
##
## Made in code by fireball.gd. Set the values of BoltShot as well, then call
## launch(), and aim_at(). It flies like a bullet: fast, in a straight line,
## and it never falls. It bursts on the first body, wall, rock or floor it
## touches, or at the end of its range.

## Every fireball in flight is in this group.
const GROUP: String = "fire_shots"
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
var _look: FireballLook


## Flies on just as `other` does now. For the halves of one that was cut.
func follow(other: FireShot) -> void:
	_set_rise(other._rise)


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
		_look.fly(get_velocity())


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
	bend(place, most)
	aim_at(place)


func _has_reached_enemy() -> bool:
	return Engine.get_physics_frames() > _drawn_until and super()


func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	super(place, direction, more_range)
	has_crossed = true


func _end() -> void:
	_burst()
	super()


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
