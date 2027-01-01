class_name ForceDisc
extends Node3D
## One disc of a Springboard. It hangs in the air until its time is over or the
## player touches it off the floor. Then it fires them on and slams down on
## what stands below. It works once.

const _HEIGHT: float = 2.3
const _TOUCH: float = 1.7
const _SIZE: float = 1.35
const _OPEN_TIME: float = 0.2
const _SLAM_TIME: float = 0.08

var player: PlayerController
var left: float = 4.0
var radius: float = 3.0
var make_blow: Callable

var _age: float = 0.0
var _is_used: bool = false
var _disc: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_disc = Node3D.new()
	add_child(_disc)
	var pane: CylinderMesh = CylinderMesh.new()
	pane.top_radius = 1.0
	pane.bottom_radius = 1.0
	pane.height = 0.08
	_disc.add_child(ForceLook.make_visual(pane, ForceLook.air(0.05, 1.6)))
	for size: float in [1.0, 0.6]:
		var rim: TorusMesh = TorusMesh.new()
		rim.inner_radius = size - 0.05
		rim.outer_radius = size + 0.02
		rim.rings = 40
		rim.ring_segments = 6
		_disc.add_child(ForceLook.make_visual(rim, ForceLook.glow(0.9)))
	# A faint shaft shows from afar where it hangs.
	var shaft: CylinderMesh = CylinderMesh.new()
	shaft.top_radius = 0.9
	shaft.bottom_radius = 0.9
	shaft.height = _HEIGHT
	shaft.cap_top = false
	shaft.cap_bottom = false
	var light: MeshInstance3D = ForceLook.make_visual(shaft, ForceLook.glow(0.07))
	light.position.y = -_HEIGHT * 0.5
	_disc.add_child(light)


func _physics_process(delta: float) -> void:
	_age += delta
	left -= delta
	if _is_used:
		_disc.position.y = maxf(_disc.position.y - _HEIGHT / _SLAM_TIME * delta, 0.05)
		if left <= 0.0:
			queue_free()
		return
	var open: float = minf(_age / _OPEN_TIME, 1.0) * clampf(left / _OPEN_TIME, 0.0, 1.0)
	_disc.position.y = _HEIGHT + 0.12 * sin(_age * 3.0)
	_disc.scale = Vector3(_SIZE * open + 0.01, 1.0, _SIZE * open + 0.01)
	_disc.rotation.y += delta * 2.0
	if left <= 0.0:
		queue_free()
	elif _age > _OPEN_TIME and not player.is_on_floor() and RiftSpots.flat_distance(player.global_position, global_position) < _TOUCH:
		_fire()


func _fire() -> void:
	var rule: RecoilRule = RecoilRule.of(self)
	if rule == null:
		return
	_is_used = true
	left = 0.16
	var way: Vector3 = RiftSpots.flat(player.get_move_direction())
	if way.length() < 0.1:
		way = rule.flight.way if rule.flight.is_flying() else Vector3.ZERO
	rule.relaunch(way.normalized())
	Hits.circle(self, global_position, radius, make_blow.call())
	ForceFx.burst(self, global_position, radius)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"impact", -4.0)
