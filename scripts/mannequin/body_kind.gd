class_name BodyKind
extends Resource
## The body of one kind of enemy: its shape, how it moves and how it dies.
##
## Make one .tres per body in resources/enemies/bodies/ and name it in the
## enemy's EnemyType. An enemy without one has the plain mannequin.
##
## The shape comes from a Blender file (art_source/enemies/). It holds seven
## parts, six seams and, if the enemy carries something, that thing. The
## swarm (HordeRenderer), the ragdolls, the flying pieces (GibSim) and the
## cuts (SliceRules) all read it here, so they always match.
##
## Everything is in meters from the feet, for a body of scale 1 that faces -Z.
## The numbers under "Walk" and "Strike" have the names of the uniforms in
## shaders/body.gdshaderinc, which moves the body.

## The names of the parts in the Blender file, in the order of
## MannequinSpec.Part and MannequinSpec.Seam.
const _PART_NAMES: Array[String] = ["pelvis", "chest", "head", "arm_left", "arm_right", "leg_left", "leg_right"]
const _SEAM_NAMES: Array[String] = ["seam_waist", "seam_neck", "seam_shoulder_left", "seam_shoulder_right", "seam_hip_left", "seam_hip_right"]
const _CARRIED_NAME: String = "carried"
const _SHIELD_NAME: String = "shield"
const _MOVES: Array[StringName] = [
	&"arm_swing", &"arm_lift", &"arm_spread", &"arm_flail", &"elbow_bend", &"leg_swing", &"knee_bend",
	&"hop", &"sway", &"nod", &"flop", &"strike_lift", &"strike_both", &"strike_lean", &"flinch",
]
const _PLAIN_SHADER: Shader = preload("res://shaders/mannequin.gdshader")
const _INK_SHADER: Shader = preload("res://shaders/enemy_body.gdshader")
const _PIERCED_SHADER: Shader = preload("res://shaders/enemy_body_pierced.gdshader")
## The radius of a hole through the chest, as a share of how wide the chest is.
const _HOLE_SIZE: float = 0.25

static var _plain: BodyKind

@export var model: PackedScene
## The sizes of the physics shapes, by part. See MannequinSpec.PART_SIZES.
@export var hit_sizes: Array[Vector3] = MannequinSpec.PART_SIZES
## The part that holds what it carries.
@export var carried_by: MannequinSpec.Part = MannequinSpec.Part.ARM_RIGHT

@export_group("Walk")
## Angles are in radians, distances in meters.
@export var arm_swing: float = 0.75
## How far forward the arms are held while it walks.
@export var arm_lift: float = 0.0
@export var arm_spread: float = 0.0
## How wildly the arms are thrown out to the sides.
@export var arm_flail: float = 0.0
@export var elbow_bend: float = 0.0
@export var leg_swing: float = 0.75
@export var knee_bend: float = 0.0
@export var hop: float = 0.0
@export var sway: float = 0.0
@export var nod: float = 0.0
## How far loose parts swing, such as ears and rags.
@export var flop: float = 0.0

@export_group("Strike")
## How far the arm goes up before a blow.
@export var strike_lift: float = 0.0
## 0 strikes with the right arm only, 1 with both.
@export_range(0.0, 1.0) var strike_both: float = 0.0
@export var strike_lean: float = 0.0
## How far the body jerks back when it is hit.
@export var flinch: float = 0.0

@export_group("Death")
## A body that is hit this much too hard comes apart at every joint. 1 is
## normal, less comes apart sooner. See DeathDirector.burst_overkill.
@export var toughness: float = 1.0
## How far the dead fly. 1 is normal.
@export var flight: float = 1.0
## What it bleeds: stone dust, embers, starlight. Clear is red blood.
@export var blood: Color = Color(0.0, 0.0, 0.0, 0.0)

var _centers: Array[Vector3] = []
var _anchors: Array[Vector3] = []
## The mesh arrays of each part. The carried thing comes last, if any.
var _surfaces: Array[Array] = []
var _carried_center: Vector3 = Vector3.ZERO
## The mesh arrays of the shield it holds in front of itself. Empty if none.
var _shield: Array = []
var _shield_center: Vector3 = Vector3.ZERO


## The body of an enemy type. The mannequin for a boss, a summon (null) or a
## type without a body of its own.
static func of(type: EnemyType) -> BodyKind:
	if type == null or type.body == null:
		return plain()
	return type.body


