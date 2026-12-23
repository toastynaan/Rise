class_name HoldingHole
extends WellField
## The black hole of Point of No Return. It opens where the first fired body
## lands, drags everybody near into its middle and crushes them.
##
##   HoldingHole.open(self, place, hit)

const _RADIUS: float = 5.0
const _TIME: float = 1.5
const _PULL: float = 15.0
const _HEIGHT: float = 1.3
const _SIZE: float = 0.75

var _ball: MeshInstance3D
var _floor: MeshInstance3D


static func open(source: Node, place: Vector3, hit: HitInfo) -> void:
	var hole: HoldingHole = HoldingHole.new()
	hole.radius = _RADIUS
	hole.duration = _TIME
	hole.pull_speed = _PULL
	hole.crush_hit = hit
	Level.of(source).add_child(hole)
	hole.global_position = RiftSpots.on_floor(HordeSim.find(source), place)
	VoidFx.implode(source, hole.global_position, _RADIUS)


func _close() -> void:
	VoidFx.implode(self, global_position, _RADIUS * 0.7)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"blast", -3.0)
	super()


func _add_visual() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ball = VoidLook.make_ball(1.4)
	_ball.position.y = _HEIGHT
	add_child(_ball)
	_floor = VoidLook.make_floor(0.8, 5.0)
	_floor.position.y = 0.1
	add_child(_floor)


func _process(_delta: float) -> void:
	var share: float = clampf((duration - _time_left) / 0.15, 0.05, 1.0) * clampf(_time_left / 0.1, 0.05, 1.0)
	var room: float = ClearView.get_room(self, global_position + Vector3.UP * _HEIGHT, 0.5, 2.0)
	_ball.scale = Vector3.ONE * _SIZE * share * lerpf(0.3, 1.0, room)
	_floor.scale = Vector3(radius * share, 1.0, radius * share)
