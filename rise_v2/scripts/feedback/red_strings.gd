class_name RedStrings
extends Node3D
## The red strings Bloodgrip pulls bodies on.
##
##   RedStrings.of(self).draw(from, to, 0.05)
##
## Call draw() on every tick a string should show. A string that is not
## drawn again is gone in the next tick. There are only so many, and draws
## beyond that are left out.
##
## Visual only.

const _GROUP: String = "red_strings"
const _MOST: int = 72
const _SHADER: Shader = preload("res://shaders/red_string.gdshader")

var _strings: Array[MeshInstance3D] = []
var _used: int = 0
var _tick: int = 0


static func of(source: Node) -> RedStrings:
	var strings: RedStrings = source.get_tree().get_first_node_in_group(_GROUP) as RedStrings
	if strings == null:
		strings = RedStrings.new()
		Level.of(source).add_child(strings)
	return strings


func draw(from: Vector3, to: Vector3, width: float) -> void:
	_start_tick()
	if _used >= _strings.size() or from.distance_squared_to(to) < 0.01:
		return
	_strings[_used].global_transform = ForceLook.stretch(from, to, width)
	_strings[_used].show()
	_used += 1


func get_count() -> int:
	return _used


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# After everything that draws, so that it can hide what was not drawn.
	process_physics_priority = 100
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 1.0
	rod.bottom_radius = 1.0
	rod.height = 1.0
	rod.radial_segments = 6
	rod.rings = 12
	rod.cap_top = false
	rod.cap_bottom = false
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	for n in _MOST:
		var visual: MeshInstance3D = BloodLook.make_visual(rod, material)
		visual.visible = false
		add_child(visual)
		_strings.append(visual)


func _physics_process(_delta: float) -> void:
	_start_tick()
	for n in range(_used, _MOST):
		if not _strings[n].visible:
			break
		_strings[n].hide()


func _start_tick() -> void:
	var tick: int = Engine.get_physics_frames()
	if tick != _tick:
		_tick = tick
		_used = 0
