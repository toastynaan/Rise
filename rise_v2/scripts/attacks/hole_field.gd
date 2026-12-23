class_name HoleField
extends WellField
## The Black Hole of the Riftwalker. It counts as a gravity well while it is
## open. When it closes it crushes what it dragged in. With `has_far_side`
## the survivors fall out of a White Hole onto the next thickest group.
##
## Made in code by the Black Hole skill. Set the values of WellField too.

const _CRUSH_SHARE: float = 0.7
const _HEIGHT: float = 2.1
const _SIZE: float = 1.05
const _MOST_FALLING: int = 40
const _WHITE_NEAREST: float = 7.0
const _WHITE_FURTHEST: float = 24.0
const _FALL_HEIGHT: float = 5.0
const _FALL_REACH: float = 1.4
const _SPREAD: float = 0.45

var has_far_side: bool = false
## Damage of a body's fall, on itself and on what it lands on.
var fall_damage: float = 0.0

var _ball: MeshInstance3D
var _floor: MeshInstance3D


func _process(_delta: float) -> void:
	var left: float = clampf(_time_left / duration, 0.0, 1.0)
	var open: float = smoothstep(0.0, 0.12, 1.0 - left)
	_floor.scale = Vector3(radius, 1.0, radius) * lerpf(0.55, 1.0, left)
	VoidLook.set_value(_floor, &"fade", open)
	var room: float = lerpf(0.4, 1.0, ClearView.get_room(self, global_position + Vector3.UP * _HEIGHT, 1.0, 2.8))
	_ball.scale = Vector3.ONE * _SIZE * open * room * (1.0 + 0.05 * sin(left * 60.0))


func _close() -> void:
	var middle: Vector3 = global_position
	Hits.circle(self, middle, radius * _CRUSH_SHARE, crush_hit)
	_horde.status.rift.burden_tough(middle, radius * _CRUSH_SHARE)
	VoidFx.implode(self, middle, radius)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"blast")
	if has_far_side:
		_pour_out(middle)
	queue_free()


## The White Hole.
func _pour_out(middle: Vector3) -> void:
	var player: PlayerController = PlayerController.find(self)
	var over: Vector3 = RiftSpots.find_other_group(_horde, player.global_position, _WHITE_FURTHEST, middle, _WHITE_NEAREST)
	if not over.is_finite():
		return
	var agents: HordeAgents = _horde.agents
	var fallen: int = 0
	for index in _horde.query_circle(middle, radius * _CRUSH_SHARE):
		if fallen >= _MOST_FALLING:
			break
		if not _horde.status.rift.relocate(index, over + RiftSpots.slot(fallen, _SPREAD), true):
			continue
		fallen += 1
		_horde.bodies.toss(index, Vector3.ZERO, fall_damage, &"black_hole")
		agents.impact_radii[index] = _FALL_REACH
		agents.fall_speeds[index] = 0.0
		agents.positions[index].y += _FALL_HEIGHT * randf_range(0.8, 1.15)
		agents.previous_positions[index] = agents.positions[index]
	var ring: WhiteHole = WhiteHole.new()
	Level.of(self).add_child(ring)
	ring.global_position = over + Vector3.UP * (_FALL_HEIGHT + 0.6)


func _add_visual() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_floor = VoidLook.make_floor(0.85, 3.2)
	_floor.position.y = 0.1
	add_child(_floor)
	_ball = VoidLook.make_ball(1.3)
	_ball.position.y = _HEIGHT
	add_child(_ball)
