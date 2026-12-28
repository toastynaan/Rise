extends "res://tools/scene_builder.gd"
## The things that stand in the movement yard, one function for each kind. It
## is not run by itself: tools/build_movement_yard.gd extends it and says
## where everything goes.

## As thick and on the same layer as the trunks in ForestTrees.
const TRUNK_RADIUS: float = 0.55
const TRUNK_TALL: float = 9.0
const TREE_LAYER: int = 32
## The colour of numbers and edges.
const PALE: Color = Color("ece6d6")

## The shape of the ground. The builder makes it first.
var _ground: GroundHeights
var _mark_count: int = 0


func _add_trunk(node_name: String, foot: Vector3, bark: Material) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = foot
	body.collision_layer = TREE_LAYER
	body.collision_mask = 0
	_own(body)
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = TRUNK_RADIUS
	shape.height = TRUNK_TALL
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = TRUNK_TALL * 0.5
	body.add_child(collider)
	collider.owner = _root
	var trunk: CylinderMesh = CylinderMesh.new()
	trunk.bottom_radius = TRUNK_RADIUS
	trunk.top_radius = TRUNK_RADIUS * 0.8
	trunk.height = TRUNK_TALL
	trunk.radial_segments = 9
	trunk.material = bark
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = trunk
	mesh.position.y = TRUNK_TALL * 0.5
	body.add_child(mesh)
	mesh.owner = _root


## A post with a flame. Nothing to run into.
func _add_lamp(foot: Vector3) -> void:
	var post: BoxMesh = BoxMesh.new()
	post.size = Vector3(0.18, 2.5, 0.18)
	post.material = _wall_material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = post
	mesh.name = "Lamp%02d" % (_torch_count + 1)
	mesh.position = foot + Vector3.UP * 1.25
	_own(mesh)
	_add_torch(foot, Vector3(-signf(foot.x), 0.0, 0.0))


func _add_block(node_name: String, middle: Vector3, count: Vector2i, gap: float, jitter: float, looks_at: Vector3) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 17
	var spots: PackedVector3Array = PackedVector3Array()
	for row in count.y:
		for column in count.x:
			var offset: Vector3 = Vector3(column - (count.x - 1) * 0.5, 0.0, row - (count.y - 1) * 0.5) * gap
			offset += Vector3(dice.randf_range(-jitter, jitter), 0.0, dice.randf_range(-jitter, jitter))
			spots.append(_ground.put(middle + offset))
	var crowd: Node = _add_scripted(Node.new(), node_name, "res://scripts/world/yard_crowd.gd")
	crowd.set("spots", spots)
	crowd.set("looks_at", looks_at)


## A flat bar of light on the ground. Nobody can trip over it.
func _add_strip(place: Vector3, size: Vector2, color: Color) -> void:
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(size.x, 0.04, size.y)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	bar.material = material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = bar
	mesh.position = place + Vector3.UP * 0.01
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own_mark(mesh)


## Text in the open. Without a turn it is read by someone who looks north.
func _add_text(text: String, place: Vector3, turn: Vector3, tall: float) -> void:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font = load("res://resources/ui/hud_font.tres")
	label.font_size = 160
	label.pixel_size = tall / 160.0
	label.modulate = PALE
	label.outline_modulate = Color("0a101b")
	label.outline_size = 24
	# From behind it would be mirrored.
	label.double_sided = false
	label.position = place
	label.rotation_degrees = turn
	_own_mark(label)


func _own_mark(mark: Node3D) -> void:
	_mark_count += 1
	mark.name = "Mark%02d" % _mark_count
	_own(mark)
