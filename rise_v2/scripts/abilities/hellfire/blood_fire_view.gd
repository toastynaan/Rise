class_name BloodFireView
extends Node3D
## Draws the fire that runs along spilled blood: a glowing line on the floor
## that turns to soot, and dark red flames that leap highest at the front.
## Visual only. Made by HellfireRule.

## Seconds the scorched floor stays once a fire is out.
const SOOT_TIME: float = 1.6
const _MOST_FLOORS: int = 400
const _MOST_FLAMES: int = 640
const _FLOOR_SIZE: float = 0.82
const _FRONT_TIME: float = 0.3
const _FAR: float = 40.0

var rule: HellfireRule

var _floor: MultiMeshInstance3D
var _flames: FlameCards
var _buffer: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_floor = FirePatchesView.make_floor(_MOST_FLOORS)
	HellfireLook.redden_floor(_floor)
	add_child(_floor)
	_buffer.resize(_MOST_FLOORS * 16)
	_flames = FlameCards.make(_MOST_FLAMES)
	HellfireLook.redden(_flames)
	add_child(_flames)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye: Vector3 = camera.global_position
	_flames.clear()
	var shown: int = 0
	for fire in rule.fires:
		if shown >= _MOST_FLOORS:
			break
		var left: float = 1.0 - clampf(fire.age / fire.life, 0.0, 1.0)
		var soot: float = clampf((fire.life + SOOT_TIME - fire.age) / SOOT_TIME, 0.0, 1.0)
		var front: float = 1.0 - clampf(fire.age / _FRONT_TIME, 0.0, 1.0)
		FirePatchesView.write_floor(_buffer, shown, fire.place, _FLOOR_SIZE, fire.look_seed, sqrt(left) * 1.35 + front * 1.6, soot, 0.15)
		shown += 1
		if left > 0.0 and eye.distance_squared_to(fire.place) < _FAR * _FAR:
			_add_flames(fire, left, front)
	if shown > 0:
		_floor.multimesh.buffer = _buffer
	_floor.multimesh.visible_instance_count = shown
	_flames.show_cards()


## The front throws one tall flame up. A smaller one burns on behind it.
func _add_flames(fire: HellfireRule.Fire, left: float, front: float) -> void:
	var own: float = fire.look_seed
	var nudge: Vector3 = Vector3(own - 0.5, 0.0, fmod(own * 7.0, 1.0) - 0.5) * 0.5
	var tall: float = (0.75 + own * 0.5) * sqrt(left)
	_flames.add(fire.place + nudge, 0.75 + own * 0.3, tall, own, 0.4 + 0.6 * left, 0.0, 0.25)
	if front > 0.0:
		_flames.add(fire.place - nudge, 0.85, 1.1 + 1.1 * front, 1.0 - own, 0.5 + 0.9 * front)
		FireLights.offer(self, fire.place, 0.8 * front)
	else:
		FireLights.offer(self, fire.place, 0.12 * left)
