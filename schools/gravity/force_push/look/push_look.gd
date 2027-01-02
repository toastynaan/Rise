class_name PushLook
extends Node3D
## A Force Push in flight: a glass ball with a white-hot core, a long thin tail, and
## rings of air that widen where it has passed. It points along -Z. Visual only.
##
##   add_child(PushLook.make(0.3))
##   PushLook.strike(self, place, direction, 1.0)     where it hits

const _BALL: Shader = preload("res://schools/gravity/force_push/look/push_ball.gdshader")
const _TAIL: Shader = preload("res://schools/gravity/force_push/look/push_tail.gdshader")
## In times the radius of the ball.
const _TAIL_LONG: float = 9.0
const _RING_WIDE: float = 2.6
## Meters of flight between two rings.
const _RING_GAP: float = 2.3
const _RING_TIME: float = 0.3
const _SPIKES: int = 4
## However far a push bursts, its rings get no wider than this, or a strong build
## would hide the crowd behind them.
const _WIDEST: float = 1.5

var _radius: float = 0.3
var _last_ring: Vector3 = Vector3.INF
var _start: Vector3 = Vector3.ZERO
var _tail: MeshInstance3D


static func make(radius: float) -> PushLook:
	var look: PushLook = PushLook.new()
	look._radius = radius
	return look


## The blow: one wide ring, and spikes of air that go on the way it flew.
static func strike(source: Node, place: Vector3, way: Vector3, size: float) -> void:
	size = minf(size, _WIDEST)
	AirRings.open(source, place, way, size * 0.3, size * 1.4, 0.3)
	AirRings.open(source, place + way * 0.6, way, size * 0.15, size * 0.8, 0.22, 0.8)
	for n in _SPIKES:
		var out: Vector3 = way.cross(Vector3.UP).rotated(way, TAU * (n + randf() * 0.7) / _SPIKES)
		var along: Vector3 = (way + out * randf_range(0.5, 0.9)).normalized()
		var length: float = size * randf_range(0.7, 1.2)
		SlashStrokes.draw(source, place + along * length * 0.9, along, length, 0.045, 0.16, Schools.School.FORCE)


func _ready() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = _radius
	ball.height = _radius * 2.0
	ball.radial_segments = 24
	ball.rings = 12
	_add(ball, _BALL)
	var core: SphereMesh = SphereMesh.new()
	core.radius = _radius * 0.3
	core.height = _radius * 0.6
	add_child(ForceLook.make_visual(core, ForceLook.glow(1.0)))
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = _radius * 0.04
	cone.bottom_radius = _radius * 0.8
	cone.height = _radius * _TAIL_LONG
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 20
	_tail = _add(cone, _TAIL)
	_tail.rotation.x = PI * 0.5
	_tail.hide()


func _process(_delta: float) -> void:
	var place: Vector3 = get_global_transform_interpolated().origin
	if not _last_ring.is_finite():
		_last_ring = place
		_start = place
	_stretch_tail(place.distance_to(_start))
	var flown: Vector3 = place - _last_ring
	if flown.length() >= _RING_GAP:
		_last_ring = place
		AirRings.open(self, place, flown, _radius * 0.9, _radius * _RING_WIDE, _RING_TIME, 0.75)


## The tail is never longer than the way it has come, so none of it is behind the player.
func _stretch_tail(flown: float) -> void:
	var full: float = _radius * _TAIL_LONG
	var length: float = clampf(flown, 0.05, full)
	_tail.visible = flown > 0.1
	_tail.scale.y = length / full
	_tail.position.z = length * 0.5


func _add(mesh: Mesh, shader: Shader) -> MeshInstance3D:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	var visual: MeshInstance3D = ForceLook.make_visual(mesh, paint)
	add_child(visual)
	return visual
