class_name IceSwords
extends IceSpikes
## Row of Swords: sword blades of ice that stand in the floor, point up. All
## of the level's are one batch. Visual only.
##
##   IceSwords.plant(self, place, 1.6, 0.5, 4.0, lean)    as IceSpikes.raise

const _SWORD_GROUP: String = "ice_swords"

static var _blade: ArrayMesh


static func plant(source: Node, place: Vector3, height: float, width: float, seconds: float, lean: Vector3 = Vector3.ZERO) -> void:
	var swords: IceSwords = source.get_tree().get_first_node_in_group(_SWORD_GROUP) as IceSwords
	if swords == null:
		swords = IceSwords.new()
		Level.of(source).add_child(swords)
	swords._add(place, height, width, seconds, lean)


## A blade 1 m high and half a meter wide, standing on its origin. Swords in
## the floor and the pendulum share it.
static func get_blade() -> ArrayMesh:
	if _blade == null:
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		var tip: Vector3 = Vector3(0.0, 1.0, 0.0)
		var low: Array[Vector3] = _get_section(0.0, 0.2)
		var high: Array[Vector3] = _get_section(0.8, 0.25)
		for n in 4:
			var next: int = (n + 1) % 4
			for corner: Vector3 in [low[n], low[next], high[next], low[n], high[next], high[n], high[n], high[next], tip]:
				tool.add_vertex(corner)
		tool.generate_normals()
		_blade = tool.commit()
	return _blade


static func _get_section(height: float, half_width: float) -> Array[Vector3]:
	return [Vector3(half_width, height, 0.0), Vector3(0.0, height, 0.07), Vector3(-half_width, height, 0.0), Vector3(0.0, height, -0.07)]


func _enter_tree() -> void:
	add_to_group(_SWORD_GROUP)


func _get_mesh() -> Mesh:
	return get_blade()


## The crystal paint needs a mesh that knows where its edges are. This one does not.
func _get_look() -> ShaderMaterial:
	return FrostLook.ice()


func _get_tint() -> Color:
	return FrostLook.TINT
