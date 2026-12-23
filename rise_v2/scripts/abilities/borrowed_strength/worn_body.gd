class_name WornBody
extends Node3D
## The enemy's body around the player while they Wear the Beast. It takes the
## damage first, up to `absorb`. Made by wear_the_beast.gd.
##
##   body.absorb_left       0 when it is beaten down

const _FADE: float = 0.2

var player: PlayerController
var size: float = 1.0
var tint: Color = Color.WHITE
var absorb_left: float = 40.0

## Whoever shared the player's damage before (Bloodbound). It gets the rest.
var _shared_before: Callable
var _look: ShaderMaterial
var _flash: float = 1.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var body: MeshInstance3D = KiLook.body(0.5)
	_look = body.material_override
	_look.set_shader_parameter("pale", tint)
	_look.set_shader_parameter("deep", tint.darkened(0.6))
	_look.set_shader_parameter("near_fade", Vector2(1.2, 3.0))
	_look.set_shader_parameter("fray", Vector2(-1.0, -0.5))
	add_child(body)
	_shared_before = player.health.share_damage
	player.health.share_damage = _absorb


func _exit_tree() -> void:
	if is_instance_valid(player) and player.health.share_damage == _absorb:
		player.health.share_damage = _shared_before


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta / _FADE, 0.0)
	_look.set_shader_parameter("body", 0.42 + 0.5 * _flash)
	_look.set_shader_parameter("single_walk", Time.get_ticks_msec() * 0.011)
	global_transform = (player.get_node("VisualRoot") as Node3D).get_global_transform_interpolated().scaled_local(Vector3.ONE * size)


func _absorb(amount: float) -> float:
	_flash = 1.0
	var taken: float = minf(amount, absorb_left)
	absorb_left -= taken
	var rest: float = amount - taken
	if rest > 0.0 and _shared_before.is_valid():
		return _shared_before.call(rest)
	return rest
