class_name OrbitingSuns
extends Node3D
## The fireballs that circle the player with Orbiting Suns (Kinetic
## Inferno). They burn whom they touch. When the ring is full Fireball
## launches them all at one place.
##
## Made in code by the Fireball ability, as its child: set the values, then
## call add_ball() for each fireball, and take_places() to launch them.

const _RADIUS: float = 2.7
const _HEIGHT: float = 1.15
const _SPIN: float = 2.6
const _TOUCH: float = 0.7
const _AGAIN: float = 0.6
const _TOUCH_TICKS: int = 3
const _GROW_TIME: float = 0.35

var touch_hit: HitInfo
var ball_size: float = 0.34

var _balls: Array[MeshInstance3D] = []
var _ages: Array[float] = []
var _angle: float = 0.0
var _tick: int = 0
var _touched: CutOnce = CutOnce.new()


func _ready() -> void:
	_touched.again_after = _AGAIN


func get_count() -> int:
	return _balls.size()


func add_ball() -> void:
	var ball: MeshInstance3D = FireLook.make_visual(FireLook.sphere(), FireLook.ball(1.6))
	ball.scale = Vector3.ONE * 0.01
	add_child(ball)
	_balls.append(ball)
	_ages.append(0.0)
	_place()
	ball.reset_physics_interpolation()
	FireFx.embers(self, ball.global_position)


## Where the balls are now. They leave the ring.
func take_places() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for ball in _balls:
		places.append(ball.global_position)
		ball.queue_free()
	_balls.clear()
	_ages.clear()
	return places


func _physics_process(delta: float) -> void:
	if _balls.is_empty():
		return
	_tick += 1
	_angle += _SPIN * delta
	for n in _ages.size():
		_ages[n] += delta
	_place()
	if _tick % _TOUCH_TICKS != 0:
		return
	for ball in _balls:
		var away: Vector3 = (ball.global_position - global_position).slide(Vector3.UP).normalized()
		_touched.strip(self, ball.global_position, ball.global_position, _TOUCH, touch_hit, away)


func _process(_delta: float) -> void:
	for ball in _balls:
		FireLights.offer(self, ball.global_position, 0.6)


func _place() -> void:
	for n in _balls.size():
		var angle: float = _angle + TAU * n / _balls.size()
		_balls[n].position = Vector3(cos(angle) * _RADIUS, _HEIGHT + 0.15 * sin(angle * 2.0), sin(angle) * _RADIUS)
		_balls[n].scale = Vector3.ONE * ball_size * clampf(_ages[n] / _GROW_TIME, 0.05, 1.0)
