class_name GiantArmBones
extends Node3D
## The bones of a GiantArm: an upper arm, a forearm of two bones and a hand
## whose fingers close. pose() bends it so that the palm is at a point.
##
## Visual only. Built from simple shapes. See MeshPieces.

const _UPPER: float = 4.6
const _FORE: float = 3.9
## From the wrist to the middle of the palm.
const _PALM: float = 0.95
## The shoulder lies this deep.
const _SHOULDER: Vector3 = Vector3(0.0, -1.3, 0.0)
const _FINGERS: int = 4
## How far an open and a closed finger bends at each joint, in radians.
const _OPEN: float = 0.12
const _CLOSED: float = 1.25
const _THUMB: int = 4
## Darker than small bones: so much of it would glare.
const _PALE: Color = Color(0.5, 0.44, 0.33)
const _DARK: Color = Color(0.38, 0.32, 0.24)

var _upper: MeshInstance3D
var _fore: MeshInstance3D
var _hand: Node3D
var _roots: Array[Node3D] = []
var _tips: Array[Node3D] = []

static var _material: ShaderMaterial
static var _meshes: Array[Mesh] = []


func _ready() -> void:
	if _meshes.is_empty():
		_meshes = [_make_upper(), _make_forearm(), _make_palm(), _make_finger(0.95, 0.17), _make_finger(0.8, 0.13)]
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/bone_prop.gdshader")
		_material.set_shader_parameter("shine_strength", 0.16)
	_upper = _add(self, _meshes[0])
	_fore = _add(self, _meshes[1])
	_hand = Node3D.new()
	add_child(_hand)
	_add(_hand, _meshes[2])
	for n in _FINGERS:
		_add_finger(Vector3(-0.66 + 0.44 * n, 1.55 - 0.1 * absf(n - 1.4), 0.0), 0.12 * (1.5 - n))
	_add_finger(Vector3(0.75, 0.55, 0.0), -0.75)


## Puts the palm at `palm`, seen from this node. `grip` closes the hand,
## from 0 to 1. `toward` is the flat way the arm bends over.
func pose(palm: Vector3, grip: float, toward: Vector3) -> void:
	var reach: Vector3 = palm - _SHOULDER
	var fore: float = _FORE + _PALM
	var length: float = clampf(reach.length(), 0.6, _UPPER + fore - 0.02)
	var along: Vector3 = reach.normalized()
	# The elbow points up and away from what it reaches for.
	var bend: Vector3 = Vector3.UP - toward.normalized() * 0.7
	bend = (bend - along * bend.dot(along)).normalized()
	var before: float = (_UPPER * _UPPER - fore * fore + length * length) / (2.0 * length)
	var elbow: Vector3 = _SHOULDER + along * before + bend * sqrt(maxf(_UPPER * _UPPER - before * before, 0.0))
	var end: Vector3 = _SHOULDER + along * length
	var down: Vector3 = (end - elbow).normalized()
	var turn: Basis = _face(down, toward)
	_upper.transform = Transform3D(_face((elbow - _SHOULDER).normalized(), toward), _SHOULDER)
	_fore.transform = Transform3D(turn, elbow)
	_hand.transform = Transform3D(turn, elbow + down * _FORE)
	for n in _roots.size():
		var closed: float = _CLOSED if n != _THUMB else _CLOSED * 0.8
		_roots[n].rotation.x = -lerpf(_OPEN - 0.3, closed, grip)
		_tips[n].rotation.x = -lerpf(_OPEN + 0.35, closed, grip)


## The middle of the palm, seen from the arm.
func get_palm() -> Vector3:
	return position + _hand.transform * Vector3(0.0, _PALM, -0.5)


## Up runs along the bone, and the palm looks back at the arm.
func _face(up: Vector3, toward: Vector3) -> Basis:
	var side: Vector3 = up.cross(toward.normalized())
	if side.length_squared() < 0.001:
		side = Vector3.RIGHT
	side = side.normalized()
	return Basis(side, up, side.cross(up))


func _add(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material
	parent.add_child(visual)
	return visual


func _add_finger(place: Vector3, lean: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = place
	root.rotation_order = EULER_ORDER_ZXY
	root.rotation.z = lean
	_hand.add_child(root)
	_add(root, _meshes[3])
	var tip: Node3D = Node3D.new()
	tip.position.y = 0.95
	root.add_child(tip)
	_add(tip, _meshes[4])
	_roots.append(root)
	_tips.append(tip)


static func _make_upper() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.rod(Vector3.ZERO, Vector3(0.08, _UPPER * 0.5, 0.0), 0.46, _DARK, 0.3)
	pieces.rod(Vector3(0.08, _UPPER * 0.5, 0.0), Vector3(0.0, _UPPER, 0.0), 0.3, _DARK, 0.42)
	for side: float in [-1.0, 1.0]:
		pieces.ball(Vector3(0.27 * side, _UPPER, 0.0), Vector3(0.36, 0.42, 0.44), _PALE)
	_add_cracks(pieces, _UPPER, 0.33)
	return pieces.commit()


static func _make_forearm() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	for side: float in [-1.0, 1.0]:
		pieces.rod(Vector3(0.16 * side, 0.0, 0.0), Vector3(0.33 * side, _FORE * 0.5, 0.0), 0.25, _PALE, 0.17)
		pieces.rod(Vector3(0.33 * side, _FORE * 0.5, 0.0), Vector3(0.24 * side, _FORE, 0.0), 0.17, _PALE, 0.24)
		pieces.ball(Vector3(0.22 * side, _FORE, 0.0), Vector3(0.3, 0.26, 0.3), _PALE)
	pieces.ball(Vector3(0.0, 0.0, 0.0), Vector3(0.4, 0.34, 0.4), _DARK)
	return pieces.commit()


## The wrist, and one long bone for each finger with gaps between.
static func _make_palm() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	for n in 3:
		pieces.ball(Vector3(-0.34 + 0.34 * n, 0.16, 0.0), Vector3(0.25, 0.22, 0.24), _DARK)
	for n in _FINGERS:
		var end: Vector3 = Vector3(-0.66 + 0.44 * n, 1.55 - 0.1 * absf(n - 1.4), 0.0)
		pieces.bone(Vector3(-0.36 + 0.24 * n, 0.3, 0.0), end, 0.15, _PALE)
	pieces.bone(Vector3(0.38, 0.2, 0.0), Vector3(0.75, 0.55, 0.0), 0.15, _PALE)
	# Grave light that shines between the bones.
	pieces.glow = 0.45
	pieces.ball(Vector3(0.0, 0.85, 0.06), Vector3(0.3, 0.42, 0.07), SummonLooks.GLOW)
	return pieces.commit()


static func _make_finger(length: float, thickness: float) -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.ball(Vector3.ZERO, Vector3.ONE * thickness * 1.5, _PALE)
	pieces.rod(Vector3.ZERO, Vector3(0.0, length, 0.0), thickness, _PALE, thickness * 0.6)
	return pieces.commit()


## Thin lines of light that wind up the bone.
static func _add_cracks(pieces: MeshPieces, length: float, thickness: float) -> void:
	pieces.glow = 0.8
	for n in 7:
		var low: float = length * (0.28 + 0.09 * n)
		var angle: float = n * 1.1
		var from: Vector3 = Vector3(cos(angle) * thickness, low, sin(angle) * thickness)
		var to: Vector3 = Vector3(cos(angle + 0.6) * thickness, low + length * 0.08, sin(angle + 0.6) * thickness)
		pieces.rod(from, to, 0.035, SummonLooks.GLOW, 0.015)
	pieces.glow = 0.0
