class_name OrbitBlade
extends Node3D
## One blade of Blade Orbit. It rides the circle, or flies out to an enemy,
## cuts it and comes back.
##
## Made by blade_orbit.gd, which calls ride() every tick with the blade's
## place on the circle. A blade that is away finds its own way.

enum State { RIDING, FLYING_OUT, COMING_BACK }

const FLY_SPEED: float = 30.0
const _CUT_RADIUS: float = 1.0
## The arc of bright air behind a riding blade, in radians.
const _TRAIL_ANGLE: float = 0.95
const _TRAIL_WIDTH: float = 0.035
const _TRAIL_STEPS: int = 14
const _SIZE: float = 1.15
## How quickly a resting blade keeps up with the player.
const _GLIDE: float = 22.0

static var _trail_mesh: ArrayMesh
static var _blood_trail: StandardMaterial3D

## True for a blade made of blood. Set it before it enters the scene.
var is_blood: bool = false

## Seconds until it cuts again.
var cut_wait: float = 0.0
## Seconds until it can cut another arrow.
var arrow_wait: float = 0.0

var _state: State = State.RIDING
var _target: Vector3 = Vector3.ZERO
var _sword: MeshInstance3D
var _trail: MeshInstance3D


func _ready() -> void:
	top_level = true
	_sword = SwordMesh.make_steel()
	if is_blood:
		_sword = SwordMesh.make_blood()
	_sword.scale = Vector3.ONE * _SIZE
	add_child(_sword)
	_trail = MeshInstance3D.new()
	_trail.mesh = _get_trail_mesh()
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	if is_blood:
		_trail.material_override = _get_blood_trail()


## Lets a new blade grow to its size.
func grow(seconds: float) -> void:
	_sword.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_sword, "scale", Vector3.ONE * _SIZE, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func is_riding() -> bool:
	return _state == State.RIDING


## Puts the blade on its circle. `angle` is its place and `turn` is 1 or -1
## for the way the circle spins.
func ride(center: Vector3, radius: float, angle: float, turn: float) -> void:
	var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	var place: Vector3 = center + outward * radius
	if _state == State.COMING_BACK:
		_target = place
	if _state != State.RIDING:
		return
	_trail.visible = true
	var heading: Vector3 = Vector3(-outward.z, 0.0, outward.x) * turn
	# The flat of the blade leans outward, so its edge catches the light.
	global_transform = Transform3D(Basis.looking_at(heading, (Vector3.UP + outward * 0.6).normalized()), place)
	_trail.global_transform = Transform3D(Basis(Vector3.UP, -angle) * Basis.from_scale(Vector3(radius, 1.0, radius * turn)), center)


## Holds the blade at a place beside the player, for the Hovering Court. It
## glides there. A blade that is away comes back to it.
func rest(place: Transform3D, delta: float) -> void:
	if _state == State.COMING_BACK:
		_target = place.origin
	if _state != State.RIDING:
		return
	_trail.visible = false
	var goal: Transform3D = Transform3D(place.basis.scaled(global_basis.get_scale()), place.origin)
	global_transform = global_transform.interpolate_with(goal, 1.0 - exp(-_GLIDE * delta))


## Sends the blade out to cut whatever stands at `target`.
func fly_to(target: Vector3) -> void:
	_state = State.FLYING_OUT
	_target = target
	_trail.visible = false


## Moves a blade that is away from the circle. `hit` is what it cuts with.
func fly(delta: float, make_hit: Callable) -> void:
	var offset: Vector3 = _target - global_position
	var step: float = FLY_SPEED * delta
	if offset.length() > step:
		global_position += offset.normalized() * step
		if absf(offset.normalized().y) < 0.99:
			look_at(global_position + offset, Vector3.UP)
		return
	global_position = _target
	if _state == State.FLYING_OUT:
		_state = State.COMING_BACK
		var flat: Vector3 = Vector3(offset.x, 0.0, offset.z).normalized()
		var at: Vector3 = global_position
		Hits.strip(self, at - flat, at + flat, _CUT_RADIUS, make_hit.call(), flat)
		SlashFlash.spawn(Level.of(self), at, 2.2)
	else:
		_state = State.RIDING


static func _get_blood_trail() -> StandardMaterial3D:
	if _blood_trail == null:
		_blood_trail = _get_trail_mesh().surface_get_material(0).duplicate()
		_blood_trail.albedo_color = CrimsonShapes.EDGE
	return _blood_trail


## A thin flat ribbon along a circle of radius 1, fading toward its tail.
static func _get_trail_mesh() -> ArrayMesh:
	if _trail_mesh != null:
		return _trail_mesh
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for n in _TRAIL_STEPS + 1:
		var share: float = float(n) / _TRAIL_STEPS
		var angle: float = -share * _TRAIL_ANGLE
		var way: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		tool.set_color(Color(1.0, 1.0, 1.0, (1.0 - share) * (1.0 - share) * 0.7))
		tool.add_vertex(way * (1.0 + _TRAIL_WIDTH * 0.5 * (1.0 - share)))
		tool.set_color(Color(1.0, 1.0, 1.0, (1.0 - share) * (1.0 - share) * 0.7))
		tool.add_vertex(way * (1.0 - _TRAIL_WIDTH * 0.5 * (1.0 - share)))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_color = SlashFlash.COLOR
	tool.set_material(material)
	_trail_mesh = tool.commit()
	return _trail_mesh
