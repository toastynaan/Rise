class_name BloodSpearShot
extends Node3D
## One spear of blood in flight. It flies straight through the air, and never
## follows the ground. It wounds each enemy it passes through, each one once, and
## breaks on a wall, a rock or the floor.
##
## Made in code: create it, set the values below, add it to the level and call
## launch(). It can also:
##   bend toward an enemy of its own        `bends_to`, for a spear of a volley
##   pin its `prey`                         see SpearPin
##   fly back to the player, wounding again
##   hunt from enemy to enemy for a time
##   burst into needles at the end          see BloodNeedles

enum State { FLYING, PINNING, RETURNING, HUNTING, GONE }

const HUNTER_GROUP: StringName = &"heartseekers"
const _HUNT_SPEED: float = 24.0
## How fast a hunting spear turns, and one that bends, in radians a second.
const _HUNT_TURN: float = 11.0
const _BEND_TURN: float = 7.0
const _HUNT_RANGE: float = 14.0
const _HUNT_AGAIN: float = 1.0
const _HOME_REACH: float = 1.0
const _LONGEST_RETURN: float = 3.0
const _CHEST: float = 1.0
const _SPILL_GAP: float = 0.7
## It only wets ground that it flies this close over.
const _SPILL_HEIGHT: float = 2.6
const _SOLID_LAYERS: int = 1 | 32
const _NEEDLE_HANG: float = 0.14
## A needle deals this share of what the spear does.
const _NEEDLE_DAMAGE: float = 0.45

var hit: HitInfo
var speed: float = 40.0
var half_width: float = 0.45
var pierce: int = 3
var max_distance: float = 16.0
var leaves_blood: bool = false
## Its line of blood freezes into spikes at once. See RedSpikes.
var leaves_spikes: bool = false
## Hell Lance: it is on fire. For the look only, `hit` does the burning.
var is_burning: bool = false
var returns: bool = false
## Seconds it hunts once it has flown its way. 0 for not at all.
var hunt_time: float = 0.0
## Health for the player for each enemy it passes on the way back.
var heal_each: float = 0.0
## The enemy to pin, or null.
var prey: Prey
## The enemy it bends toward as it flies, or null.
var bends_to: Prey
var player: PlayerController
## The needles it bursts into at the end.
var needles: int = 0
## Copper Lance: seconds it stands where it stops. See CopperRod.
var stands: float = 0.0
var rod_hit: HitInfo

var _start: Vector3
var _state: State = State.FLYING
var _direction: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
var _next_spill: float = 0.5
var _next_spike: float = 0.5
var _hits_done: int = 0
var _time: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _pin: SpearPin
var _look: BloodSpearLook
var _horde: HordeSim


## `direction` may point up or down.
func launch(from: Vector3, direction: Vector3) -> void:
	add_to_group(PortalShots.SHOTS)
	_horde = HordeSim.find(self)
	_direction = direction.normalized()
	_start = from
	look_at_from_position(from, from + _direction)
	reset_physics_interpolation()
	_look = BloodSpearLook.make(clampf(half_width / 0.45, 0.6, 2.0))
	add_child(_look)
	_look.fly(_direction * speed)


## Puts it somewhere else, flying another way. See PortalShots. One that has
## caught its prey or is on its way back stays as it is.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	if _state != State.FLYING:
		return
	prey = null
	bends_to = null
	_direction = direction
	max_distance += more_range
	look_at_from_position(place, place + direction)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_time += delta
	if is_burning:
		FireLights.offer(self, global_position, 2.0)
	match _state:
		State.FLYING:
			_fly(delta)
		State.PINNING:
			if not _pin.hold(delta):
				_end_flight()
		State.RETURNING:
			_fly_home(delta)
		State.HUNTING:
			_hunt(delta)


func _fly(delta: float) -> void:
	if bends_to != null and bends_to.is_alive() and not _cuts.was_cut(bends_to.key):
		_turn_to(bends_to, _BEND_TURN * delta)
	var from: Vector3 = global_position
	var step: float = minf(speed * delta, max_distance - _travelled)
	_travelled += step
	var is_stopped: bool = _move(from + _direction * step)
	_hits_done += _cuts.strip(self, from, global_position, half_width, hit, _flat(_direction), pierce - _hits_done)
	if prey != null and _has_reached_prey():
		_catch()
	elif is_stopped or _travelled >= max_distance or (prey == null and _hits_done >= pierce):
		_end_flight()


func _has_reached_prey() -> bool:
	return (prey.get_place() - global_position).slide(Vector3.UP).dot(_flat(_direction)) <= 0.4


