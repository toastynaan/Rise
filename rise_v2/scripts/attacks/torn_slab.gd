class_name TornSlab
extends Node3D
## A slab of floor that Upheaval tears loose. It rises, then flies along an
## arc and crushes everything where it lands. The hole it leaves is only
## drawn, and closes again.
##
## Made in code with TornSlab.tear(), then thrown with hurl().

const _RISE: float = 1.7
const _HOLE_TIME: float = 2.2
const _REST_TIME: float = 1.2

var _start: Vector3 = Vector3.ZERO
var _target: Vector3 = Vector3.ZERO
var _rise_time: float = 1.0
var _flight_time: float = 0.0
var _age: float = 0.0
var _hit: HitInfo
var _impact_radius: float = 6.0
var _has_landed: bool = false
var _slab: MeshInstance3D


static func tear(level: Node, center: Vector3, radius: float, rise_time: float) -> TornSlab:
	var slab: TornSlab = TornSlab.new()
	slab._rise_time = rise_time
	level.add_child(slab)
	slab.global_position = center
	slab._start = center
	slab._build(radius)
	slab.reset_physics_interpolation()
	return slab


## Throws the slab so that it lands on `target` after `time` seconds.
func hurl(target: Vector3, time: float, hit: HitInfo, impact_radius: float) -> void:
	_start = global_position
	_target = target
	_flight_time = time
	_hit = hit
	_impact_radius = impact_radius
	_age = 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	if _has_landed:
		_slab.scale = Vector3.ONE * clampf(1.0 - (_age - _REST_TIME * 0.6) / (_REST_TIME * 0.4), 0.01, 1.0)
		if _age >= _REST_TIME:
			queue_free()
		return
	if _hit == null:
		global_position = _start + Vector3.UP * _RISE * smoothstep(0.0, _rise_time, _age)
		# Nobody threw it. That only happens if the skill was lost.
		if _age > _rise_time + 1.0:
			queue_free()
		return
	var share: float = minf(_age / _flight_time, 1.0)
	global_position = _start.lerp(_target, share) + Vector3.UP * sin(share * PI) * 2.5
	_slab.rotation.x = sin(share * PI) * 0.35
	if share >= 1.0:
		_land()


func _land() -> void:
	_has_landed = true
	_age = 0.0
	Hits.circle(self, _target, _impact_radius, _hit)
	Destruction.blast(get_tree(), _target, _impact_radius, _hit.force)
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.query_circle(_target, _impact_radius):
		horde.bodies.put_down(index)
	ForceFx.burst(self, _target, _impact_radius)
	ForceFx.ring(self, _target, _impact_radius * 0.6)
	GameEvents.camera_shake_requested.emit(0.9)
	Sfx.play(&"blast")


func _build(radius: float) -> void:
	_slab = ForceLook.make_visual(ForceLook.make_slab(radius), ForceLook.stone())
	_slab.position.y = -0.4
	add_child(_slab)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.03
	disc.radial_segments = 9
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.03, 0.025, 0.03)
	var hole: MeshInstance3D = ForceLook.make_visual(disc, dark)
	get_parent().add_child(hole)
	hole.global_position = _start + Vector3.UP * 0.04
	var tween: Tween = hole.create_tween()
	tween.tween_interval(_HOLE_TIME)
	tween.tween_property(hole, "scale", Vector3(0.01, 1.0, 0.01), 0.4)
	tween.tween_callback(hole.queue_free)
