class_name PoolLook
extends Node3D
## What a Blood Pool looks like: the glossy surface, bubbles that burst on it, drops that
## fly off its front when it runs, and the arms of Red Hands around its edge. Visual only.
##
## Made in code by blood_pool_zone.gd, which calls show_at() and show_pool() every frame.

const _HEIGHT: float = 0.09
const _ARMS: int = 7
## A bubble bursts on it this often, in seconds.
const _BUBBLE_GAP: float = 0.16
## How fast it leans over on a slope.
const _TILT_PACE: float = 9.0
## Above this speed drops fly off its front, one for so many meters. They fly ahead of
## it and fall back into it, so that it leaves no trail.
const _SPLASH_SPEED: float = 2.5
const _SPLASH_GAP: float = 0.4
## How far it is drawn out behind at a full run.
const _MOST_PULL: float = 0.1
const _PULL_PACE: float = 7.0
const _SHADER: Shader = preload("res://shaders/blood_pool.gdshader")

var is_deep: bool = false

var _surface: MeshInstance3D
var _material: ShaderMaterial = ShaderMaterial.new()
var _arms: Array[MeshInstance3D] = []
var _age: float = 0.0
var _bubble_wait: float = 0.3
var _radius: float = 1.0
var _share: float = 0.0
var _drift: Vector2 = Vector2.ZERO
var _pull: Vector2 = Vector2.ZERO
var _run: float = 0.0


func _ready() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_material.shader = _SHADER
	_material.render_priority = 2
	if is_deep:
		_material.set_shader_parameter("churn", 0.8)
	_surface = BloodLook.make_visual(plane, _material)
	_surface.position.y = _HEIGHT
	add_child(_surface)


## For a pool that moves. `place` is on the ground.
func show_at(place: Vector3, delta: float) -> void:
	var step: Vector3 = place - global_position
	# It is put somewhere else, and did not run there.
	if step.length() > 3.0:
		step = Vector3.ZERO
	var flat: Vector2 = Vector2(step.x, step.z)
	_drift += flat / maxf(_radius * 1.12, 0.5)
	var velocity: Vector2 = flat / maxf(delta, 0.001)
	_pull = _pull.lerp((velocity * 0.012).limit_length(_MOST_PULL), 1.0 - exp(-_PULL_PACE * delta))
	_material.set_shader_parameter("drift", _drift)
	_material.set_shader_parameter("pull", _pull)
	var lean: Basis = global_basis.orthonormalized().slerp(GroundTilt.get_basis(self, place), 1.0 - exp(-_TILT_PACE * delta))
	global_transform = Transform3D(lean, place)
	if velocity.length() > _SPLASH_SPEED and _share > 0.8:
		_run += flat.length()
		while _run > _SPLASH_GAP:
			_run -= _SPLASH_GAP
			_splash_front(velocity)


## `share` is how far it is open: 0 is gone and 1 is its whole size.
func show_pool(radius: float, share: float, delta: float) -> void:
	_age += delta
	_radius = radius
	_share = share
	visible = share > 0.01
	if not visible:
		return
	_bubble_wait -= delta
	if _bubble_wait <= 0.0 and share > 0.9:
		_bubble_wait = _BUBBLE_GAP * randf_range(0.5, 1.5)
		_burst_bubble()
	# The shader's edge lies a little inside the square.
	_surface.scale = Vector3(radius, 1.0, radius) * 1.12 * share
	_material.set_shader_parameter("opacity", share)
	for n in _arms.size():
		var angle: float = TAU * n / _arms.size() + 0.4 * sin(_age * 1.7 + n)
		var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		_arms[n].position = out * radius * 0.86 + Vector3.UP * 0.55 * share
		_arms[n].rotation = Vector3(out.z * 0.5, 0.0, -out.x * 0.5) * (1.0 + 0.5 * sin(_age * 3.0 + n * 2.0))
		_arms[n].scale = Vector3.ONE * share


## A little spout and a few drops, somewhere on the pool.
func _burst_bubble() -> void:
	var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * _radius * 0.85 * sqrt(randf())
	var place: Vector3 = global_position + global_basis * out + Vector3.UP * 0.06
	var shed: BloodShed = BloodShed.of(self)
	shed.jets.add(place, Vector3(randf_range(-0.4, 0.4), randf_range(2.6, 4.2), randf_range(-0.4, 0.4)), randf_range(0.05, 0.09), 0.0, place.y)
	for n in 4:
		shed.drops.add(place, Vector3(randf_range(-1.4, 1.4), randf_range(2.0, 4.0), randf_range(-1.4, 1.4)), randf_range(0.03, 0.06), 0.0, place.y)


func _splash_front(velocity: Vector2) -> void:
	var way: Vector3 = Vector3(velocity.x, 0.0, velocity.y)
	var out: Vector3 = way.normalized().rotated(Vector3.UP, randf_range(-1.1, 1.1))
	var place: Vector3 = global_position + global_basis * (out * _radius * 0.9) + Vector3.UP * 0.06
	BloodShed.of(self).drops.add(place, way * 1.25 + out * randf_range(0.2, 0.9) + Vector3.UP * randf_range(1.0, 2.0), randf_range(0.03, 0.06), 0.0, place.y)


func grow_arms() -> void:
	if not _arms.is_empty():
		return
	var arm: CylinderMesh = CylinderMesh.new()
	arm.top_radius = 0.03
	arm.bottom_radius = 0.14
	arm.height = 1.2
	arm.radial_segments = 8
	arm.rings = 10
	var material: ShaderMaterial = BloodLook.liquid(0.04, 0.05)
	for n in _ARMS:
		var visual: MeshInstance3D = BloodLook.make_visual(arm, material)
		add_child(visual)
		_arms.append(visual)
