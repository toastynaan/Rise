class_name HitFlash
extends Node
## Hit feedback: briefly flashes a character's meshes when it is hit.
##
## Add as a child node and set `hurtbox` and `visual_root`. Every
## MeshInstance3D under visual_root flashes.
##
## Presentation only. Removing this node changes nothing about gameplay.

@export var hurtbox: Hurtbox
@export var visual_root: Node3D
@export var flash_color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export var flash_time: float = 0.1

var _flash_material: StandardMaterial3D
var _time_left: float = 0.0


func _ready() -> void:
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.albedo_color = flash_color

	hurtbox.hit_received.connect(_on_hit_received)
	set_process(false)


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_set_overlay(null)
		set_process(false)


func _on_hit_received(_hit: HitInfo) -> void:
	_time_left = flash_time
	_set_overlay(_flash_material)
	set_process(true)


func _set_overlay(material: Material) -> void:
	for node: Node in visual_root.find_children("*", "MeshInstance3D"):
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		mesh_instance.material_overlay = material
