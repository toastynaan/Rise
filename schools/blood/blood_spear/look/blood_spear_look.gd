class_name BloodSpearLook
extends Node3D
## How a Blood Spear looks: a long head of hard blood with barbs, and behind it a
## tail of three strings that wind around each other and fray. Visual only.
##
##   var look: BloodSpearLook = BloodSpearLook.make(1.0)
##   add_child(look)
##   look.fly(velocity)        every tick. It points along -Z of its parent
##   look.let_go()             the spear is gone: its tail stays and tears
##
##   BloodSpearLook.make_spear()   one that stands still, without a tail

const _CRYSTAL: Shader = preload("res://schools/blood/shared/crystal.gdshader")
## Where the tail is tied to the head, how long it is and half its width, for size 1.
const _NECK: float = 0.4
const _TAIL_LENGTH: float = 3.6
const _TAIL_WIDTH: float = 0.12
const _SHED_GAP: float = 0.55

static var _material: ShaderMaterial

var size: float = 1.0

var _tail: BloodTail
var _velocity: Vector3 = Vector3.ZERO
var _next_shed: float = 0.8


static func make(with_size: float) -> BloodSpearLook:
	var look: BloodSpearLook = BloodSpearLook.new()
	look.size = with_size
	return look


static func make_spear() -> Node3D:
	var spear: Node3D = Node3D.new()
	spear.add_child(_make_head())
	var shaft: CylinderMesh = CylinderMesh.new()
	shaft.top_radius = 0.0
	shaft.bottom_radius = 0.06
	shaft.height = 1.1
	shaft.radial_segments = 8
	shaft.rings = 10
	shaft.cap_bottom = false
	var visual: MeshInstance3D = BloodLook.make_visual(shaft, BloodLook.liquid(0.03, 0.02, 0.4))
	visual.rotation.x = PI * 0.5
	visual.position.z = 0.9
	spear.add_child(visual)
	return spear


## The paint of everything that is hard blood.
static func get_crystal() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = _CRYSTAL
	return _material


static func _make_head() -> MeshInstance3D:
	return BloodLook.make_visual(BloodCrystal.get_spear_head(), get_crystal())


func _ready() -> void:
	var head: MeshInstance3D = _make_head()
	head.scale = Vector3.ONE * size
	head.rotation.z = randf() * TAU
	head.set_instance_shader_parameter("heat", 1.0)
	add_child(head)
	_tail = BloodTail.pull(_TAIL_WIDTH * size, _TAIL_LENGTH * size, 3)
	_tail.tied_at = Vector3.BACK * _NECK * size
	add_child(_tail)


func fly(velocity: Vector3) -> void:
	_velocity = velocity


func let_go() -> void:
	if is_instance_valid(_tail):
		_tail.let_go()


## Wisps and drops that tear off the tail.
func _process(_delta: float) -> void:
	var shed: BloodShed = BloodShed.of(self)
	var neck: Vector3 = get_global_transform_interpolated().origin
	while _next_shed < _tail.get_flown() and _velocity.length() > 5.0:
		_next_shed += _SHED_GAP * randf_range(0.6, 1.4)
		var way: Vector3 = _velocity.normalized()
		var aside: Vector3 = way.cross(Vector3.UP).normalized().rotated(way, randf() * TAU)
		var place: Vector3 = neck - way * randf_range(0.4, 2.0) * size
		if randf() < 0.6:
			shed.strings.add(place, _velocity * 0.3 + aside * randf_range(1.0, 3.5), randf_range(0.018, 0.035) * size)
		else:
			shed.drops.add(place, _velocity * 0.2 + aside * randf_range(1.0, 4.0), randf_range(0.02, 0.04) * size)
