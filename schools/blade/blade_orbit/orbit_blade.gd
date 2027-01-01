class_name OrbitBlade
extends Node3D
## One blade of Blade Orbit. It rides the circle, or flies out to an enemy,
## cuts it and comes back. While it rides it draws a ring of liquid steel behind
## it. See look/orbit_ring.gdshader.
##
## Made by blade_orbit.gd, which calls ride() every tick with the blade's
## place on the circle. A blade that is away finds its own way.

enum State { RIDING, FLYING_OUT, COMING_BACK }

const FLY_SPEED: float = 30.0
const _CUT_RADIUS: float = 1.0
const _RING_SHADER: Shader = preload("res://schools/blade/blade_orbit/look/orbit_ring.gdshader")
## The length of its blade in meters.
const _LENGTH: float = 1.15
## How quickly a resting blade keeps up with the player.
const _GLIDE: float = 22.0

## True for a blade made of blood. Set it before it enters the scene.
var is_blood: bool = false
## The school whose colours it has. See BladePaint.
var school: int = Schools.School.BLADE
## How much of the circle its ring covers, in radians.
var span: float = 5.2

## Seconds until it cuts again.
var cut_wait: float = 0.0
## Seconds until it can cut another arrow.
var arrow_wait: float = 0.0

var _state: State = State.RIDING
var _target: Vector3 = Vector3.ZERO
var _sword: SpiritSword
var _ring: MeshInstance3D
var _luck: float = randf()


func _ready() -> void:
	top_level = true
	if is_blood:
		school = Schools.School.BLOOD
	_sword = SpiritSword.make(SwordForge.Shape.LEAF, _LENGTH, school)
	# Its middle is on the circle, not its guard.
	_sword.position.z = _LENGTH * 0.4
	add_child(_sword)
	_ring = MeshInstance3D.new()
	_ring.mesh = ArcMesh.get_band()
	_ring.material_override = BladePaint.make(_RING_SHADER, school)
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.custom_aabb = AABB(Vector3(-1.4, -0.5, -1.4), Vector3(2.8, 1.0, 2.8))
	add_child(_ring)


## Gives it the colours of another school. See BladePaint.
func paint(its_school: int) -> void:
	if its_school == school or is_blood:
		return
	school = its_school
	_ring.material_override = BladePaint.make(_RING_SHADER, school)
	_sword.repaint(school)


## Lets a new blade grow to its size.
func grow(seconds: float) -> void:
	_sword.appear(seconds)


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
	_ring.visible = true
	var heading: Vector3 = Vector3(-outward.z, 0.0, outward.x) * turn
	# The flat of the blade leans outward, so its edge catches the light.
	global_transform = Transform3D(Basis.looking_at(heading, (Vector3.UP + outward * 0.6).normalized()), place)
	_ring.global_transform = Transform3D(Basis(Vector3.UP, -angle) * Basis.from_scale(Vector3(radius, 1.0, radius * turn)), center)
	_ring.set_instance_shader_parameter("ring_now", Vector4(span, radius, angle * turn, _luck))


## Holds the blade at a place beside the player, for the Hovering Court. It
## glides there. A blade that is away comes back to it.
func rest(place: Transform3D, delta: float) -> void:
	if _state == State.COMING_BACK:
		_target = place.origin
	if _state != State.RIDING:
		return
	_ring.visible = false
	var goal: Transform3D = Transform3D(place.basis.scaled(global_basis.get_scale()), place.origin)
	global_transform = global_transform.interpolate_with(goal, 1.0 - exp(-_GLIDE * delta))


## Sends the blade out to cut whatever stands at `target`.
func fly_to(target: Vector3) -> void:
	_state = State.FLYING_OUT
	_target = target
	_ring.visible = false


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
		SlashFlash.spawn(Level.of(self), at, 2.2, school)
	else:
		_state = State.RIDING
