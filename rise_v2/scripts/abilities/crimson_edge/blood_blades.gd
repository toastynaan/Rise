class_name BloodBlades
extends RefCounted
## Blade Orbit's Crimson Edge form. Each enemy the circle kills adds a
## blade of its blood to the circle, for a few seconds and up to six. They
## stand between the steel ones, cut as they do, and open wounds.
##
## Made by blade_orbit.gd, which calls step() on every tick.

const MOST: int = 6
const LIFETIME: float = 5.0
const _HEIGHT: float = 1.0
## The blades of blood turn this much faster than the steel ones.
const _PACE: float = 1.25
const _GROW_TIME: float = 0.18

var _orbit: Node3D
## The blade in each of the six places on the circle, or null.
var _blades: Array[OrbitBlade] = []
var _left: PackedFloat32Array = PackedFloat32Array()
var _angle: float = 0.0


func _init(orbit: Node3D) -> void:
	_orbit = orbit
	_blades.resize(MOST)
	_left.resize(MOST)


## Adds a blade. When the circle is full, the oldest lasts longer instead.
func add() -> void:
	var oldest: int = 0
	for n in MOST:
		# Every other place first, so a few blades are spread out.
		var slot: int = (n * 2) % MOST + (n * 2) / MOST
		if _blades[slot] == null:
			_left[slot] = LIFETIME
			_blades[slot] = _make_blade()
			return
		if _left[slot] < _left[oldest]:
			oldest = slot
	_left[oldest] = LIFETIME


func get_count() -> int:
	return MOST - _blades.count(null)


## `cut_along(angle)` cuts from the player out to the circle. It is not
## called while `is_busy`, when the circle cuts in another way.
func step(center: Vector3, radius: float, spin: float, reach: float, is_busy: bool, delta: float, cut_along: Callable) -> void:
	_angle += spin * _PACE * delta
	for n in MOST:
		if _blades[n] == null:
			continue
		_left[n] -= delta
		if _left[n] <= 0.0:
			_melt(n)
			continue
		var angle: float = _angle + TAU * n / MOST
		_blades[n].ride(center + Vector3.UP * _HEIGHT, radius, angle, 1.0)
		_blades[n].cut_wait -= delta
		if _blades[n].cut_wait <= 0.0 and not is_busy:
			_blades[n].cut_wait = 2.0 * reach / maxf(spin * _PACE * radius, 1.0)
			cut_along.call(angle)


## Lets go of every blade at once.
func clear() -> void:
	for n in MOST:
		if _blades[n] != null:
			_melt(n)


func _make_blade() -> OrbitBlade:
	var blade: OrbitBlade = OrbitBlade.new()
	blade.is_blood = true
	_orbit.add_child(blade)
	blade.grow(_GROW_TIME)
	return blade


## The blade falls to the floor as blood.
func _melt(n: int) -> void:
	var place: Vector3 = _blades[n].global_position
	BloodFx.spray(_orbit, place, Vector3.DOWN, 0.8)
	SpilledBlood.of(_orbit).spill(place, 0.0)
	_blades[n].queue_free()
	_blades[n] = null
