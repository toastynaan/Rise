class_name ChestArch
extends Node3D
## The broken arch over a chest, so that it is known from afar. The great
## chest has a higher one with a beam of light, until someone opens it.
## Only for the eye: nobody bumps into it.

@export var is_great: bool = false

var _beam: LightBeam


func _ready() -> void:
	var size: Vector3 = Vector3(3.6, 4.6, 0.9)
	if is_great:
		size = Vector3(5.2, 7.5, 1.2)
	var arch: MeshInstance3D = MeshInstance3D.new()
	arch.mesh = RuinShapes.make_arch(size)
	arch.material_override = ForestLook.get_masonry()
	add_child(arch)
	Ivy.hang_on_arch(arch, size, roundi(global_position.x))
	if is_great:
		_beam = LightBeam.make(ForestLook.GOLD)
		add_child(_beam)
		_watch_chest.call_deferred()


func _watch_chest() -> void:
	for node in get_tree().get_nodes_in_group(Chest.GROUP):
		if (node as Node3D).global_position.distance_to(global_position) < 2.0:
			node.tree_exiting.connect(_go_dark)


func _go_dark() -> void:
	if is_inside_tree():
		_beam.fade_out()
