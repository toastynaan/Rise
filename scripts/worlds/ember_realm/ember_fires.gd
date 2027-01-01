class_name EmberFires
extends MultiMeshInstance3D
## The fires of one piece, in one batch. A fire can burn on something that
## breaks: it falls with it, and goes on burning low in the rubble.
##
##   var fires: EmberFires = EmberFires.new()
##   fires.light(Vector3(4, 9, 2), 2.0, 3.4, crown)
##   world.add(fires, "Fires")

const _FLAME: Shader = preload("res://shaders/ember_flame.gdshader")
## How low and how wide it burns in the rubble.
const _RUBBLE: Vector2 = Vector2(0.9, 0.55)

static var _material: ShaderMaterial
static var _card: QuadMesh

var _places: PackedVector3Array = PackedVector3Array()
var _sizes: PackedVector2Array = PackedVector2Array()
var _bearers: Array[BreakPiece] = []
var _offsets: PackedVector3Array = PackedVector3Array()


## `bearer` is what it burns on, or null for the ground.
func light(place: Vector3, width: float, height: float, bearer: BreakPiece = null) -> void:
	_places.append(place)
	_sizes.append(Vector2(width, height))
	_bearers.append(bearer)
	_offsets.append(Vector3.ZERO)


func _ready() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = _FLAME
		_card = QuadMesh.new()
		_card.size = Vector2.ONE
		_card.center_offset = Vector3(0.0, 0.5, 0.0)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _card
	multimesh.instance_count = _places.size()
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _places.size():
		_show(n)
		if _bearers[n] == null:
			continue
		_offsets[n] = _places[n] - _bearers[n].position
		if _bearers.find(_bearers[n]) == n:
			_bearers[n].broken.connect(_settle_on.bind(_bearers[n]))


## Only a few of them ever move, and only while something falls.
func _process(_delta: float) -> void:
	for n in _places.size():
		if _bearers[n] == null:
			continue
		var place: Vector3 = _bearers[n].position + _offsets[n]
		if not place.is_equal_approx(_places[n]):
			_places[n] = place
			_show(n)


## `bearer` has broken. Everything that burnt on it burns on the ground now.
func _settle_on(bearer: BreakPiece) -> void:
	for n in _places.size():
		if _bearers[n] == bearer:
			_settle(n)


func _settle(n: int) -> void:
	_places[n] = Vector3(_places[n].x, _bearers[n].position.y, _places[n].z)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and horde.nav.ground != null:
		_places[n].y = horde.nav.ground.get_height(_places[n])
	_sizes[n] *= _RUBBLE
	_bearers[n] = null
	_show(n)


func _show(n: int) -> void:
	multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(_sizes[n].x, _sizes[n].y, _sizes[n].x)), _places[n]))
