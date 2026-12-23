class_name BloodLanceShot
extends Node3D
## One lance of blood in flight. It wounds each enemy it passes through,
## each one once.
##
## Made in code: create it, set the values below, add it to the level and
## call launch(). By itself it flies straight and is gone. It can also:
##   pin its `prey` to the floor, or to a wall close behind it
##   fly back to the player, wounding again
##   hunt from enemy to enemy for a time
##   burst into needles at the end (see BloodNeedles)

enum State { FLYING, PINNING, RETURNING, HUNTING, GONE }

const HUNTER_GROUP: StringName = &"heartseekers"
const PIN_TIME: float = 2.0
const _SPEED: float = 30.0
const _HUNT_SPEED: float = 21.0
## How fast a hunting lance turns, in radians a second.
const _HUNT_TURN: float = 11.0
const _HUNT_RANGE: float = 14.0
const _HUNT_AGAIN: float = 1.0
const _HOME_REACH: float = 1.0
const _LONGEST_RETURN: float = 3.0
const _HEIGHT: float = 1.1
const _FADE_TIME: float = 0.16
const _SPILL_STEP: float = 0.7
## A body is driven into a wall no further behind it than this.
const _WALL_REACH: float = 3.0
const _KNOCK_FRICTION: float = 5.0
const _NEEDLE_HANG: float = 0.14
## A needle deals this share of what the lance does.
const _NEEDLE_DAMAGE: float = 0.45

var hit: HitInfo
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
var _last_spill: float = 0.0
var _hits_done: int = 0
var _time: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


func launch(from: Vector3, direction: Vector3) -> void:
	add_to_group(PortalShots.SHOTS)
	_horde = HordeSim.find(self)
	_direction = direction
	_start = from
	var body: Node3D = BloodLook.make_lance()
	body.scale = Vector3.ONE * clampf(half_width / 0.45, 0.6, 2.2)
	add_child(body)
	look_at_from_position(from, from + direction)
	reset_physics_interpolation()


## Puts it somewhere else, flying another way. See PortalShots. One that has
## caught its prey or is on its way back stays as it is.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	if _state != State.FLYING:
		return
	prey = null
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
			_hold_prey()
		State.RETURNING:
			_fly_home(delta)
		State.HUNTING:
			_hunt(delta)


func _fly(delta: float) -> void:
	var step: float = minf(_SPEED * delta, max_distance - _travelled)
	var from: Vector3 = global_position
	_travelled += step
	_move(from + _direction * step)
	_hits_done += _cuts.strip(self, from, global_position, half_width, hit, _direction, pierce - _hits_done)
	if prey != null and _has_reached_prey():
		_pin()
	elif _travelled >= max_distance or _is_at_wall() or (prey == null and _hits_done >= pierce):
		_end_flight()


func _has_reached_prey() -> bool:
	var gap: Vector3 = prey.get_place() - global_position
	gap.y = 0.0
	return gap.dot(_direction) <= 0.4


func _pin() -> void:
	if not prey.is_alive():
		prey = null
		return
	if _cuts.strip(self, prey.get_place(), prey.get_place(), 0.1, null, _direction) > 0:
		prey.strike(hit, _direction)
	_state = State.PINNING
	_time = 0.0
	var index: int = prey.get_index()
	if index != -1 and _horde.bodies.hold(index, PIN_TIME):
		var push: float = _find_wall(prey.get_place()) * _KNOCK_FRICTION
		_horde.agents.knock_x[index] = _direction.x * push
		_horde.agents.knock_z[index] = _direction.z * push
	BloodFx.ring(self, prey.get_place(), 1.2)
	Sfx.play(&"impact", -6.0)


## Meters to a wall right behind the prey. 0 when there is none.
func _find_wall(place: Vector3) -> float:
	var distance: float = 0.5
	while distance <= _WALL_REACH:
		if not _horde.nav.is_walkable_at(place + _direction * distance):
			return distance + 0.5
		distance += 0.5
	return 0.0


