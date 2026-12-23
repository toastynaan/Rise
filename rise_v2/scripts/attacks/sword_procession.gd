class_name SwordProcession
extends Node3D
## Swords that trail behind the player along the path they ran, and cut
## whatever chases them.
##
## Made by Phantom Blades at Mythic. add_sword() makes the line longer and
## scatter() sends every sword outward.

const MOST_SWORDS: int = 20
## Meters between two swords, and between two noted points of the path.
const _GAP: float = 0.8
const _POINT_GAP: float = 0.4
const _HEIGHT: float = 1.1
const _FIRST_GAP: float = 1.2
const _CUT_AGAIN: float = 0.7
const _CUT_EVERY_TICKS: int = 6
const _SCATTER_DISTANCE: float = 9.0

## Makes a finished HitInfo for one cut.
var make_cut: Callable
var half_width: float = 0.7

## Where the player ran, newest first.
var _path: PackedVector3Array = PackedVector3Array()
var _swords: Array[MeshInstance3D] = []
var _cuts: CutOnce = CutOnce.new()
var _tick: int = 0


func _ready() -> void:
	top_level = true
	_cuts.again_after = _CUT_AGAIN


func add_sword() -> void:
	if _swords.size() >= MOST_SWORDS:
		return
	var sword: MeshInstance3D = SwordMesh.make_phantom()
	sword.top_level = true
	add_child(sword)
	_swords.append(sword)


func get_count() -> int:
	return _swords.size()


## Every sword flies out from `center` and is gone.
func scatter(center: Vector3) -> void:
	for n in _swords.size():
		var direction: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _swords.size())
		var from: Vector3 = center + direction * 0.6 + Vector3.UP * _HEIGHT
		FlyingSword.launch(Level.of(self), from, direction, _SCATTER_DISTANCE, half_width, make_cut.call())
		_swords[n].queue_free()
	_swords.clear()


## Moves the line along. Call once per physics tick.
func follow(place: Vector3) -> void:
	if _path.is_empty() or _path[0].distance_to(place) >= _POINT_GAP:
		_path.insert(0, place)
	var most_points: int = ceili((_FIRST_GAP + MOST_SWORDS * _GAP) / _POINT_GAP) + 2
	if _path.size() > most_points:
		_path.resize(most_points)
	_tick += 1
	for n in _swords.size():
		var at: float = (_FIRST_GAP + n * _GAP) / _POINT_GAP
		var point: int = mini(int(at), _path.size() - 1)
		var ahead: int = maxi(point - 1, 0)
		var goal: Vector3 = _path[point] + Vector3.UP * (_HEIGHT + 0.12 * sin(_tick * 0.08 + n))
		var sword: MeshInstance3D = _swords[n]
		if not sword.has_meta(&"placed"):
			sword.set_meta(&"placed", true)
			sword.global_position = goal
		sword.global_position = sword.global_position.lerp(goal, 0.25)
		var way: Vector3 = _path[ahead] - _path[point]
		if way.length_squared() > 0.01:
			sword.look_at(sword.global_position + way, Vector3.UP)
	if _tick % _CUT_EVERY_TICKS == 0 and not _swords.is_empty():
		_cut_chasers()


## The line cuts in stretches of a few swords, to keep the searches few.
func _cut_chasers() -> void:
	var hit: HitInfo = make_cut.call()
	for n in range(0, _swords.size(), 3):
		var from: Vector3 = _swords[n].global_position
		var to: Vector3 = _swords[mini(n + 2, _swords.size() - 1)].global_position
		_cuts.strip(self, from, to, half_width, hit, Vector3.ZERO)