func _catch() -> void:
	if not prey.is_alive():
		prey = null
		return
	if _cuts.strip(self, prey.get_place(), prey.get_place(), 0.1, null, _direction) > 0:
		prey.strike(hit, _flat(_direction))
	_state = State.PINNING
	_look.fly(Vector3.ZERO)
	_pin = SpearPin.new()
	_pin.start(self, prey, _flat(_direction))


func _end_flight() -> void:
	_cuts.forget()
	_time = 0.0
	if hunt_time > 0.0:
		_state = State.HUNTING
		_cuts.again_after = _HUNT_AGAIN
		add_to_group(HUNTER_GROUP)
	elif stands > 0.0:
		CopperRod.plant(self, _start, global_position, rod_hit, stands)
		_break()
	elif returns:
		_state = State.RETURNING
	else:
		_break()


func _fly_home(delta: float) -> void:
	var gap: Vector3 = player.global_position + Vector3.UP * 1.1 - global_position
	if gap.length() <= _HOME_REACH or _time > _LONGEST_RETURN:
		BloodFx.draw_in(self, global_position, player, 0.12)
		_break()
		return
	_direction = gap.normalized()
	var from: Vector3 = global_position
	_move(from + _direction * speed * delta, false)
	var passed: int = _cuts.strip(self, from, global_position, half_width, hit, _flat(_direction))
	player.blood.heal(heal_each * passed)


func _hunt(delta: float) -> void:
	if _time >= hunt_time:
		_break()
		return
	if prey == null or not prey.is_alive() or _cuts.was_cut(prey.key):
		prey = Prey.nearest(self, global_position, _HUNT_RANGE, _cuts.get_cut())
	if prey != null:
		_turn_to(prey, _HUNT_TURN * delta)
	var from: Vector3 = global_position
	if not _horde.nav.is_walkable_at(from + _direction):
		_direction = _direction.rotated(Vector3.UP, 1.4)
	if _horde.nav.get_height_over(from) < 0.5:
		_direction = (_direction + Vector3.UP * 0.4).normalized()
	_move(from + _direction * _HUNT_SPEED * delta, false)
	_cuts.strip(self, from, global_position, half_width, hit, _flat(_direction))


func _turn_to(goal: Prey, most: float) -> void:
	var wanted: Vector3 = (goal.get_place() + Vector3.UP * _CHEST * goal.get_size() - global_position).normalized()
	var turn: float = _direction.angle_to(wanted)
	if turn > 0.001 and turn < PI - 0.01:
		_direction = _direction.slerp(wanted, minf(most / turn, 1.0)).normalized()


## Returns true if something solid stopped it.
func _move(to: Vector3, can_stop: bool = true) -> bool:
	var from: Vector3 = global_position
	var is_stopped: bool = false
	if can_stop:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, _SOLID_LAYERS)
		var found: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
		if not found.is_empty():
			to = found["position"]
			is_stopped = true
	look_at_from_position(to, to + _direction, Vector3.UP if absf(_direction.y) < 0.98 else Vector3.RIGHT)
	_look.fly(_direction * speed)
	_next_spill -= from.distance_to(to)
	if _next_spill <= 0.0:
		_next_spill = _SPILL_GAP
		_mark(to)
	if leaves_spikes and _state == State.FLYING and RedSpikes.of(self) != null:
		_next_spike = RedSpikes.of(self).grow_along(_on_ground(from), _on_ground(to), _next_spike)
	return is_stopped


func _mark(place: Vector3) -> void:
	if is_burning:
		FireFx.embers(self, place)
	if leaves_blood and _horde.nav.get_height_over(place) < _SPILL_HEIGHT:
		SpilledBlood.of(self).spill(_on_ground(place), 0.0)


## It breaks into splinters. Its tail stays behind and tears.
func _break() -> void:
	_state = State.GONE
	if needles > 0:
		var small: HitInfo = HitInfo.new()
		small.damage = hit.damage * _NEEDLE_DAMAGE
		small.school = hit.school
		small.wounds = 1
		small.is_secondary = true
		small.source = hit.source
		BloodNeedles.of(self).throw(global_position, needles, small, _flat(_direction), _NEEDLE_HANG)
	BloodSplash.shatter(self, global_position, _direction, 10, 0.26)
	BloodSplash.hit(self, global_position, _direction, 1.0)
	_look.let_go()
	queue_free()


func _on_ground(place: Vector3) -> Vector3:
	return Vector3(place.x, _horde.nav.height_at(place), place.z)


func _flat(way: Vector3) -> Vector3:
	return way.slide(Vector3.UP).normalized()
