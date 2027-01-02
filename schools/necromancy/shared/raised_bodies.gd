class_name RaisedBodies
extends RefCounted
## The bodies of the player's dead. The base ones are a warrior of bare bones, a hooded
## archer and a rogue with a burning face (art_source/necromancy/raised.py). Four have a
## name: Corvane the knight, Urgan the barbarian, Vesk with two blades and Ossian the
## mage (art_source/necromancy/named.py).
##
##   RaisedBodies.get_mesh(RaisedBodies.Body.ARCHER)
##   RaisedBodies.make_material(RaisedBodies.Body.ARCHER, {"rim": 0.8})
##
## ArmyRenderer draws them. SummonLooks says which look wears which. How each one
## holds itself is in _POSES. The names are uniforms of raised_body.gdshader.

enum Body { NONE = -1, WARRIOR, ARCHER, ROGUE, KNIGHT, BARBARIAN, BLADE, MAGE }

const _SHADER: Shader = preload("res://schools/necromancy/shared/raised_body.gdshader")
const _KINDS: Array[String] = [
	"res://schools/necromancy/raise_warrior/warrior_body.tres",
	"res://schools/necromancy/raise_archer/archer_body.tres",
	"res://schools/necromancy/raise_rogue/rogue_body.tres",
	"res://schools/necromancy/named/corvane_body.tres",
	"res://schools/necromancy/named/urgan_body.tres",
	"res://schools/necromancy/named/vesk_body.tres",
	"res://schools/necromancy/named/ossian_body.tres",
]
## What the vertices of a carried thing are marked with. See raised_body.gdshader.
const _CARRIED: int = 7
## The name of the place in the Blender file where the right hand is.
const _HAND_NAME: String = "hand"

const _POSES: Array[Dictionary] = [
	# The sword leans on the right shoulder.
	{"strike_kind": 0, "right_lift": 0.1, "right_bend": 1.85, "left_lift": -0.05, "left_bend": 0.55, "arm_spread": 0.16, "arm_swing": 0.32, "crouch": 0.07},
	{"strike_kind": 1, "right_lift": -0.1, "right_bend": 0.8, "left_lift": 0.15, "left_bend": 0.95, "arm_spread": 0.14, "arm_swing": 0.28, "crouch": 0.04, "flop": 0.2},
	# Low, with both knives ahead of it.
	{"strike_kind": 2, "right_lift": -0.35, "right_bend": 1.35, "left_lift": -0.35, "left_bend": 1.35, "arm_spread": 0.3, "arm_swing": 0.25, "crouch": 0.2, "leg_swing": 0.95, "flop": 0.26},
	# The great sword lies on his shoulder, and the other hand is never far from it.
	{"strike_kind": 3, "wrist": 1.3, "right_lift": 0.32, "right_bend": 1.95, "left_lift": 0.1, "left_bend": 0.75, "arm_spread": 0.14, "arm_swing": 0.2, "crouch": 0.05, "leg_swing": 0.62, "hop": 0.03, "flop": 0.2},
	# Bent over, the blade low beside him and the claws open.
	{"strike_kind": 3, "wrist": 0.75, "right_lift": -0.12, "right_bend": 0.42, "left_lift": 0.08, "left_bend": 0.6, "arm_spread": 0.2, "arm_swing": 0.34, "crouch": 0.13, "leg_swing": 0.7, "hop": 0.07, "flop": 0.16},
	{"strike_kind": 4, "wrist": 1.25, "right_lift": -0.3, "right_bend": 1.15, "left_lift": 0.25, "left_bend": 1.35, "arm_spread": 0.34, "arm_swing": 0.22, "crouch": 0.2, "leg_swing": 1.05, "flop": 0.3},
	# He glides. Nothing but the robe moves.
	{"strike_kind": 5, "right_lift": 1.1, "right_bend": 1.0, "left_lift": 0.5, "left_bend": 1.08, "arm_spread": 0.3, "arm_swing": 0.05, "crouch": 0.0, "leg_swing": 0.0, "knee_bend": 0.0, "hop": 0.015, "flop": 0.2},
]

const _SIZES: Array[float] = [0.95, 0.95, 1.0, 1.25, 1.55, 1.1, 1.2]

static var _meshes: Dictionary[int, ArrayMesh] = {}


## How large it is in the game, for a picture.
static func get_shown_size(body: Body) -> float:
	return _SIZES[body]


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
	var joints: Dictionary = get_joints(body)
	for joint: String in joints:
		material.set_shader_parameter(joint, joints[joint])
	for uniforms: Dictionary in [_POSES[body], more]:
		for uniform_name: String in uniforms:
			material.set_shader_parameter(uniform_name, uniforms[uniform_name])
	material.resource_name = kind.resource_path.get_file()
	return material


## Where its joints are, on the right side, in meters from the feet.
static func get_joints(body: Body) -> Dictionary:
	var kind: BodyKind = get_kind(body)
	var scene: Node = kind.model.instantiate()
	var hand: Vector3 = (scene.find_child(_HAND_NAME, true, false) as Node3D).position
	scene.free()
	return {
		"neck": kind.get_anchor(MannequinSpec.Seam.NECK),
		"shoulder": kind.get_anchor(MannequinSpec.Seam.SHOULDER_RIGHT),
		"elbow": kind.get_center(MannequinSpec.Part.ARM_RIGHT),
		"hip": kind.get_anchor(MannequinSpec.Seam.HIP_RIGHT),
		"knee": kind.get_center(MannequinSpec.Part.LEG_RIGHT),
		"hand": hand,
	}
