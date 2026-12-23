class_name DragonBody
extends Node3D
## The look of a dragon of fire: a horned head and a long body of flame.
## Coiled Dragon and Dragon's Breath steer it.
##
##   body.length = 5.0
##   body.show_along(points, 1.0)   once a frame. The head is points[0], the
##                                  tail the last. The second value is its
##                                  strength from 0 to 1
##
## Visual only.

const _GLOW: Color = Color(1.0, 0.36, 0.06)
const _BRIGHT: Color = Color(1.0, 0.8, 0.35)
const _FLAME: float = 1.05

static var _head_mesh: ArrayMesh
static var _head_look: StandardMaterial3D

## 1 for a head as big as a man's chest.
var size: float = 1.0
## True for one that lies around the player, where flames may come closer.
var is_low: bool = false

var _head: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_head = FireLook.make_visual(_get_head(), _get_look())
	add_child(_head)


func show_along(points: PackedVector3Array, strength: float) -> void:
	if points.size() < 2:
		return
	var way: Vector3 = points[0] - points[1]
	if way.length_squared() > 0.0001:
		_head.global_transform = SoulLook.aim(points[0], way, Vector3.ONE * size * maxf(strength, 0.05))
	var fire: DragonFire = DragonFire.of(self)
	for n in points.size():
		var share: float = float(n) / points.size()
		var big: float = size * _FLAME * (1.0 - share * 0.75) * strength
		fire.add(points[n] + Vector3.DOWN * big * 0.42, big * 1.05, big * 1.35, n * 1.37, 1.1 - 0.3 * share, is_low)
	FireLights.offer(self, points[0], 1.2 * strength)


static func _get_look() -> StandardMaterial3D:
	if _head_look == null:
		_head_look = StandardMaterial3D.new()
		_head_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_head_look.vertex_color_use_as_albedo = true
	return _head_look


## Looks along -Z, about 0.9 m long at size 1.
static func _get_head() -> ArrayMesh:
	if _head_mesh != null:
		return _head_mesh
	var pieces: MeshPieces = MeshPieces.new()
	var dark: Color = _GLOW.darkened(0.45)
	pieces.ball(Vector3(0.0, 0.02, 0.05), Vector3(0.24, 0.2, 0.3), _GLOW)
	pieces.rod(Vector3(0.0, 0.05, -0.1), Vector3(0.0, 0.0, -0.58), 0.17, _GLOW, 0.09)
	pieces.rod(Vector3(0.0, -0.1, 0.0), Vector3(0.0, -0.24, -0.46), 0.11, dark, 0.05)
	for side: float in [-1.0, 1.0]:
		pieces.ball(Vector3(side * 0.14, 0.15, -0.14), Vector3(0.055, 0.045, 0.08), Color(1.0, 1.0, 0.85))
		pieces.rod(Vector3(side * 0.13, 0.15, 0.1), Vector3(side * 0.3, 0.42, 0.55), 0.06, _BRIGHT, 0.008)
		pieces.rod(Vector3(side * 0.17, 0.0, 0.12), Vector3(side * 0.42, 0.06, 0.4), 0.06, _GLOW, 0.01)
		pieces.rod(Vector3(side * 0.07, -0.02, -0.5), Vector3(side * 0.42, 0.1, -0.05), 0.018, _BRIGHT, 0.004)
		pieces.rod(Vector3(side * 0.05, -0.03, -0.5), Vector3(side * 0.05, -0.14, -0.51), 0.025, _BRIGHT, 0.004)
	_head_mesh = pieces.commit()
	return _head_mesh
