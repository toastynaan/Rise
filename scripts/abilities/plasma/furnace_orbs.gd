class_name FurnaceOrbs
extends Node3D
## The two orbs of Arc Furnace and the beam between them. A wall holds an
## orb back, so it never passes through one. Made by the ability, which sets
## the values and calls start().

const _HEIGHT: float = 1.1
const _TOUCH: float = 0.95
const _TOUCH_AGAIN: float = 0.8
const _SHOCK_TIME: float = 4.0
const _SHOCK_POWER: float = 6.0
const _GROW_TIME: float = 0.35
const _STEP: float = 0.5
const _BALL: float = 0.42

var player: PlayerController
var radius: float = 5.5
var turn: float = 2.0
var time_left: float = 6.0
var hit: HitInfo

var _angle: float = 0.0
var _age: float = 0.0
var _reach: Array[float] = [0.0, 0.0]
var _balls: Array[MeshInstance3D] = []
var _touched: CutOnce = CutOnce.new()
var _beam: PlasmaBeam


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_touched.again_after = _TOUCH_AGAIN
	for n in 2:
		var ball: MeshInstance3D = FireLook.make_visual(FireLook.sphere(), FireLook.ball(1.6))
		ball.scale = Vector3.ONE * _BALL
		ball.top_level = true
		add_child(ball)
		_balls.append(ball)


func start() -> void:
	_angle = randf() * TAU
	_move(0.0)
	_join()


func get_orb(side: int) -> Vector3:
	return _balls[side].global_position


func _physics_process(delta: float) -> void:
	time_left -= delta
	_age += delta
	if time_left <= 0.0 or not is_instance_valid(player):
		if _beam != null:
			_beam.cut_off()
		for ball in _balls:
			LightningFx.sparks(self, ball.global_position)
			FireFx.embers(self, ball.global_position)
		queue_free()
		return
	_move(delta)
	_join()


## Keeps the beam. It is made anew if there was no room for it before.
func _join() -> void:
	var rule: PlasmaRule = PlasmaRule.find(self)
	if rule == null:
		return
	if _beam == null or _beam not in rule.beams:
		_beam = rule.join(get_orb.bind(0), get_orb.bind(1), 0.5)
	if _beam != null:
		_beam.time_left = 0.5


func _move(delta: float) -> void:
	_angle += turn * delta
	global_position = player.global_position
	var nav: NavGrid = HordeSim.find(self).nav
	for side in 2:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _angle + PI * side)
		var goal: float = _find_reach(nav, way) * minf(_age / _GROW_TIME, 1.0)
		_reach[side] = minf(lerpf(_reach[side], goal, minf(8.0 * delta, 1.0)), goal)
		var before: Vector3 = _balls[side].global_position
		var place: Vector3 = global_position + way * _reach[side]
		_balls[side].global_position = Vector3(place.x, nav.height_at(place) + _HEIGHT, place.z)
		FireLights.offer(self, _balls[side].global_position, 1.1)
		if _age > _GROW_TIME:
			_touch(before, _balls[side].global_position)


func _find_reach(nav: NavGrid, way: Vector3) -> float:
	var out: float = _STEP
	while out < radius:
		if not nav.is_walkable_at(global_position + way * (out + _STEP)):
			return out
		out += _STEP
	return radius


func _touch(from: Vector3, to: Vector3) -> void:
	var fresh: Dictionary = _touched.get_cut()
	_touched.strip(self, from, to, _TOUCH, hit, (to - from).normalized())
	for foe in LightningTargets.along(self, from, to, _TOUCH, fresh):
		ShockRules.find(self).shock_foe(foe, _SHOCK_TIME, _SHOCK_POWER)
		LightningFx.sparks(self, foe.get_position() + Vector3.UP * 1.1)
