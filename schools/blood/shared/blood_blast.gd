class_name BloodBlast
extends MeshInstance3D
## Blood that explodes out of a body: a splash, and heavy globs, drops and strings that fly
## off to all sides. All of it is liquid and round, nothing has a point.
## Visual only.
##
##   BloodBlast.play(self, chest, 1.6)     where it bursts, and how far it reaches
##
## It frees itself.

const _TIME: float = 0.42
## How big it is at last, for each meter of its reach, and never bigger than this, in
## meters.
const _SIZE: float = 1.15
const _BIGGEST: float = 2.6
const _SHADER: Shader = preload("res://schools/blood/shared/burst_card.gdshader")

static var _card: QuadMesh
static var _material: ShaderMaterial

var _reach: float = 1.6


static func play(source: Node, chest: Vector3, reach: float) -> void:
	var blast: BloodBlast = BloodBlast.new()
	blast._reach = reach
	blast.position = chest
	Level.of(source).add_child(blast)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _card == null:
		_card = QuadMesh.new()
		_card.custom_aabb = AABB(Vector3.ONE * -_BIGGEST, Vector3.ONE * _BIGGEST * 2.0)
		_material = ShaderMaterial.new()
		_material.shader = _SHADER
	mesh = _card
	material_override = _material
	set_instance_shader_parameter(&"reach", minf(_reach * _SIZE, _BIGGEST))
	set_instance_shader_parameter(&"seed", randf())
	var tween: Tween = create_tween()
	tween.tween_method(_play, 0.0, 1.0, _TIME)
	tween.tween_callback(queue_free)
	_throw()


func _play(age: float) -> void:
	set_instance_shader_parameter(&"age", age)


func _throw() -> void:
	var shed: BloodShed = BloodShed.of(self)
	var horde: HordeSim = HordeSim.find(self)
	var ground: float = horde.nav.height_at(global_position) + 0.04 if horde != null else -1000.0
	var fast: float = 3.4 + _reach * 2.1
	for n in clampi(roundi(5.0 + _reach * 3.0), 7, 18):
		var way: Vector3 = _pick_way()
		shed.drops.add(global_position + way * 0.35, way * fast * randf_range(0.5, 0.9), randf_range(0.11, 0.19), 0.0, ground)
	for n in clampi(roundi(10.0 + _reach * 5.0), 12, 30):
		var way: Vector3 = _pick_way()
		shed.strings.add(global_position + way * 0.25, way * fast * randf_range(0.7, 1.5), randf_range(0.05, 0.1), 0.0, ground)
	for n in clampi(roundi(8.0 + _reach * 4.0), 10, 26):
		var way: Vector3 = _pick_way()
		shed.drops.add(global_position + way * 0.3, way * fast * randf_range(0.5, 1.1), randf_range(0.07, 0.15), 0.0, ground)
	for n in clampi(roundi(18.0 + _reach * 8.0), 20, 50):
		var way: Vector3 = _pick_way()
		shed.drops.add(global_position + way * 0.3, way * fast * randf_range(0.6, 1.8), randf_range(0.02, 0.055), randf() * 0.05, ground)


## To all sides, and a little more up than down.
func _pick_way() -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), randf_range(-0.35, 1.0), randf_range(-1.0, 1.0)).normalized()
