class_name PulseOrbs
extends Node3D
## Three Drops, a form of Water Pulse: balls of water that circle the player, each with
## a torn tail. They hurt whom they touch and push them away.
##
## Made by water_pulse.gd as its child. It sets `hit` and `radius` every tick.

## Turns a second.
const _TURNS: float = 0.55
const _BALL: float = 0.24
const _TOUCH: float = 0.75
const _HEIGHT: float = 0.95
## Seconds until the same enemy can be hit again.
const _AGAIN: float = 0.7

var player: PlayerController
var hit: HitInfo
var count: int = 3
var radius: float = 2.3

var _angle: float = 0.0
var _balls: Array[WaterBall] = []
var _cuts: CutOnce = CutOnce.new()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cuts.again_after = _AGAIN
	for n in count:
		var ball: WaterBall = WaterBall.make(_BALL)
		add_child(ball)
		ball.add_child(WaterRope.tail(_BALL * 0.85, 1.7))
		_balls.append(ball)
	_place(player.global_position)


func _process(delta: float) -> void:
	_angle = fposmod(_angle + TAU * _TURNS * delta, TAU)
	_place(player.get_global_transform_interpolated().origin)


func _place(center: Vector3) -> void:
	for n in _balls.size():
		_balls[n].global_position = center + _get_way(n) * radius + Vector3.UP * _HEIGHT


func _get_way(n: int) -> Vector3:
	return WaterFx.around(_angle + TAU * n / count)


func _physics_process(_delta: float) -> void:
	if hit == null:
		return
	for n in count:
		var place: Vector3 = player.global_position + _get_way(n) * radius
		if _cuts.strip(self, place, place + Vector3(0.01, 0.0, 0.0), _TOUCH, hit, _get_way(n)) > 0:
			WaterFx.hit(self, place + Vector3.UP * _HEIGHT, _get_way(n), 0.8)
			Sfx.play(&"water_hit", -13.0)
