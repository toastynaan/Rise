@tool
class_name FireballLook
extends Node3D
## What a Fireball looks like in flight. Visual only.
##
##   FireballLook
##   ├── Body      the spindle of glowing plates   comet_body.gdshader
##   ├── AirClose  hot air along the body          hot_air.gdshader
##   └── AirWide   hot air torn off at the nose    hot_air.gdshader
##
## The nose points along -Z. Open fireball_look.tscn to work on these three:
## they burn in the editor. What the ball sheds is not part of it. It goes to
## FireballTrail and stays behind in the world. Press F6 in
## fireball_preview.tscn to see both.
##
##   var look: FireballLook = FireballLook.make(0.34)
##   add_child(look)
##   look.fly(velocity, falls)     every tick

const _SCENE_PATH: String = "res://schools/fire/fireball/look/fireball_look.tscn"
## Lengths of the body, in halves of its width. See comet_body.gdshader.
const _BODY_LENGTH: float = 7.4
const _AHEAD: float = 1.8
## Where lumps break off the body, and where flakes peel off.
const _CINDERS_AT: float = 4.3
const _FLAKES_AT: Vector2 = Vector2(2.0, 5.5)
const _ROPES_AT: Vector2 = Vector2(0.8, 4.0)
## A frame never sheds more than this many of each, even after a hitch.
const _MOST_A_FRAME: int = 12

## Half the width of the body, in meters. Everything grows with it.
@export_range(0.1, 2.0, 0.01) var radius: float = 0.34:
	set(value):
		radius = value
		scale = Vector3.ONE * value
## One lump breaks off each time it has flown this far, in halves of its width.
@export var cinder_gap: float = 0.55
## How many a second.
@export var ropes_a_second: float = 30.0
@export var flecks_a_second: float = 130.0

static var _scene: PackedScene

var _velocity: Vector3 = Vector3.ZERO
var _last_place: Vector3
var _flown: float = 0.0
var _has_left: bool = false
var _cinders_due: float = 0.0
var _ropes_due: float = 2.0
var _flecks_due: float = 0.0


static func make(ball_radius: float) -> FireballLook:
	if _scene == null:
		_scene = load(_SCENE_PATH) as PackedScene
	var look: FireballLook = _scene.instantiate() as FireballLook
	look.radius = ball_radius
	return look


func _ready() -> void:
	scale = Vector3.ONE * radius
	# The materials are shared. This number makes each ball its own.
	_set_all("seed", randf() * 10.0)
	set_process(not Engine.is_editor_hint())
	if not Engine.is_editor_hint():
		_set_all("stretch", 0.0)


## Points it along its way. `falls` is how fast it falls, in m/s²: the body
## then curves with its path.
func fly(velocity: Vector3, falls: float = 0.0) -> void:
	if velocity.length_squared() < 0.0001:
		return
	_velocity = velocity
	var up: Vector3 = Vector3.UP
	if absf(velocity.normalized().y) > 0.98:
		up = Vector3.FORWARD
	var turned: Basis = Basis.looking_at(velocity, up)
	global_basis = turned.scaled(Vector3.ONE * radius)
	# Where it was a moment ago: place - velocity * t + fall * t² / 2.
	_set_all("path_bend", turned.inverse() * Vector3.DOWN * 0.5 * falls * radius / velocity.length_squared())


func _set_all(parameter: String, value: Variant) -> void:
	for part: GeometryInstance3D in [$Body, $AirClose, $AirWide]:
		part.set_instance_shader_parameter(parameter, value)


func _process(delta: float) -> void:
	if _velocity == Vector3.ZERO or delta <= 0.0:
		return
	var place: Vector3 = get_global_transform_interpolated().origin
	if not _has_left:
		_has_left = true
		_last_place = place
		_leave_the_hand(place)
	var way: Vector3 = place - _last_place
	_last_place = place
	# Through a rift it jumps. Nothing is shed in between.
	if way.length() > _velocity.length() * delta * 4.0 + 1.0:
		return
	_flown += way.length()
	_set_all("stretch", clampf(_flown / (radius * _BODY_LENGTH), 0.0, 1.0))
	_shed(place, way, delta)


## A spray of sparks forward, where it is thrown.
func _leave_the_hand(place: Vector3) -> void:
	var trail: FireballTrail = FireballTrail.of(self)
	for n in 14:
		trail.flecks.add(place, _velocity * randf_range(0.2, 0.9) + _get_aside() * randf_range(1.0, 5.0), radius * randf_range(0.12, 0.3))
	for n in 3:
		trail.cinders.add(place + _get_aside() * radius * 0.5, _velocity * 0.15 + _get_aside(), radius * 0.5)


## `way` is how far it came in this frame. What is shed is spread over it.
func _shed(place: Vector3, way: Vector3, delta: float) -> void:
	var trail: FireballTrail = FireballTrail.of(self)
	var back: Vector3 = -_velocity.normalized()
	_cinders_due = minf(_cinders_due + way.length() / (radius * cinder_gap), _MOST_A_FRAME)
	while _cinders_due >= 1.0:
		_cinders_due -= 1.0
		var share: float = randf()
		var from: float = (_CINDERS_AT - _AHEAD) * radius
		# Not before the body is long enough to hide where they begin.
		if _flown < from:
			continue
		var start: Vector3 = place - way * share + back * from + _get_aside() * radius * randf_range(0.0, 0.35)
		trail.cinders.add(start, _velocity * 0.45 + _get_aside() * radius * 2.0, radius * randf_range(0.5, 0.78), -share * delta)
	_ropes_due = minf(_ropes_due + ropes_a_second * delta, _MOST_A_FRAME)
	while _ropes_due >= 1.0:
		_ropes_due -= 1.0
		var aside: Vector3 = _get_aside()
		var start: Vector3 = place + back * _get_way_back(_ROPES_AT) + aside * radius * randf_range(0.9, 1.5)
		trail.ropes.add(start, _velocity * randf_range(0.86, 1.0) + aside * radius * randf_range(2.0, 9.0), radius * randf_range(0.11, 0.21))
	_flecks_due = minf(_flecks_due + flecks_a_second * delta, _MOST_A_FRAME)
	while _flecks_due >= 1.0:
		_flecks_due -= 1.0
		var aside: Vector3 = _get_aside()
		var start: Vector3 = place - way * randf() + back * _get_way_back(_FLAKES_AT) + aside * radius
		trail.flecks.add(start, _velocity * randf_range(0.6, 0.95) + aside * radius * randf_range(2.0, 12.0), radius * (0.07 + 0.25 * pow(randf(), 3.0)))


## A place on the body, in meters behind the middle. It does not reach back
## further than the ball has flown.
func _get_way_back(span: Vector2) -> float:
	return minf((randf_range(span.x, span.y) - _AHEAD) * radius, _flown)


## Any way straight away from its path.
func _get_aside() -> Vector3:
	var side: Vector3 = _velocity.cross(Vector3.UP)
	if side.length_squared() < 0.01:
		side = Vector3.RIGHT
	return side.normalized().rotated(_velocity.normalized(), randf() * TAU)