## The lance stands slanted through the body, which leans back from it.
func _hold_prey() -> void:
	if _time >= PIN_TIME or not prey.is_alive():
		_end_flight()
		return
	var place: Vector3 = prey.get_place() + Vector3.UP * 0.8 * prey.get_size()
	look_at_from_position(place, place + _direction + Vector3.DOWN * 0.9)
	var index: int = prey.get_index()
	if index != -1 and _horde.bodies.has(index, HordeBodies.Flag.HELD):
		_horde.agents.tilts[index] = 0.4


func _end_flight() -> void:
	_cuts.forget()
	_time = 0.0
	if hunt_time > 0.0:
		_state = State.HUNTING
		_cuts.again_after = _HUNT_AGAIN
		add_to_group(HUNTER_GROUP)
	elif stands > 0.0:
		CopperRod.plant(self, _start, global_position, rod_hit, stands)
		_fade()
	elif returns:
		_state = State.RETURNING
	else:
		_fade()


func _fly_home(delta: float) -> void:
	var goal: Vector3 = player.global_position + Vector3.UP * _HEIGHT
	var gap: Vector3 = goal - global_position
	if gap.length() <= _HOME_REACH or _time > _LONGEST_RETURN:
		_fade()
		return
	_direction = gap.normalized()
	var from: Vector3 = global_position
	_move(from + _direction * _SPEED * 1.15 * delta)
	var passed: int = _cuts.strip(self, from, global_position, half_width, hit, _flat(_direction))
	player.blood.heal(heal_each * passed)


func _hunt(delta: float) -> void:
	if _time >= hunt_time:
		_fade()
		return
	if prey == null or not prey.is_alive() or _cuts.was_cut(prey.key):
		prey = Prey.nearest(self, global_position, _HUNT_RANGE, _cuts.get_cut())
	if prey != null:
		var wanted: Vector3 = _flat(prey.get_place() - global_position)
		var turn: float = _direction.signed_angle_to(wanted, Vector3.UP)
		_direction = _direction.rotated(Vector3.UP, clampf(turn, -_HUNT_TURN * delta, _HUNT_TURN * delta))
	var from: Vector3 = global_position
	if not _horde.nav.is_walkable_at(from + _direction):
		_direction = _direction.rotated(Vector3.UP, 1.4)
	_move(from + _direction * _HUNT_SPEED * delta)
	_cuts.strip(self, from, global_position, half_width, hit, _direction)


func _move(to: Vector3) -> void:
	var from: Vector3 = global_position
	if _state != State.RETURNING:
		to.y = lerpf(to.y, _horde.nav.height_at(to) + _HEIGHT, 0.2)
	look_at_from_position(to, to + _direction)
	_last_spill += _direction.length() * _SPEED * get_physics_process_delta_time()
	if is_burning and _last_spill >= _SPILL_STEP:
		FireFx.embers(self, to)
	if leaves_blood and _last_spill >= _SPILL_STEP:
		_last_spill = 0.0
		SpilledBlood.of(self).spill(to, 0.0)
	if leaves_spikes and _state == State.FLYING and RedSpikes.of(self) != null:
		RedSpikes.of(self).grow_along(from, to)


func _is_at_wall() -> bool:
	return not _horde.nav.is_walkable_at(global_position + _direction * 0.5)


func _fade() -> void:
	_state = State.GONE
	if needles > 0:
		_burst_into_needles()
	BloodFx.ring(self, Vector3(global_position.x, _horde.nav.height_at(global_position), global_position.z), 0.8)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3(0.05, 0.05, 1.0), _FADE_TIME)
	tween.tween_callback(queue_free)


func _burst_into_needles() -> void:
	var small: HitInfo = HitInfo.new()
	small.damage = hit.damage * _NEEDLE_DAMAGE
	small.school = hit.school
	small.wounds = 1
	small.is_secondary = true
	small.source = hit.source
	BloodNeedles.of(self).throw(global_position, needles, small, _direction, _NEEDLE_HANG)
	BloodFx.spray(self, global_position, _direction, 1.4)


func _flat(way: Vector3) -> Vector3:
	way.y = 0.0
	return way.normalized()
