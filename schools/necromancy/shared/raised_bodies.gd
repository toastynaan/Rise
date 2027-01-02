class_name RaisedBodies
extends RefCounted
## The bodies of the player's dead: a horned warrior, a hooded archer and a rogue
## with a burning face. They are built by art_source/necromancy/raised.py.
##
##   RaisedBodies.get_mesh(RaisedBodies.Body.ARCHER)
##   RaisedBodies.make_material(RaisedBodies.Body.ARCHER, {"rim": 0.8})
##
## ArmyRenderer draws them. SummonLooks says which look wears which. How each one
## holds itself is in _POSES. The names are uniforms of raised_body.gdshader.

enum Body { NONE = -1, WARRIOR, ARCHER, ROGUE }

const _SHADER: Shader = preload("res://schools/necromancy/shared/raised_body.gdshader")
const _KINDS: Array[String] = [
	"res://schools/necromancy/raise_warrior/warrior_body.tres",
	"res://schools/necromancy/raise_archer/archer_body.tres",
	"res://schools/necromancy/raise_rogue/rogue_body.tres",
]
## What the vertices of a carried thing are marked with. See raised_body.gdshader.
const _CARRIED: int = 7
const _HAND_BELOW_ELBOW: float = 0.34

const _POSES: Array[Dictionary] = [
	# The sword leans on the right shoulder.
	{"strike_kind": 0, "right_lift": 0.1, "right_bend": 1.85, "left_lift": -0.05, "left_bend": 0.55, "arm_spread": 0.16, "arm_swing": 0.32, "crouch": 0.07},
	{"strike_kind": 1, "right_lift": -0.1, "right_bend": 0.8, "left_lift": 0.15, "left_bend": 0.95, "arm_spread": 0.14, "arm_swing": 0.28, "crouch": 0.04, "flop": 0.2},
	# Low, with both knives ahead of it.
	{"strike_kind": 2, "right_lift": -0.35, "right_bend": 1.35, "left_lift": -0.35, "left_bend": 1.35, "arm_spread": 0.3, "arm_swing": 0.25, "crouch": 0.2, "leg_swing": 0.95, "flop": 0.26},
]

static var _meshes: Dictionary[int, ArrayMesh] = {}


static func get_kind(body: Body) -> BodyKind:
	return load(_KINDS[body]) as BodyKind


## The whole body with what it carries.
static func get_mesh(body: Body) -> ArrayMesh:
	if not _meshes.has(body):
		var kind: BodyKind = get_kind(body)
		var merger: MannequinMesh.Merger = MannequinMesh.Merger.new()
		for part in MannequinSpec.ALL_PARTS:
			merger.add(kind.get_surface(part), part, kind.get_center(part))
		if kind.has_carried():
			merger.add(kind.get_carried_surface(), _CARRIED, kind.get_carried_center())
		_meshes[body] = merger.finish()
	return _meshes[body]


## `more` sets uniforms on top of the pose of that body.
static func make_material(body: Body, more: Dictionary = {}) -> ShaderMaterial:
	var kind: BodyKind = get_kind(body)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	for joint: String in get_joints(body):
		material.set_shader_parameter(joint, get_joints(body)[joint])
	for uniforms: Dictionary in [_POSES[body], more]:
		for uniform_name: String in uniforms:
			material.set_shader_parameter(uniform_name, uniforms[uniform_name])
	material.resource_name = kind.resource_path.get_file()
	return material


## Where its joints are, on the right side, in meters from the feet.
static func get_joints(body: Body) -> Dictionary:
	var kind: BodyKind = get_kind(body)
	var elbow: Vector3 = kind.get_center(MannequinSpec.Part.ARM_RIGHT)
	var hand: Vector3 = elbow + Vector3.DOWN * _HAND_BELOW_ELBOW
	if body == Body.ARCHER:
		# The bow is made around the hand that holds it.
		hand = kind.get_carried_center() * Vector3(-1.0, 1.0, 1.0)
	return {
		"neck": kind.get_anchor(MannequinSpec.Seam.NECK),
		"shoulder": kind.get_anchor(MannequinSpec.Seam.SHOULDER_RIGHT),
		"elbow": elbow,
		"hip": kind.get_anchor(MannequinSpec.Seam.HIP_RIGHT),
		"knee": kind.get_center(MannequinSpec.Part.LEG_RIGHT),
		"hand": hand,
	}
