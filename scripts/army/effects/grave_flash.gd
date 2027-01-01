class_name GraveFlash
extends MeshInstance3D
## A burst of cold violet light on the floor: a ring that runs outward, a
## short flash of real light, and it is gone. Necromancy marks every big
## impact with it.
##
## Made in code with GraveFlash.spawn(). Visual only. At most a dozen live
## at once, and more are skipped.

const _TIME: float = 0.5
## Weaker flashes come without real light.
const _LIGHT_FROM: float = 0.5
const _MAX_LIVE: int = 14
const _COLOR: Color = Color(0.6, 0.28, 1.0)

static var _live: int = 0


## `level` is the node it is added to, `strength` how bright it is.
static func spawn(level: Node, origin: Vector3, radius: float, strength: float = 1.0, color: Color = _COLOR) -> void:
	if _live >= _MAX_LIVE:
		return
	var flash: GraveFlash = GraveFlash.new()
	level.add_child(flash)
	flash.global_position = origin + Vector3.UP * 0.1
	flash._play(radius, strength, color)


func _enter_tree() -> void:
	_live += 1


func _exit_tree() -> void:
	_live -= 1


func _play(radius: float, strength: float, color: Color) -> void:
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE * radius * 2.2
	mesh = sheet
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/grave_flash.gdshader")
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("seed", randf() * 40.0)
	material_override = material
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_method(func(age: float) -> void: material.set_shader_parameter("age", age), 0.0, 1.0, _TIME)
	if strength >= _LIGHT_FROM:
		_add_light(tween, radius, strength, color)
	tween.chain().tween_callback(queue_free)


func _add_light(tween: Tween, radius: float, strength: float, color: Color) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.2 * strength
	light.omni_range = radius * 2.0 + 1.0
	light.position.y = 0.8
	add_child(light)
	tween.tween_property(light, "light_energy", 0.0, _TIME * 0.6)
