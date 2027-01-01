class_name StormWheel
extends Node3D
## A wheel of standing lightning that turns on the spot: Thunder Without a
## Sky, the last step of the Dimensional Storm class line. Whoever a spoke
## sweeps over is struck, twice a second at most.
##
##   StormWheel.turn(self, place, 6.0, hit)
##
## The spokes are steady lines and never flash.

const _SPOKES: int = 6
const _TIME: float = 5.0
const _TURN: float = 0.9
const _HALF_WIDTH: float = 0.5
const _AGAIN_AFTER: float = 0.5
const _STRIKE_TICKS: int = 4
const _DRAW_TICKS: int = 5
const _DRAWN_FOR: float = 0.16
const _CHEST: float = 1.0

var _radius: float
var _hit: HitInfo
var _time_left: float = _TIME
var _angle: float = 0.0
var _tick: int = 0
var _cuts: CutOnce = CutOnce.new()
var _hub: MeshInstance3D


static func turn(source: Node, place: Vector3, radius: float, hit: HitInfo) -> void:
	var wheel: StormWheel = StormWheel.new()
	wheel._radius = radius
	wheel._hit = hit
	wheel.position = place
	Level.of(source).add_child(wheel)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cuts.again_after = _AGAIN_AFTER
	_hub = VoidLook.make_ball(1.4)
	_hub.position.y = _CHEST
	add_child(_hub)


func _process(_delta: float) -> void:
	var room: float = lerpf(0.4, 1.0, ClearView.get_room(self, _hub.global_position, 0.7, 2.0))
	_hub.scale = Vector3.ONE * 0.42 * room * clampf(_time_left / 0.3, 0.05, 1.0)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return
	_tick += 1
	_angle += _TURN * delta
	var is_strike: bool = _tick % _STRIKE_TICKS == 0
	var is_drawn: bool = _tick % _DRAW_TICKS == 0
	for n in _SPOKES if is_strike or is_drawn else 0:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _angle + TAU * n / _SPOKES)
		var end: Vector3 = global_position + way * _radius
		if is_strike:
			_cuts.strip(self, global_position, end, _HALF_WIDTH, _hit, way.cross(Vector3.DOWN))
		if is_drawn:
			# It is drawn a little ahead, where it will be when it fades.
			var lead: Vector3 = way.rotated(Vector3.UP, _TURN * _DRAWN_FOR * 0.4) * _radius
			var up: Vector3 = Vector3.UP * _CHEST
			LightningBolts.draw(self, global_position + up, global_position + lead + up, 0.34, _DRAWN_FOR, 0.25, DimensionalStormRule.TINT)
