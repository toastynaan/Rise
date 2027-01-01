class_name FlameCards
extends MultiMeshInstance3D
## Draws many tongues of flame in one batch. Each frame the owner calls
## clear(), add() for every flame, and show_cards().
##
## Visual only. See shaders/flame_card.gdshader.

const _SHADER: Shader = preload("res://shaders/flame_card.gdshader")
const _BODY_SHADER: Shader = preload("res://schools/fire/shared/flame_on_body.gdshader")
const _STRIDE: int = 16

var _buffer: PackedFloat32Array = PackedFloat32Array()
var _capacity: int = 0
var _count: int = 0


static func make(capacity: int) -> FlameCards:
	var cards: FlameCards = FlameCards.new()
	cards._build(capacity)
	return cards


## The same in the look of the Fire school. See schools/fire/shared/.
static func make_fire(capacity: int) -> FlameCards:
	var cards: FlameCards = make(capacity)
	cards.multimesh.mesh.surface_set_material(0, FlameMeshes.make_paint(_BODY_SHADER))
	return cards


func _build(capacity: int) -> void:
	_capacity = capacity
	_buffer.resize(capacity * _STRIDE)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var card: QuadMesh = QuadMesh.new()
	card.center_offset = Vector3(0.0, 0.5, 0.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	card.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = card
	multimesh.instance_count = capacity
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))


func clear() -> void:
	_count = 0


func has_room() -> bool:
	return _count < _capacity


## A flame that stands on `place`. `heat` is 1 for a full fire, `lean`
## bends its tip along the screen, `smoke` is from 0 to 1.
func add(place: Vector3, width: float, height: float, flame_seed: float, heat: float, lean: float = 0.0, smoke: float = 0.0) -> void:
	if _count >= _capacity:
		return
	var at: int = _count * _STRIDE
	_count += 1
	_buffer[at] = width
	_buffer[at + 3] = place.x
	_buffer[at + 5] = height
	_buffer[at + 7] = place.y
	_buffer[at + 10] = 1.0
	_buffer[at + 11] = place.z
	_buffer[at + 12] = flame_seed
	_buffer[at + 13] = heat
	_buffer[at + 14] = lean
	_buffer[at + 15] = smoke


func show_cards() -> void:
	if _count > 0:
		multimesh.buffer = _buffer
	multimesh.visible_instance_count = _count
