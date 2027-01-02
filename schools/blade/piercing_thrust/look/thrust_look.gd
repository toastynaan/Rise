class_name ThrustLook
extends MeshInstance3D
## What one sees of one stab: a sword of light shoots out of the hand, a needle of
## light runs ahead of it through the crowd, and rings of air burst open round it.
## Visual only.
##
##   ThrustLook.play(level, feet, way, 6.0, 0.55, side, school)
##
## It frees itself.

const _STAB: Shader = preload("res://schools/blade/piercing_thrust/look/thrust.gdshader")
const _RING: Shader = preload("res://schools/blade/piercing_thrust/look/air_ring.gdshader")
## Where the stab begins, seen from the feet: to the side, up and behind. It comes
## from beside the shoulder and ends in the middle of its line. Seen from behind it
## so crosses the screen at a slant. Straight away from the camera nobody would see
## how long it is.
const _SHOULDER: Vector3 = Vector3(0.8, 1.2, 0.4)
const _END_HEIGHT: float = 0.95
const _OUT_TIME: float = 0.06
const _HOLD_TIME: float = 0.06
const _GO_TIME: float = 0.24
## How wide the needle is drawn, as a share of the line it cuts.
const _BROAD: float = 0.62
## It is drawn this much longer, because its point is too fine to be seen.
const _LONG: float = 1.2
const _FIRST_SHOWN: float = 0.35
const _RING_TIME: float = 0.3
## Where the rings are along the stab, and how big each is.
const _RINGS: Array[Vector2] = [Vector2(0.8, 0.5)]
## How far the sword goes, and how long its blade is, as shares of the stab. However
## short the stab is, the sword is at least this long.
const _SWORD_REACH: float = 0.45
const _SWORD_LENGTH: float = 0.28
const _SHORTEST_SWORD: float = 1.25

static var _card: QuadMesh

var _way: Vector3 = Vector3.FORWARD
var _length: float = 6.0
var _half_width: float = 0.55
var _school: int = Schools.School.BLADE
var _seed: float = randf()


## `side` is 1 for the right hand and -1 for the left.
static func play(level: Node, feet: Vector3, way: Vector3, length: float, half_width: float, side: float, school: int) -> void:
	var look: ThrustLook = ThrustLook.new()
	var hand: Vector3 = feet + way.cross(Vector3.UP) * _SHOULDER.x * side + Vector3.UP * _SHOULDER.y - way * _SHOULDER.z
	var stroke: Vector3 = feet + way * length + Vector3.UP * _END_HEIGHT - hand
	look._way = stroke.normalized()
	look._length = stroke.length()
	look._half_width = half_width
	look._school = school
	look.position = hand
	level.add_child(look)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	global_basis = Basis.looking_at(_way, Vector3.UP)
	mesh = ArcMesh.get_band()
	custom_aabb = AABB(Vector3(-2.0, -2.0, -_length - 1.0), Vector3(4.0, 4.0, _length + 2.0))
	material_override = BladePaint.make(_STAB, _school)
	_show_progress(_FIRST_SHOWN)
	var tween: Tween = create_tween()
	tween.tween_method(_show_progress, _FIRST_SHOWN, 1.0, _OUT_TIME)
	tween.tween_callback(_burst_at_point)
	tween.tween_interval(_HOLD_TIME)
	tween.tween_method(_show_progress, 1.0, 2.0, _GO_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(_RING_TIME)
	tween.tween_callback(queue_free)
	_send_sword()
	for ring in _RINGS:
		_add_ring(ring.x, _half_width * ring.y)


func _show_progress(progress: float) -> void:
	visible = true
	set_instance_shader_parameter("stroke_now", Vector4(progress, _length * _LONG, _half_width * _BROAD, _seed))


## The sword itself: out with the stab, back a little, and gone.
func _send_sword() -> void:
	var blade: float = maxf(_length * _SWORD_LENGTH, _SHORTEST_SWORD)
	var sword: SpiritSword = SpiritSword.make(blade, _school)
	add_child(sword)
	sword.flash(0.16)
	var reach: float = -maxf(minf(_length * _SWORD_REACH, _length - blade), 0.4)
	sword.position.z = reach * 0.3
	var tween: Tween = create_tween()
	tween.tween_property(sword, "position:z", reach, _OUT_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(_HOLD_TIME)
	tween.tween_callback(sword.fade.bind(0.18))
	tween.tween_property(sword, "position:z", reach * 0.8, 0.18)


func _add_ring(share: float, radius: float) -> void:
	if _card == null:
		_card = QuadMesh.new()
		_card.size = Vector2(2.0, 2.0)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = _card
	ring.material_override = BladePaint.make(_RING, _school)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3.ONE * radius
	ring.position.z = -_length * share
	add_child(ring)
	var luck: float = randf()
	var show_age: Callable = func(age: float) -> void: ring.set_instance_shader_parameter("ring_now", Vector3(age, radius, luck))
	show_age.call(-0.1)
	var tween: Tween = ring.create_tween()
	tween.tween_interval(_OUT_TIME * share)
	tween.tween_method(show_age, 0.0, 1.05, _RING_TIME)


func _burst_at_point() -> void:
	SteelShards.burst(self, global_position + _way * _length * 0.94, _way, 0.3, 11.0, 0.35, 6, _school)
	SteelShards.fly(self, global_position + _way * _length, _way, 1.0, _school, SteelShards.Kind.GLINT, 0.22)
