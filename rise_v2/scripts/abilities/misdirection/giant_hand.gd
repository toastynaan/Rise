class_name GiantHand
extends Node3D
## The Hand from Nowhere (Misdirection, Mythic). A great rift opens in the air
## behind a place, and a hand of light as big as a cart reaches out and slams
## flat on it. Set `hit` and `radius`, add it to the level, then call reach().

const RADIUS: float = 4.0
const _HEIGHT: float = 4.2
const _FALL: float = 0.24
const _REST: float = 0.18
const _FADE: float = 0.25

var hit: HitInfo
var radius: float = RADIUS

var _time: float = 0.0
var _way: Vector3
var _hand: MeshInstance3D
var _arm: MeshInstance3D
var _look: ShaderMaterial


## `seen_from` is the player. The hand comes from the far side, so that it
## never stands between the two.
func reach(place: Vector3, seen_from: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = RiftSpots.on_floor(HordeSim.find(self), place)
	_way = RiftSpots.flat(seen_from - place).normalized()
	if _way == Vector3.ZERO:
		_way = Vector3.FORWARD
	_look = AegisLook.ghost(0.1)
	_look.set_shader_parameter("near_fade", Vector2(3.0, 7.0))
	_hand = SoulLook.show(KiLook.palm(), _look)
	_arm = SoulLook.show(KiLook.arm(), _look)
	add_child(_hand)
	add_child(_arm)
	SpaceTear.open(self, _get_rift(), _way, radius * 1.1, _FALL + _REST)
	Sfx.play(&"spell", -4.0)
	_show()


func _get_rift() -> Vector3:
	return global_position - _way * radius * 0.95 + Vector3.UP * _HEIGHT


func _physics_process(delta: float) -> void:
	var before: float = _time
	_time += delta
	if before < _FALL and _time >= _FALL:
		_land()
	_show()
	if _time >= _FALL + _REST + _FADE:
		queue_free()


func _land() -> void:
	Hits.circle(self, global_position, radius, hit)
	AegisFx.ring(self, global_position, radius)
	VoidFx.ring(self, global_position, radius * 0.7)
	DustClouds.puff(self, global_position, 1.6)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"judgement", -4.0)


func _show() -> void:
	var share: float = clampf(_time / _FALL, 0.0, 1.0)
	share *= share
	var rift: Vector3 = _get_rift()
	var wrist: Vector3 = rift.lerp(global_position - _way * radius * 0.55 + Vector3.UP * 0.5, share)
	# From upright, palm out, to flat on the floor, fingers toward the player.
	var tilt: float = lerpf(0.5, PI * 0.5, share)
	var up: Vector3 = Vector3.UP * cos(tilt) + _way * sin(tilt)
	var side: Vector3 = up.cross(Vector3.UP if absf(up.y) < 0.9 else -_way).normalized()
	_hand.global_transform = Transform3D(Basis(side, up, side.cross(up)) * Basis.from_scale(Vector3.ONE * 1.35 * radius), wrist + up * radius * 0.55)
	_arm.global_transform = SoulLook.aim(rift, wrist + up * 0.3 - rift + Vector3.DOWN * 0.01, Vector3(radius * 2.2, radius * 2.2, maxf(rift.distance_to(wrist + up * radius * 0.3), 0.1)))
	var fade: float = 1.0 - clampf((_time - _FALL - _REST) / _FADE, 0.0, 1.0)
	_look.set_shader_parameter("single_strength", fade * ClearView.get_room(self, wrist, 1.0, 3.5))
