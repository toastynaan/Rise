class_name FieldLook
extends Node3D
## The Lightning Aura as it is seen: a bright ring on the ground, a thin dome with
## arcs that crawl over it, and now and then an arc from the player to its edge.
## While a player with Slipstream runs, the ring is a wedge ahead of them and the
## dome is gone. Visual only.

const _RING: Shader = preload("res://schools/lightning/lightning_area/look/field.gdshader")
const _DOME: Shader = preload("res://schools/lightning/lightning_area/look/dome.gdshader")
## The box reaches as far as the wedge can, in times the radius.
const _ROOM: float = 2.8
const _ROOM_ROUND: float = 1.5
## How far above and below the player the ring still finds the ground.
const _DEPTH: float = 2.2
## The dome is flatter than a ball, or it would cover the sky.
const _FLAT: float = 0.82
const _ARC_GAP: float = 0.55

var _ring: MeshInstance3D = MeshInstance3D.new()
var _ring_paint: ShaderMaterial = ShaderMaterial.new()
var _dome: MeshInstance3D = MeshInstance3D.new()
var _dome_paint: ShaderMaterial = ShaderMaterial.new()
var _arcs: LiveArcs
var _wait: float = 0.3
var _radius: float = 1.0
var _stretch: float = 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	_ring_paint.shader = _RING
	_add(_ring, box, _ring_paint)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.0
	ball.is_hemisphere = true
	ball.radial_segments = 48
	ball.rings = 16
	_dome_paint.shader = _DOME
	_add(_dome, ball, _dome_paint)
	_arcs = LiveArcs.make(ArcShapes.Kind.DOME, 2, 0.075, 0.32)
	add_child(_arcs)


func _add(visual: MeshInstance3D, mesh: Mesh, paint: ShaderMaterial) -> void:
	visual.mesh = mesh
	visual.material_override = paint
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)


func show_shape(radius: float, stretch: float, heading: Vector3) -> void:
	_radius = radius
	_stretch = stretch
	var size: float = radius * (_ROOM if stretch > 0.01 else _ROOM_ROUND)
	_ring.scale = Vector3(size, _DEPTH, size)
	_ring.rotation.y = atan2(-heading.x, -heading.z)
	_ring_paint.set_shader_parameter(&"radius", radius)
	_ring_paint.set_shader_parameter(&"stretch", stretch)
	_dome.scale = Vector3(radius, radius * _FLAT, radius)
	_dome_paint.set_shader_parameter(&"strength", 1.0 - stretch)
	_arcs.scale = _dome.scale
	_arcs.strength = 1.0 - stretch


func _process(delta: float) -> void:
	var player: Node3D = (get_parent() as Ability).player
	global_position = player.get_global_transform_interpolated().origin
	_wait -= delta
	if _wait > 0.0 or _stretch > 0.5:
		return
	_wait = _ARC_GAP * randf_range(0.5, 1.5)
	# From the player's body to the edge of the dome.
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var high: float = randf_range(0.05, 0.9)
	var end: Vector3 = (way * cos(high) * _radius) + Vector3.UP * sin(high) * _radius * _FLAT
	LightningBolts.draw(self, global_position + Vector3.UP * 1.2 + way * 0.25, global_position + end, 0.15, 0.2, 0.6)
