class_name FloatGrab
extends Node3D
## One enemy that Zero Gravity has taken: it floats up in a ball of clear air, hangs
## there, and is slammed down.
##
## Made in code by zero_gravity.gd. Set the values below, then add it to the level.

const _BALL: Shader = preload("res://schools/gravity/force_push/look/push_ball.gdshader")
const _SLAM_SPEED: float = 27.0
const _BALL_SIZE: float = 1.05
const _GROW_TIME: float = 0.2
## It gives up on a body that something else has caught, after this many seconds.
const _LONGEST_FALL: float = 1.5

var serial: int = -1
var seconds: float = 0.9
var height: float = 2.4
var damage: float = 0.0
## How far around the slam others are hurt. 0 is nobody.
var radius: float = 0.0
var slams: int = 1
var source: StringName = &""

var _horde: HordeSim
var _ball: MeshInstance3D
var _age: float = 0.0
var _is_falling: bool = false
var _last_place: Vector3 = Vector3.ZERO


func _ready() -> void:
	_horde = HordeSim.find(self)
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = _BALL
	paint.set_shader_parameter(&"threads", 0.3)
	paint.set_shader_parameter(&"fill", 0.1)
	_ball = ForceLook.make_visual(sphere, paint)
	_ball.scale = Vector3.ONE * 0.01
	add_child(_ball)
	_lift()


func _physics_process(delta: float) -> void:
	_age += delta
	var index: int = _horde.agents.find(serial)
	if index == -1:
		_end(_is_falling)
		return
	_last_place = _horde.get_agent_position(index)
	global_position = _last_place + Vector3.UP
	if not _is_falling:
		_ball.scale = Vector3.ONE * _BALL_SIZE * smoothstep(0.0, _GROW_TIME, _age)
		if not _horde.bodies.has(index, HordeBodies.Flag.HANGING):
			_end(false)
		elif _age >= seconds:
			_is_falling = true
			_age = 0.0
			_ball.hide()
			_horde.bodies.let_go(index)
	elif _horde.bodies.has(index, HordeBodies.Flag.FLYING):
		_horde.agents.fall_speeds[index] = minf(_horde.agents.fall_speeds[index], -_SLAM_SPEED)
		if _age > _LONGEST_FALL:
			_end(false)
	elif not _horde.bodies.has(index, HordeBodies.Flag.HANGING):
		_land()


func _lift() -> void:
	var index: int = _horde.agents.find(serial)
	if index == -1:
		queue_free()
		return
	_last_place = _horde.get_agent_position(index)
	global_position = _last_place + Vector3.UP
	reset_physics_interpolation()
	_horde.bodies.hang(index, height, seconds + 1.0, damage, source)
	_horde.agents.impact_radii[index] = radius
	AirRings.open(self, _last_place + Vector3.UP * 0.2, Vector3.UP, 1.3, 0.5, 0.35, 0.8)


func _land() -> void:
	slams -= 1
	show_slam(self, _last_place, maxf(radius, 0.9))
	if slams <= 0:
		queue_free()
		return
	_is_falling = false
	_age = 0.0
	_ball.show()
	_lift()


func _end(has_slammed: bool) -> void:
	if has_slammed:
		show_slam(self, _last_place, maxf(radius, 0.9))
	queue_free()


## What a slam looks like: a stroke straight down, a ring and a cracked floor.
static func show_slam(from: Node, place: Vector3, size: float) -> void:
	var horde: HordeSim = HordeSim.find(from)
	var ground: Vector3 = Vector3(place.x, horde.nav.height_at(place), place.z)
	AirRings.open(from, ground + Vector3.UP * 0.25, Vector3.UP, size * 0.3, size * 1.3, 0.3)
	SlashStrokes.draw(from, ground + Vector3.UP * 1.5, Vector3.DOWN, 2.6, 0.12, 0.16, Schools.School.FORCE)
	GroundMarks.crack(from, ground, size * 0.9, Schools.School.FORCE)
	DustClouds.puff(from, ground + Vector3.UP * 0.2, minf(size * 0.6, 1.4))
	Sfx.play(&"impact", -8.0)
