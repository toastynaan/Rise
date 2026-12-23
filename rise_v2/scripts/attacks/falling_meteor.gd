class_name FallingMeteor
extends Node3D
## One meteor on its way down: a burning rock with a long tail. It launches
## and burns what it lands on, breaks walls and leaves the floor on fire.
##
## Made in code by the Meteor skill: set the values and call fall().

const _HEIGHT: float = 20.0
const _SLANT: float = 7.0
const _FIRE_SHARE: float = 0.8

var hit: HitInfo
var radius: float = 5.0
var fire_hit: HitInfo
var fire_time: float = 4.0
## 1 for the full meteor. Smaller ones shake the view less.
var weight: float = 1.0

var _target: Vector3 = Vector3.ZERO
var _start: Vector3 = Vector3.ZERO
var _seconds: float = 0.7
var _age: float = 0.0


## It comes from behind the player, over their shoulder.
func fall(source: Node, target: Vector3, seconds: float, direction: Vector3) -> void:
	_target = target
	_seconds = seconds
	_start = target - direction * _SLANT + Vector3.UP * _HEIGHT
	Level.of(source).add_child(self)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = _start
	_add_visual()
	FireFx.glow(self, target, radius, seconds * 2.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _seconds:
		_land()


func _process(_delta: float) -> void:
	var share: float = clampf((_age + get_physics_process_delta_time() * Engine.get_physics_interpolation_fraction()) / _seconds, 0.0, 1.0)
	# It gathers speed on the way.
	global_position = _start.lerp(_target, share * share)
	FireLights.offer(self, _target + Vector3.UP * (1.0 - share) * 6.0, 6.0 * share)


func _land() -> void:
	KineticBlast.detonate(self, _target, radius, hit)
	FireFx.burst(self, _target + Vector3.UP * 0.7, radius * 0.95)
	FireFx.pillar(self, _target, radius * 0.32, 6.5 * weight, 0.55)
	DustClouds.puff(self, _target + Vector3.UP * 0.4, 2.2 * weight)
	if fire_hit != null:
		FirePatches.light(self, _target, radius * _FIRE_SHARE, fire_time, fire_hit)
	queue_free()


func _add_visual() -> void:
	var size: float = 0.55 + radius * 0.13
	var rock: MeshInstance3D = ForceLook.make_visual(ForceLook.make_rock(), ForceLook.stone())
	rock.scale = Vector3.ONE * size * 1.5
	rock.rotation = Vector3(randf(), randf(), randf()) * TAU
	add_child(rock)
	var ball: MeshInstance3D = FireLook.make_visual(FireLook.sphere(), FireLook.ball(2.2))
	ball.scale = Vector3.ONE * size
	add_child(ball)
	var tail: MeshInstance3D = FireLook.make_visual(FireLook.funnel(), FireLook.wall(8.0, 1.5))
	var back: Vector3 = (_start - _target).normalized()
	var side: Vector3 = back.cross(Vector3.RIGHT).normalized()
	var length: float = size * 6.0
	tail.basis = Basis(side * size * 1.2, back * length, side.cross(back) * size * 1.2)
	tail.position = back * length * 0.42
	add_child(tail)
