extends TraitRule
## Red Shell (Blood Reaper, Epic). Shows the shell that healing above full
## health becomes. PlayerBlood fills it and HealthComponent wears it down.

const _SHELL_SHADER: Shader = preload("res://shaders/force_air.gdshader")
const _HEIGHT: float = 0.95

var _shell: MeshInstance3D
var _material: ShaderMaterial = ShaderMaterial.new()
var _strength: float = 0.0


func _ready() -> void:
	_material.shader = _SHELL_SHADER
	_material.set_shader_parameter("tint", Color(0.9, 0.05, 0.08))
	_material.set_shader_parameter("bend", 0.012)
	_material.set_shader_parameter("rim_power", 1.8)
	_shell = BloodLook.make_visual(BloodLook.get_drop(), _material)
	_shell.scale = Vector3(1.7, 2.3, 1.7)
	_shell.position.y = _HEIGHT
	player.add_child(_shell)


func _exit_tree() -> void:
	super()
	_shell.queue_free()
	player.health.shell = 0.0


func _step(delta: float) -> void:
	var share: float = player.health.shell / (player.health.max_health * 0.3)
	if _strength > 0.05 and share <= 0.0:
		BloodFx.burst(self, player.global_position, 2.0)
		_strength = 0.0
	_strength = move_toward(_strength, share, delta * 2.0)
	_shell.visible = _strength > 0.01
	_material.set_shader_parameter("glow", 0.25 + 0.55 * _strength)
	_material.set_shader_parameter("opacity", clampf(_strength * 3.0, 0.0, 1.0))
