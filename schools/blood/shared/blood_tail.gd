class_name BloodTail
extends BloodStrand
## The tail of something that flies: a strand that lies where its parent has really
## been, so it bends when the parent does. Visual only.
##
##   add_child(BloodTail.pull(0.12, 3.6))       half its width, its length in meters
##   add_child(BloodTail.pull(0.12, 3.6, 3))    three strings that wind and fray
##   tail.let_go()                              before the parent is freed
##
## With `has_head` it is thickest in front and round there, like a drop.

## Seconds after which a place is forgotten, however slow the parent flies.
const _LONGEST: float = 0.18
## A parent that jumps this far has gone through a portal.
const _JUMP: float = 6.0

var length: float = 2.0
var has_head: bool = false
## Where it is tied to, as the parent sees it.
var tied_at: Vector3 = Vector3.ZERO

var _places: PackedVector3Array = PackedVector3Array()
var _times: PackedFloat32Array = PackedFloat32Array()
var _flown: float = 0.0
var _now: float = 0.0
var _parent: Node3D


static func pull(wide: float, with_length: float, strings: int = 0) -> BloodTail:
	var tail: BloodTail = BloodTail.new()
	tail.half_width = wide
	tail.length = with_length
	tail.material_override = BloodStrand.get_look(strings, 0.6)
	tail.is_smooth = true
	return tail


func _ready() -> void:
	_parent = get_parent() as Node3D
	super()


func let_go(seconds: float = 0.22) -> void:
	_parent = null
	super(seconds)


## Meters that its parent has flown.
func get_flown() -> float:
	return _flown


func _process(delta: float) -> void:
	if _parent == null:
		return
	_now += delta
	var place: Vector3 = _parent.get_global_transform_interpolated() * tied_at
	if not _places.is_empty():
		if place.distance_to(_places[0]) > _JUMP:
			_places.clear()
			_times.clear()
		else:
			_flown += place.distance_to(_places[0])
	_places.insert(0, place)
	_times.insert(0, _now)
	var widths: PackedFloat32Array = PackedFloat32Array([0.0 if has_head else 1.0])
	var along: float = 0.0
	for n in range(1, _places.size()):
		along += _places[n].distance_to(_places[n - 1])
		if along > length or _now - _times[n] > _LONGEST:
			_places.resize(n + 1)
			_times.resize(n + 1)
			widths.append(0.0)
			break
		widths.append(_get_width(along))
	if has_head:
		_show_with_head(widths)
	else:
		show_path(_places, widths, _flown)


func _get_width(along: float) -> float:
	return maxf(1.0 - along / length, 0.0) ** 0.7


## A few more points in front make the head round.
func _show_with_head(widths: PackedFloat32Array) -> void:
	if _places.size() < 2:
		return
	var front: Vector3 = _places[0]
	var back: Vector3 = (_places[1] - front).normalized()
	var points: PackedVector3Array = PackedVector3Array()
	var rounded: PackedFloat32Array = PackedFloat32Array()
	for share: float in [0.0, 0.12, 0.35, 0.7, 1.0]:
		points.append(front + back * share * half_width * 2.4)
		rounded.append(1.25 * sqrt(1.0 - (1.0 - share) ** 2))
	for n in range(1, _places.size()):
		if front.distance_to(_places[n]) > half_width * 3.2:
			points.append(_places[n])
			rounded.append(widths[n])
	show_path(points, rounded, _flown)
