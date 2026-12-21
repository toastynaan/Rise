extends SceneTree
## The shared part of the scene-builder scripts in this folder. It is not
## run by itself.
##
## A builder extends this file. It makes `_root` and the three materials,
## adds nodes with the helpers below, then calls _save().

const WALL_HEIGHT: float = 5.0

## The root of the scene being built. Every node added is saved with it.
var _root: Node3D
var _floor_material: StandardMaterial3D
var _wall_material: StandardMaterial3D
var _block_material: StandardMaterial3D


## Writes the scene to `path` and ends the script.
func _save(path: String) -> void:
	var packed: PackedScene = PackedScene.new()
	packed.pack(_root)
	var result: Error = ResourceSaver.save(packed, path)
	print("Saved ", path, " result=", result)
	_root.free()
	quit()



## A solid wall. `base` is the middle of the wall's base.
func _add_wall(node_name: String, base: Vector3, size: Vector3) -> void:
	_add_box(node_name, base + Vector3.UP * size.y * 0.5, size, _wall_material)


func _add_box(node_name: String, center: Vector3, size: Vector3, material: StandardMaterial3D) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = center
	_own(body)

	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "CollisionShape3D"
	collider.shape = shape
	body.add_child(collider)
	collider.owner = _root

	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = box
	body.add_child(mesh)
	mesh.owner = _root
	return body


func _add_scene(node_name: String, path: String, position: Vector3) -> Node3D:
	var scene: PackedScene = load(path)
	var node: Node = scene.instantiate()
	node.name = node_name
	_own(node)
	var spatial: Node3D = node as Node3D
	if spatial != null:
		spatial.position = position
	return spatial


## Adds a node that is just a built-in node with one of our scripts on it.
func _add_scripted(node: Node, node_name: String, script_path: String) -> Node:
	node.name = node_name
	node.set_script(load(script_path))
	_own(node)
	return node


func _own(node: Node) -> void:
	_root.add_child(node)
	node.owner = _root


func _make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material
