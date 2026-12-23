class_name SwordField
extends Node3D
## A ring of swords in the floor. Told to swing, dead hands reach up, tear
## the swords out and bring them down toward the middle.
##
## Made in code by Field of Swords: create it, set the values below, add it
## to the level, call start(), then swing() for every cut of the player. It
## sinks after its last swing or when its time is up.

const _DROP_HEIGHT: float = 9.0
const _DROP_TIME: float = 0.16
## Seconds between one sword landing and the next.
const _DROP_GAP: float = 0.045
const _SIZE: float = 2.1
## Blades are drawn wider than SwordMesh makes them, to match their length.
const _WIDTH_SCALE: float = 1.7
## Height of the guard while the point is in the floor.
const _GUARD_HEIGHT: float = 1.42
const _SWING_TIME: float = 0.36
## The share of a swing after which the blade is down.
const _HIT_AT: float = 0.72
const _RETURN_TIME: float = 0.4
const _SINK_TIME: float = 0.5
## How far the blade turns: from the floor, over the top, down again.
const _FULL_TURN: float = PI * 1.5 + 0.4
const _HAND_SIZE: float = 1.5

var sword_count: int = 8
var ring_radius: float = 4.6
var reach: float = 3.6
var half_width: float = 1.0
var stand_time: float = 8.0
var swings_left: int = 2
## Makes a finished HitInfo for one cut.
var make_cut: Callable

var _swords: Array[MeshInstance3D] = []
var _places: PackedVector3Array = PackedVector3Array()
var _inward: PackedVector3Array = PackedVector3Array()
var _landed: int = 0
var _age: float = 0.0
var _time_left: float = 0.0
## Seconds into the swing, or -1.
var _swing_age: float = -1.0
var _has_hit: bool = false
var _sink_age: float = -1.0


func start(center: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = center
	_time_left = stand_time
	var nav: NavGrid = HordeSim.find(self).nav
	var turn: float = randf() * TAU
	for n in sword_count:
		var outward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / sword_count)
		var place: Vector3 = center + outward * ring_radius
		var distance: float = ring_radius
		while distance > 1.5 and not nav.is_walkable_at(place):
			distance -= 0.5
			place = center + outward * distance
		if not nav.is_walkable_at(place):
			continue
		place.y = nav.height_at(place)
		var sword: MeshInstance3D = SwordMesh.make_dead()
		add_child(sword)
		_swords.append(sword)
		_places.append(place)
		_inward.append(-outward)
	_place_swords()


## The player has cut. Ignored while the swords land, swing or sink, and
## while nobody stands in the ring, so that no swing is wasted.
func swing() -> void:
	if _landed < _swords.size() or _swing_age >= 0.0 or _sink_age >= 0.0 or swings_left <= 0:
		return
	if not _is_anyone_inside():
		return
	swings_left -= 1
	_swing_age = 0.0
	_has_hit = false
	var army: ArmySim = ArmySim.find(self)
	for place in _places:
		if army != null:
			army.sprouts.hands(place, 0.12, 2, _SWING_TIME + _RETURN_TIME - 0.2, _HAND_SIZE)
			army.bones.dirt(place, 4, 3.5)
	Sfx.play(&"raise", -8.0)


func _is_anyone_inside() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and not horde.query_circle(global_position, ring_radius).is_empty():
		return true
	for boss in Hits.get_big_enemies(self):
		if boss.get_flat_distance_to(global_position) <= ring_radius + boss.radius:
			return true
	return false


func _physics_process(delta: float) -> void:
	if not make_cut.is_valid():
		# The ability it belongs to was taken away.
		queue_free()
		return
	_age += delta
	_land_swords()
	if _sink_age >= 0.0:
		_sink_age += delta
		if _sink_age >= _SINK_TIME:
			queue_free()
	elif _swing_age >= 0.0:
		_step_swing(delta)
	else:
		_time_left -= delta
		if _time_left <= 0.0:
			_sink_age = 0.0
	_place_swords()


func _land_swords() -> void:
	while _landed < _swords.size() and _age >= _DROP_TIME + _landed * _DROP_GAP:
		var place: Vector3 = _places[_landed]
		GraveFlash.spawn(Level.of(self), place, 1.1, 0.45)
		SteelSparks.fire(self, place + Vector3.UP * 0.1, Vector3.UP)
		Sfx.play(&"slash", -14.0)
		_landed += 1


func _step_swing(delta: float) -> void:
	_swing_age += delta
	if not _has_hit and _swing_age >= _SWING_TIME * _HIT_AT:
		_has_hit = true
		_cut()
	if _swing_age >= _SWING_TIME + _RETURN_TIME:
		_swing_age = -1.0
		if swings_left <= 0:
			_sink_age = 0.0


func _cut() -> void:
	for n in _places.size():
		var end: Vector3 = _places[n] + _inward[n] * reach
		Hits.strip(self, _places[n], end, half_width, make_cut.call(), _inward[n])
		GhostSlashes.add(self, _places[n] + _inward[n] * 0.4 + Vector3.UP * 1.3, end + Vector3.UP * 0.5, 1.3)
	SteelSparks.glint(self, global_position + Vector3.UP * 1.5, 1.8, ring_radius * 1.6)
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"cleave", -4.0)


func _place_swords() -> void:
	for n in _swords.size():
		var drop: float = clampf((_age - n * _DROP_GAP) / _DROP_TIME, 0.0, 1.0)
		_swords[n].visible = drop > 0.0
		var height: float = _GUARD_HEIGHT + (1.0 - drop) * _DROP_HEIGHT
		if _sink_age >= 0.0:
			height -= smoothstep(0.0, 1.0, _sink_age / _SINK_TIME) * _GUARD_HEIGHT * 2.0
		# Point down first, then round the axis that lies across the way in.
		var axis: Vector3 = _inward[n].cross(Vector3.UP)
		var down: Basis = Basis(axis, _inward[n], Vector3.UP)
		var turned: Basis = Basis(axis, -_get_turn()) * down
		var size: Vector3 = Vector3(_SIZE * _WIDTH_SCALE, _SIZE * _WIDTH_SCALE, _SIZE)
		_swords[n].global_transform = Transform3D(turned * Basis.from_scale(size), _places[n] + Vector3.UP * height)


## How far round the swords are: out of the floor, over the top and down.
func _get_turn() -> float:
	if _swing_age < 0.0:
		return 0.0
	if _swing_age <= _SWING_TIME:
		var share: float = clampf(_swing_age / (_SWING_TIME * _HIT_AT), 0.0, 1.0)
		return _FULL_TURN * share * share * (3.0 - 2.0 * share)
	return _FULL_TURN * (1.0 - smoothstep(0.0, 1.0, (_swing_age - _SWING_TIME) / _RETURN_TIME))
