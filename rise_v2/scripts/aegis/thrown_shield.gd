class_name ThrownShield
extends Node3D
## One shield in flight, for Shield Throw. It goes from enemy to enemy and then
## back to where the player is now. A Great Shield flies straight and pushes a
## row of bodies along.
##
##   var shield: ThrownShield = ThrownShield.new()
##   shield.player = player; shield.hit = hit; shield.first = foe
##   Level.of(self).add_child(shield); shield.fly(from, way)

enum Phase { OUT, BACK }

const _HEIGHT: float = 1.1
const _SPEED: float = 21.0
const _GREAT_SPEED: float = 15.0
const _GREAT_RANGE: float = 13.0
const _GREAT_WIDTH: float = 1.5
const _BOUNCE_REACH: float = 8.0
## How far a Ricochet looks for a wall when nobody is near.
const _WALL_REACH: float = 9.0
const _CATCH: float = 0.9
const _MOST_CARRIED: int = 14
const _ROW: int = 5
const _LONGEST: float = 5.0

var player: PlayerController
var hit: HitInfo
## A weaker hit for the way back. Null if it strikes nobody then.
var back_hit: HitInfo
var first: Foe
var bounces: int = 2
## 1 to 3. Above 1 it also hits those beside its target.
var size: float = 1.0
var uses_walls: bool = false
var is_great: bool = false
## Divine Flame: the fire it carries. Null without.
var wheel: SunWheel

var _phase: Phase = Phase.OUT
var _foe: Foe
var _way: Vector3 = Vector3.FORWARD
var _flown: float = 0.0
var _time: float = 0.0
var _struck: Dictionary = {}
var _carried: Array[int] = []
var _visual: MeshInstance3D
var _trail: MeshInstance3D
var _last_place: Vector3
var _horde: HordeSim


func fly(from: Vector3, way: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	global_position = from + Vector3.UP * _HEIGHT
	_way = way
	_foe = null if is_great else first
	_visual = SoulLook.show(AegisLook.tower() if is_great else AegisLook.kite(), AegisLook.light())
	add_child(_visual)
	_last_place = global_position
	_trail = ShotTrail.make(Schools.School.AEGIS, 0.5 * size, 2.6)
	add_child(_trail)
	if wheel != null:
		wheel.show_on(self, size * (1.8 if is_great else 1.0))
	_place_visual()


func _physics_process(delta: float) -> void:
	_time += delta
	if _horde == null or not is_instance_valid(player) or _time > _LONGEST:
		_finish()
		return
	var from: Vector3 = global_position
	if _phase == Phase.BACK:
		_go_back(from, delta)
	elif is_great:
		_plow(from, delta)
	else:
		_hunt(from, delta)
	_place_visual()


func _hunt(from: Vector3, delta: float) -> void:
	if _foe != null:
		var goal: Vector3 = _foe.get_position() + Vector3.UP * _HEIGHT
		var offset: Vector3 = goal - from
		if offset.length() <= _SPEED * delta + 0.4:
			global_position = goal
			_bash()
			return
		_way = offset.normalized()
	global_position = from + _way * _SPEED * delta
	_flown += _SPEED * delta
	if not _horde.nav.is_walkable_at(global_position):
		_meet_wall(from)
	elif _foe == null and _flown > _WALL_REACH:
		_turn_back()


func _bash() -> void:
	var flat: Vector3 = RiftSpots.flat(_way).normalized()
	_struck[_foe.get_key()] = true
	_foe.strike(hit, flat)
	if wheel != null:
		wheel.spill(self, _foe)
	if size > 1.05:
		var place: Vector3 = _foe.get_position()
		for other in LightningTargets.along(self, place, place, 0.9 * size, _struck.duplicate()):
			other.strike(hit, flat)
	AegisFx.stamp(self, _foe.get_position(), flat, 0.8 * size)
	Sfx.play(&"impact", -11.0)
	_bounce()


func _bounce() -> void:
	if bounces <= 0:
		_turn_back()
		return
	bounces -= 1
	_foe = LightningTargets.nearest(self, RiftSpots.on_floor(_horde, global_position), _BOUNCE_REACH, _struck)
	_flown = 0.0
	if _foe == null and not uses_walls:
		_turn_back()
	elif _foe == null:
		_way = RiftSpots.flat(_way).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))


