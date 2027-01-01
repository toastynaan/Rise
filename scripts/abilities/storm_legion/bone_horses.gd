class_name BoneHorses
extends Node3D
## Draws the horses of the Wild Hunt: bodies and legs of bone, each kind in
## one batch. Visual only. Fill it again every frame:
##
##   horses.clear()
##   horses.add(place, yaw, gallop, 1.0)    gallop: how far through its
##                                          stride, in radians
##   horses.show_all()

const _MOST: int = 8
const _HIP: float = 1.02
const _HIPS: Array[Vector3] = [Vector3(0.17, _HIP, -0.62), Vector3(-0.17, _HIP, -0.62), Vector3(0.18, _HIP, 0.62), Vector3(-0.18, _HIP, 0.62)]
## When in the stride each leg swings.
const _BEATS: Array[float] = [0.0, 0.5, PI, PI + 0.5]
const _SWING: float = 0.8

static var _body: Mesh
static var _leg: Mesh

## Set it before adding the node to draw them in something else than bone.
var look: Material

var _bodies: MultiMesh
var _legs: MultiMesh
var _count: int = 0


func _ready() -> void:
	if _body == null:
		_body = _make_body()
		_leg = _make_leg()
	if look == null:
		var bone: ShaderMaterial = ShaderMaterial.new()
		bone.shader = preload("res://shaders/bone_prop.gdshader")
		bone.set_shader_parameter("glow_color", Color(0.45, 0.72, 1.0))
		look = bone
	_bodies = PooledBatch.add_to(self, _body, look, _MOST, true)
	_legs = PooledBatch.add_to(self, _leg, look, _MOST * 4, true)


func clear() -> void:
	_count = 0


func add(place: Vector3, yaw: float, gallop: float, size: float) -> void:
	if _count >= _MOST:
		return
	var rock: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, sin(gallop) * 0.09)
	var root: Transform3D = Transform3D(rock.scaled(Vector3.ONE * maxf(size, 0.02)), place + Vector3.UP * (absf(sin(gallop * 0.5)) * 0.16 - (1.0 - size) * 0.8))
	_bodies.set_instance_transform(_count, root)
	_bodies.set_instance_color(_count, Color(1.0, 1.0, 1.0, 0.5))
	for n in 4:
		var slot: int = _count * 4 + n
		var turn: Basis = Basis(Vector3.RIGHT, sin(gallop + _BEATS[n]) * _SWING)
		_legs.set_instance_transform(slot, root * Transform3D(turn, _HIPS[n]))
		_legs.set_instance_color(slot, Color(1.0, 1.0, 1.0, 0.5))
	_count += 1


func show_all() -> void:
	_bodies.visible_instance_count = _count
	_legs.visible_instance_count = _count * 4


## A horse looks along -Z.
static func _make_body() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	var bone: Color = BoneShapes.BONE
	var old: Color = BoneShapes.OLD_BONE
	pieces.rod(Vector3(0.0, 1.22, 0.75), Vector3(0.0, 1.26, -0.7), 0.075, bone)
	for n in 6:
		var z: float = -0.55 + n * 0.17
		var drop: float = 0.5 - absf(n - 2.0) * 0.04
		for side: float in [-1.0, 1.0]:
			pieces.rod(Vector3(0.0, 1.24, z), Vector3(side * 0.24, 1.1, z), 0.03, bone)
			pieces.rod(Vector3(side * 0.24, 1.1, z), Vector3(side * 0.1, 1.24 - drop, z), 0.03, bone, 0.015)
	pieces.ball(Vector3(0.0, 1.12, 0.66), Vector3(0.23, 0.2, 0.24), old)
	pieces.ball(Vector3(0.0, 1.14, -0.64), Vector3(0.2, 0.22, 0.2), old)
	pieces.rod(Vector3(0.0, 1.24, -0.68), Vector3(0.0, 1.72, -1.05), 0.1, bone, 0.065)
	pieces.ball(Vector3(0.0, 1.78, -1.12), Vector3(0.1, 0.12, 0.15), bone)
	pieces.rod(Vector3(0.0, 1.77, -1.14), Vector3(0.0, 1.55, -1.52), 0.095, bone, 0.055)
	pieces.rod(Vector3(0.0, 1.66, -1.12), Vector3(0.0, 1.49, -1.42), 0.05, old, 0.03)
	for side: float in [-1.0, 1.0]:
		pieces.rod(Vector3(side * 0.05, 1.86, -1.08), Vector3(side * 0.07, 2.0, -1.06), 0.03, bone, 0.0)
	pieces.glow = 1.0
	var light: Color = Color(0.7, 0.88, 1.0)
	for side: float in [-1.0, 1.0]:
		pieces.ball(Vector3(side * 0.085, 1.77, -1.2), Vector3.ONE * 0.032, light)
	# Mane and tail of light.
	for n in 6:
		var foot: Vector3 = Vector3(0.0, 1.32, -0.66).lerp(Vector3(0.0, 1.86, -1.04), n / 5.0)
		pieces.rod(foot, foot + Vector3(0.0, 0.12, 0.3), 0.03, light, 0.0)
	pieces.rod(Vector3(0.0, 1.2, 0.8), Vector3(0.0, 0.95, 1.4), 0.05, light, 0.0)
	pieces.ball(Vector3(0.0, 0.98, -0.1), Vector3(0.09, 0.09, 0.22), light)
	return pieces.commit()


## Hangs down from the hip.
static func _make_leg() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.bone(Vector3.ZERO, Vector3(0.0, -0.48, 0.06), 0.05, BoneShapes.BONE)
	pieces.bone(Vector3(0.0, -0.48, 0.06), Vector3(0.0, -0.9, 0.0), 0.036, BoneShapes.BONE)
	pieces.glow = 0.7
	pieces.rod(Vector3(0.0, -0.9, 0.0), Vector3(0.0, -1.0, -0.03), 0.05, Color(0.6, 0.8, 1.0), 0.08)
	return pieces.commit()
