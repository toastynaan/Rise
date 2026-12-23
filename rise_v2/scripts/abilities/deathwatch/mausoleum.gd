class_name Mausoleum
extends Node3D
## Bastion with the Deathwatch Fusion. Summons that fall inside the ring stand
## at its edge as stone statues, eight at most. When the ring ends they topple
## outward, and each leaves its grave where it lands. A ring that never ends
## lets them fall once eight stand.
##
## Made by bastion.gd for each ring: set `ring` and `make_topple`, then add it.

const MOST: int = 8
const _LENGTH: float = 3.0
const _HALF_WIDTH: float = 0.95
const _SIZE: float = 1.5
const _FALL_TIME: float = 0.42
const _RISE_TIME: float = 0.25
const _LIE_TIME: float = 1.1


class Statue:
	var visual: MeshInstance3D
	var way: Vector3
	var unit: int = -1
	var is_great: bool = false
	var age: float = 0.0
	## Seconds since it began to fall. Below 0 it stands.
	var fall: float = -1.0
	var foot: Vector3


var ring: BastionRing
var make_topple: Callable

var _statues: Array[Statue] = []
var _army: ArmySim
var _center: Vector3
var _radius: float = 4.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_army = ArmySim.find(self)
	if _army == null:
		queue_free()
		return
	_army.fell.connect(_on_fell)


func count_standing() -> int:
	return _statues.filter(func(one: Statue) -> bool: return one.fall < 0.0).size()


func _physics_process(delta: float) -> void:
	var is_open: bool = is_instance_valid(ring) and ring.left > 0.0
	if is_open:
		_center = ring.global_position
		_radius = ring.radius
	if not is_open or (ring.follows and count_standing() >= MOST):
		for one in _statues:
			one.fall = maxf(one.fall, 0.0)
	for n in range(_statues.size() - 1, -1, -1):
		if not _step(_statues[n], delta):
			_statues[n].visual.queue_free()
			_statues.remove_at(n)
	if not is_open and _statues.is_empty():
		queue_free()


func _on_fell(summon: Summon, grave: Grave) -> void:
	if grave == null or not is_instance_valid(ring) or ring.left <= 0.0 or count_standing() >= MOST:
		return
	if RiftSpots.flat_distance(summon.position, ring.global_position) > ring.radius:
		return
	var one: Statue = Statue.new()
	one.way = _find_way(RiftSpots.flat(summon.position - ring.global_position))
	one.unit = grave.unit
	one.is_great = grave.is_great
	one.visual = ForceLook.make_visual(MannequinMesh.build(MannequinSpec.ALL_PARTS), ForceLook.stone())
	add_child(one.visual)
	_statues.append(one)
	# Its grave waits until it has fallen.
	grave.closing = 0.0
	AegisFx.streak(self, summon.position, ring.global_position + one.way * ring.radius)
	Sfx.play(&"raise", -8.0)


## The free place on the edge nearest to where it fell.
func _find_way(offset: Vector3) -> Vector3:
	var wanted: Vector3 = offset.normalized() if offset.length() > 0.1 else Vector3.FORWARD
	var best: Vector3 = wanted
	var best_dot: float = -2.0
	for n in MOST:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * (n + 0.5) / MOST)
		var is_taken: bool = _statues.any(func(one: Statue) -> bool: return one.fall < 0.0 and one.way.dot(way) > 0.95)
		if not is_taken and way.dot(wanted) > best_dot:
			best_dot = way.dot(wanted)
			best = way
	return best


## False once it is gone.
func _step(one: Statue, delta: float) -> bool:
	one.age += delta
	var angle: float = 0.0
	if one.fall < 0.0:
		one.foot = RiftSpots.on_floor(HordeSim.find(self), _center + one.way * _radius)
	else:
		var before: float = one.fall
		one.fall += delta
		angle = minf(one.fall / _FALL_TIME, 1.0)
		angle = angle * angle * PI * 0.49
		if before < _FALL_TIME and one.fall >= _FALL_TIME:
			_crash(one)
	var up: Vector3 = Vector3.UP * cos(angle) + one.way * sin(angle)
	var side: Vector3 = one.way.cross(Vector3.UP)
	var sunk: float = 1.0 - minf(one.age / _RISE_TIME, 1.0) + maxf(one.fall - _FALL_TIME - _LIE_TIME * 0.6, 0.0) * 1.5
	one.visual.global_transform = Transform3D(Basis(side, up, side.cross(up)) * Basis.from_scale(Vector3.ONE * _SIZE), one.foot + Vector3.DOWN * sunk * 1.6 + Vector3.UP * sin(angle) * 0.25)
	return one.fall < _FALL_TIME + _LIE_TIME


func _crash(one: Statue) -> void:
	Hits.strip(self, one.foot, one.foot + one.way * _LENGTH, _HALF_WIDTH, make_topple.call(), one.way)
	_army.graves.add(one.foot + one.way * _LENGTH * 0.6, one.unit, one.is_great)
	DustClouds.puff(self, one.foot + one.way * _LENGTH * 0.6, 1.0)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"impact", -6.0)
