class_name HeavensPalm
extends Node3D
## One huge open hand that drops on a group, flattens it and leaves its print
## in the floor. Normal enemies lie down for a second. Heavy enemies and
## bosses only take the damage. Spirit Fists sends it.
##
## Set the values below, add it to the level, then call drop().

const _FALL_TIME: float = 0.32
const _HEIGHT: float = 7.0
const _STAY: float = 0.12
const _FADE: float = 0.25
const _DOWN_TIME: float = 1.0

var hit: HitInfo
var radius: float = 4.0

var _left: float = _FALL_TIME
var _yaw: float = 0.0
var _hand: MeshInstance3D
var _look: ShaderMaterial


func drop(place: Vector3, yaw: float) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = RiftSpots.on_floor(HordeSim.find(self), place)
	_yaw = yaw
	_look = KiLook.ghost(0.3)
	_look.set_shader_parameter("near_fade", Vector2(3.0, 6.5))
	_hand = SoulLook.show(KiLook.palm(), _look)
	_hand.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * radius * 1.7)
	_hand.position.y = _HEIGHT
	add_child(_hand)
	Telegraph.circle(Level.of(self), global_position, radius, _FALL_TIME, KiLook.TINT)
	var tween: Tween = create_tween()
	tween.tween_property(_hand, "position:y", 0.45, _FALL_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _physics_process(delta: float) -> void:
	if hit == null:
		return
	_left -= delta
	# It must not stand between the camera and the player.
	_look.set_shader_parameter("single_strength", ClearView.get_room(self, _hand.global_position, 1.0, 3.5))
	if _left <= 0.0:
		_land()
		hit = null


func _land() -> void:
	Hits.circle(self, global_position, radius, hit)
	KiFloor.knock_down_near(self, global_position, radius, _DOWN_TIME)
	KiFx.press(self, global_position, _yaw, radius * 1.6)
	KiFx.ring(self, global_position, radius * 1.15)
	DustClouds.puff(self, global_position, 1.4)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"blast", -4.0)
	var tween: Tween = create_tween()
	tween.tween_interval(_STAY)
	tween.tween_property(_hand, "transparency", 1.0, _FADE)
	tween.tween_callback(queue_free)
