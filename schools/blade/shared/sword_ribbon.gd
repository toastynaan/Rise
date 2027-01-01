class_name SwordRibbon
extends MeshInstance3D
## The sheet of bright air behind a sword that swings through the air. Visual only.
##
##   var ribbon: SwordRibbon = SwordRibbon.make(school)
##   add_child(ribbon)
##   ribbon.begin()               a new swing, not joined to the last
##   ribbon.add(point, guard)     while it swings, as often as it takes to be round
##
## It stays where the sword was, and is gone a moment later.

const _SHADER: Shader = preload("res://schools/blade/shared/sword_ribbon.gdshader")
const _SECONDS: float = 0.22
const _MOST: int = 64

var _points: PackedVector3Array = PackedVector3Array()
var _guards: PackedVector3Array = PackedVector3Array()
var _times: PackedFloat32Array = PackedFloat32Array()
## 1 where a new swing begins.
var _begins: PackedByteArray = PackedByteArray()
var _is_new: bool = true
var _clock: float = 0.0
var _sheet: ImmediateMesh = ImmediateMesh.new()


static func make(school: int) -> SwordRibbon:
	var ribbon: SwordRibbon = SwordRibbon.new()
	ribbon.material_override = BladePaint.make(_SHADER, school)
	return ribbon


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _sheet


func begin() -> void:
	_is_new = true


## `early` is how long ago the sword was there, for places between two ticks.
func add(point: Vector3, guard: Vector3, early: float = 0.0) -> void:
	_points.append(point)
	_guards.append(guard)
	_times.append(_clock - early)
	_begins.append(int(_is_new))
	_is_new = false
	if _times.size() > _MOST:
		_drop_first()


func _process(delta: float) -> void:
	_clock += delta
	while not _times.is_empty() and _clock - _times[0] > _SECONDS:
		_drop_first()
	_sheet.clear_surfaces()
	var first: int = 0
	for n in range(1, _times.size() + 1):
		if n == _times.size() or _begins[n] == 1:
			_draw_swing(first, n)
			first = n


## The places from `first` up to `end`, without it.
func _draw_swing(first: int, end: int) -> void:
	if end - first < 2:
		return
	_sheet.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for n in range(first, end):
		var age: float = (_clock - _times[n]) / _SECONDS
		_sheet.surface_set_uv(Vector2(age, 0.0))
		_sheet.surface_add_vertex(_points[n])
		_sheet.surface_set_uv(Vector2(age, 1.0))
		_sheet.surface_add_vertex(_guards[n])
	_sheet.surface_end()


func _drop_first() -> void:
	_points.remove_at(0)
	_guards.remove_at(0)
	_times.remove_at(0)
	_begins.remove_at(0)