## The mannequin, as MannequinSpec describes it.
static func plain() -> BodyKind:
	if _plain == null:
		_plain = BodyKind.new()
	return _plain


func is_plain() -> bool:
	return model == null


func get_center(part: int) -> Vector3:
	_read()
	return _centers[part]


func get_anchor(seam: int) -> Vector3:
	_read()
	return _anchors[seam]


func get_carried_center() -> Vector3:
	_read()
	return _carried_center


func has_carried() -> bool:
	_read()
	return _surfaces.size() > MannequinSpec.PART_COUNT


## The mesh arrays of one part, around its own middle.
func get_surface(part: int) -> Array:
	_read()
	return _surfaces[part]


## The mesh arrays of what it carries, around its own middle.
func get_carried_surface() -> Array:
	_read()
	return _surfaces[MannequinSpec.PART_COUNT]


func has_shield() -> bool:
	_read()
	return not _shield.is_empty()


func get_shield_surface() -> Array:
	_read()
	return _shield


func get_shield_center() -> Vector3:
	_read()
	return _shield_center


## A collision shape for one part, for a body of the given scale.
func make_shape(part: int, body_scale: float) -> Shape3D:
	return MannequinSpec.make_shape(MannequinSpec.PART_SHAPES[part], hit_sizes[part] * body_scale)


## A material that draws and moves this body. With `can_have_hole` it also shows the
## hole that a shot leaves in the chest of the dead. See DeathInfo.bore.
func make_material(can_have_hole: bool = false) -> ShaderMaterial:
	_read()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.set_shader_parameter("hit_mids", SchoolPaint.to_linear(SchoolPaint.MID))
	material.set_shader_parameter("hit_cores", SchoolPaint.to_linear(SchoolPaint.CORE))
	if is_plain():
		material.shader = _PLAIN_SHADER
		return material
	material.shader = _PIERCED_SHADER if can_have_hole else _INK_SHADER
	if can_have_hole:
		material.set_shader_parameter("hole_size", hit_sizes[MannequinSpec.Part.CHEST].x * _HOLE_SIZE)
	for move in _MOVES:
		material.set_shader_parameter(move, get(move))
	material.set_shader_parameter("has_shield", has_shield())
	if blood.a > 0.0:
		material.set_shader_parameter("blood_color", blood)
	material.set_shader_parameter("neck", _anchors[MannequinSpec.Seam.NECK])
	material.set_shader_parameter("shoulder", _anchors[MannequinSpec.Seam.SHOULDER_RIGHT])
	material.set_shader_parameter("hip", _anchors[MannequinSpec.Seam.HIP_RIGHT])
	material.set_shader_parameter("elbow", _get_middle(MannequinSpec.Part.ARM_RIGHT))
	material.set_shader_parameter("knee", _get_middle(MannequinSpec.Part.LEG_RIGHT))
	return material


## An arm or a leg bends at its own middle.
func _get_middle(part: int) -> Vector3:
	return _centers[part]


func _read() -> void:
	if not _centers.is_empty():
		return
	if is_plain():
		_centers.assign(MannequinSpec.PART_CENTERS)
		_anchors.assign(MannequinSpec.SEAM_ANCHORS)
		for part in MannequinSpec.PART_COUNT:
			_surfaces.append(MannequinSpec.make_part_mesh(part).get_mesh_arrays())
		return
	var scene: Node = model.instantiate()
	for part_name in _PART_NAMES:
		var part: MeshInstance3D = scene.find_child(part_name, true, false) as MeshInstance3D
		_centers.append(part.position)
		_surfaces.append(part.mesh.surface_get_arrays(0))
	for seam_name in _SEAM_NAMES:
		_anchors.append((scene.find_child(seam_name, true, false) as Node3D).position)
	var carried: MeshInstance3D = scene.find_child(_CARRIED_NAME, true, false) as MeshInstance3D
	if carried != null:
		_carried_center = carried.position
		_surfaces.append(carried.mesh.surface_get_arrays(0))
	var shield: MeshInstance3D = scene.find_child(_SHIELD_NAME, true, false) as MeshInstance3D
	if shield != null:
		_shield_center = shield.position
		_shield = shield.mesh.surface_get_arrays(0)
	scene.free()
