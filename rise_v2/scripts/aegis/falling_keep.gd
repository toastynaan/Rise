class_name FallingKeep
extends Node3D
## The Falling Keep of a Bastion: a shadow follows the player for a second,
## then a keep of light drops on that spot. It crushes everyone within its
## radius, leaves the player unharmed and breaks marked walls.
##
## Set the fields, then add it to the level.

const _SHADOW_TIME: float = 1.0

var player: PlayerController
var hit: HitInfo
var radius: float = 7.0

var _time: float = 0.0
var _shadow: MeshInstance3D
var _look: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = AegisLook.ground()
	_look.set_shader_parameter("shade", 1.0)
	_look.set_shader_parameter("radius", radius)
	_shadow = SoulLook.show(AegisLook.plane(), _look)
	add_child(_shadow)
	Sfx.play(&"spell", -6.0)


func _physics_process(delta: float) -> void:
	_time += delta
	var share: float = minf(_time / _SHADOW_TIME, 1.0)
	_shadow.scale = Vector3(radius, 1.0, radius) * (0.35 + 0.65 * share)
	_shadow.position.y = 0.07
	_look.set_shader_parameter("strength", 0.35 + 0.5 * share)
	global_position = RiftSpots.on_floor(HordeSim.find(self), player.global_position)
	if _time < _SHADOW_TIME:
		return
	var one: AegisHammers.Drop = AegisHammers.of(self).drop(null, hit, radius)
	one.place = global_position
	one.shape = AegisLook.keep()
	one.size = radius / 5.0
	one.height = 18.0
	one.is_huge = true
	one.yaw = 0.0
	one.breaks_walls = radius
	queue_free()
