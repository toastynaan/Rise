class_name HeartInFoe
extends Node3D
## The second heart of the Second Heart skill. It beats in an enemy, in time
## with the player's. HeartbeatRule asks it where. When the enemy dies, the
## heart hangs where it died and goes on.
##
## Made by second_heart.gd: set the values, then add it to the level.

const _HEIGHT: float = 2.3
const _SIZE: float = 0.8
const _LEAP: float = 9.0
const _LEAP_TIME: float = 0.3

var rule: HeartbeatRule
var foe: Foe
var time_left: float = 6.0
## True if it leaps into another enemy when this one dies (Passed On).
var leaps: bool = false
## Called when its time is up, with the place.
var on_end: Callable

var _place: Vector3
var _heart: Node3D
var _light: OmniLight3D
var _squeeze: float = 0.0
## Seconds left of a leap, and where it began.
var _leaping: float = 0.0
var _leapt_from: Vector3


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_place = foe.get_position()
	_heart = BeatingHeart.make_heart()
	add_child(_heart)
	_light = OmniLight3D.new()
	_light.light_color = BloodLook.LIGHT
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	_heart.add_child(_light)
	_heart.global_position = _place + Vector3.UP * _get_height()


## Where it beats, on the floor.
func get_place() -> Vector3:
	return _place


## A beat, for the look.
func squeeze() -> void:
	_squeeze = 1.0


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		if on_end.is_valid():
			on_end.call(_place)
		queue_free()
		return
	var was_leaping: bool = _leaping > 0.0
	_leaping -= delta
	if foe.is_alive():
		_place = foe.get_position()
		if was_leaping and _leaping <= 0.0:
			rule.beat_now()
	elif leaps:
		_leap()


## With nobody near it waits where it is and looks again.
func _leap() -> void:
	var next: Foe = LightningTargets.toughest(self, _place, _LEAP)
	if next == null:
		return
	foe = next
	_leapt_from = _heart.global_position
	_leaping = _LEAP_TIME
	BloodFx.tendril(self, _leapt_from, next.get_position() + Vector3.UP * 1.2, 0.12)


func _process(delta: float) -> void:
	_squeeze = maxf(_squeeze - delta * 4.0, 0.0)
	var goal: Vector3 = _place + Vector3.UP * _get_height()
	if _leaping > 0.0:
		var share: float = 1.0 - _leaping / _LEAP_TIME
		goal = _leapt_from.lerp(goal, share) + Vector3.UP * sin(share * PI) * 1.2
		_heart.global_position = goal
	else:
		_heart.global_position = _heart.global_position.lerp(goal, minf(delta * 14.0, 1.0))
	_heart.scale = Vector3.ONE * _SIZE * (0.85 + 0.5 * _squeeze) * minf(time_left * 4.0, 1.0)
	_light.light_energy = 2.0 * _squeeze
	# From the side it does not look like a heart.
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		_heart.global_rotation.y = camera.global_rotation.y


## Over the head of whoever carries it.
func _get_height() -> float:
	var boss: BigEnemy = foe.get_boss()
	if boss != null and foe.is_alive():
		return _HEIGHT * boss.body_scale
	var horde: HordeSim = HordeSim.find(self)
	var index: int = foe.get_index()
	if index != -1:
		return _HEIGHT * horde.enemy_types[horde.agents.type_ids[index]].body_scale
	return 1.4