## Only a Ricochet comes off a wall. It may then strike the same enemies again.
func _meet_wall(from: Vector3) -> void:
	global_position = from
	if not uses_walls or bounces <= 0:
		_turn_back()
		return
	var blocks_x: bool = not _horde.nav.is_walkable_at(from + Vector3(_way.x, 0.0, 0.0))
	var blocks_z: bool = not _horde.nav.is_walkable_at(from + Vector3(0.0, 0.0, _way.z))
	if blocks_x or not blocks_z:
		_way.x = -_way.x
	if blocks_z or not blocks_x:
		_way.z = -_way.z
	_struck.clear()
	AegisFx.ring(self, RiftSpots.on_floor(_horde, from), 0.8)
	Sfx.play(&"arrow", -8.0)
	_bounce()


func _plow(from: Vector3, delta: float) -> void:
	var to: Vector3 = from + _way * _GREAT_SPEED * delta
	_flown += _GREAT_SPEED * delta
	var width: float = _GREAT_WIDTH * size
	for foe in LightningTargets.along(self, from, to, width, _struck):
		foe.strike(hit, _way)
		if wheel != null:
			wheel.spill(self, foe)
		if foe.get_index() != -1 and not _horde.is_agent_heavy(foe.get_index()) and _carried.size() < _MOST_CARRIED:
			_carried.append(foe.get_key())
	_carry(to)
	if _flown >= _GREAT_RANGE or not _horde.nav.is_walkable_at(to):
		_throw_carried()
		_turn_back()
		return
	global_position = to


func _carry(front: Vector3) -> void:
	var side: Vector3 = _way.cross(Vector3.UP)
	for n in _carried.size():
		var index: int = _horde.agents.find(_carried[n])
		if index != -1:
			@warning_ignore("integer_division")
			var slot: Vector3 = front + _way * (0.8 + (n / _ROW) * 0.6) + side * ((n % _ROW) - 2.0) * 0.6 * size
			_horde.bodies.carry(index, slot - Vector3.UP * 0.8, _GREAT_SPEED * 2.0)


func _throw_carried() -> void:
	for serial in _carried:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.agents.throw_marks[index] &= ~ForceThrows.Mark.CARRIED
			_horde.bodies.throw(index, _way * randf_range(8.0, 12.0) + Vector3.UP * 4.0, hit.damage * 0.5, hit.source)
	_carried.clear()


func _turn_back() -> void:
	_phase = Phase.BACK
	_struck.clear()


func _go_back(from: Vector3, delta: float) -> void:
	var goal: Vector3 = player.global_position + Vector3.UP * _HEIGHT
	var offset: Vector3 = goal - from
	if offset.length() <= _CATCH:
		_finish()
		return
	_way = offset.normalized()
	global_position = from + _way * _SPEED * delta
	if back_hit == null:
		return
	var flat: Vector3 = RiftSpots.flat(_way).normalized()
	for foe in LightningTargets.along(self, from, global_position, 0.8 * size * (1.6 if is_great else 1.0), _struck):
		foe.strike(back_hit, flat)
		if wheel != null:
			wheel.spill(self, foe)
		AegisFx.stamp(self, foe.get_position(), flat, 0.6 * size)


## The stroke behind it lies along the way it has just come.
func _place_trail() -> void:
	var way: Vector3 = global_position - _last_place
	_last_place = global_position
	_trail.visible = way.length_squared() > 0.0001
	if _trail.visible:
		_trail.global_transform = SoulLook.aim(global_position, way.normalized(), _trail.scale)


func _place_visual() -> void:
	_place_trail()
	AegisLook.clear_view(_visual, size * (1.8 if is_great else 1.0))
	if is_great:
		_visual.global_transform = SoulLook.aim(global_position, _way, Vector3(3.6, 1.9, 1.9) * size)
		return
	# It spins flat, like a thrown plate.
	var spin: Basis = Basis(Vector3.UP, _time * 17.0) * Basis(Vector3.RIGHT, PI * 0.42)
	_visual.global_transform = Transform3D(spin * Basis.from_scale(Vector3.ONE * 1.15 * size), global_position)


func _finish() -> void:
	if wheel != null:
		wheel.bring_home(self)
	_throw_carried_safely()
	queue_free()


func _throw_carried_safely() -> void:
	if _horde != null and not _carried.is_empty():
		_throw_carried()
