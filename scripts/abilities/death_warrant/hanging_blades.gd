class_name HangingBlades
extends Node3D
## The ghostly blades that hang over necks, all in one batch. Visual only.
##
##   blades.show_over(foe, 1.4, HangingBlades.CONDEMNED)   on every tick
##   blades.fall(key, feet)     the blade over that enemy drops on its neck
##
## A blade that is not shown again fades out.

const CONDEMNED: Color = Color(0.3, 0.95, 0.68)
const PATIENT: Color = Color(0.4, 0.6, 1.0)
const _MOST: int = 72
const _HEAD: float = 1.95
const _NECK: float = 1.6
const _TIP: float = 0.85
const _GAP: float = 0.35
const _FALL_TIME: float = 0.09
const _FADE_IN: float = 0.18
const _FADE_OUT: float = 0.2


class Blade:
	var place: Vector3
	var before: Vector3
	var size: float
	var color: Color
	var tick: int
	var strength: float = 0.0
	## Seconds since it fell, or -1. Then `neck` is where it goes.
	var fallen: float = -1.0
	var neck: Vector3


var _hanging: Dictionary = {}
var _falling: Array[Blade] = []
var _batch: MultiMesh
var _time: float = 0.0


func show_over(foe: Foe, size: float, color: Color) -> void:
	var height: float = _HEAD
	if foe.get_boss() != null:
		height *= foe.get_boss().body_scale
	elif foe.get_index() != -1:
		var horde: HordeSim = HordeSim.find(self)
		height *= horde.enemy_types[horde.agents.type_ids[foe.get_index()]].body_scale
	var place: Vector3 = foe.get_position() + Vector3.UP * (height + _GAP + _TIP * size)
	var blade: Blade = _hanging.get(foe.get_key())
	if blade == null:
		if _hanging.size() + _falling.size() >= _MOST:
			return
		blade = Blade.new()
		blade.place = place + Vector3.UP * 0.8
		_hanging[foe.get_key()] = blade
	blade.before = blade.place
	blade.place = blade.place.lerp(place, 0.35)
	blade.size = size
	blade.color = color
	blade.tick = Engine.get_physics_frames()


func fall(key: int, feet: Vector3) -> void:
	var blade: Blade = _hanging.get(key)
	if blade == null:
		return
	_hanging.erase(key)
	blade.fallen = 0.0
	blade.neck = feet + Vector3.UP * (_NECK + (_TIP - 0.4) * blade.size)
	_falling.append(blade)


func count() -> int:
	return _hanging.size()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, GhostSteel.sword(), GhostSteel.material(), _MOST, false)


func _process(delta: float) -> void:
	_time += delta
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var now: int = Engine.get_physics_frames()
	var shown: int = 0
	for key: int in _hanging.keys():
		var blade: Blade = _hanging[key]
		if now - blade.tick > 2:
			blade.before = blade.place
			blade.strength -= delta / _FADE_OUT
			if blade.strength <= 0.0:
				_hanging.erase(key)
				continue
		else:
			blade.strength = minf(blade.strength + delta / _FADE_IN, 1.0)
		var bob: Vector3 = Vector3.UP * 0.08 * sin(_time * 3.0 + key)
		_put(shown, blade, blade.before.lerp(blade.place, fraction) + bob, key * 0.7 + _time * 0.8)
		shown += 1
	for n in range(_falling.size() - 1, -1, -1):
		var blade: Blade = _falling[n]
		blade.fallen += delta
		var share: float = minf(blade.fallen / _FALL_TIME, 1.0)
		if share >= 1.0:
			blade.strength -= delta / _FADE_OUT
		if blade.strength <= 0.0:
			_falling.remove_at(n)
			continue
		_put(shown, blade, blade.place.lerp(blade.neck, share * share), n)
		shown += 1
	_batch.visible_instance_count = shown


func _put(slot: int, blade: Blade, place: Vector3, turn: float) -> void:
	var down: Basis = Basis(Vector3.UP, turn) * Basis.looking_at(Vector3.DOWN, Vector3.FORWARD)
	_batch.set_instance_transform(slot, Transform3D(down.scaled(Vector3.ONE * blade.size), place))
	_batch.set_instance_color(slot, blade.color)
	_batch.set_instance_custom_data(slot, Color(blade.strength, 0.0, 0.0, 0.0))
