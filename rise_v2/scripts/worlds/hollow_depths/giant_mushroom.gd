class_name GiantMushroom
extends RuinColumn
## A mushroom as tall as a house. Hit hard, it falls the way it was hit, like a
## column, and bursts into spores. Only its stem is solid.
##
##   GiantMushroom.stand(world, at, yaw, 7.0)

const _SPORES: Color = Color(0.36, 0.86, 0.78)
const _CRUSH: float = 0.7
const _PIECES: int = 5
const _CAP: Color = Color(0.20, 0.40, 0.44)
const _STEM: Color = Color(0.50, 0.58, 0.58)
const _GILLS: Color = Color(0.22, 0.86, 0.76)

var _kind: int = 0


static func stand(world: WorldFloor, at: Vector2, yaw: float, height: float) -> GiantMushroom:
	var mushroom: GiantMushroom = GiantMushroom.new()
	mushroom._kind = world.dice.randi_range(0, 2)
	var tall: float = snappedf(height, 1.0)
	mushroom.size = Vector3(tall * 0.2, tall, tall * 0.2)
	mushroom.break_force = 9.0
	mushroom.color = _STEM
	return world.put(world.add(mushroom, "GiantMushroom"), at, yaw) as GiantMushroom


func _build_chunk_meshes() -> void:
	_visual = _make_part(CaveShapes.get_mushroom_stem(_kind, size.y), ForestLook.get_flat(_STEM))
	add_child(_visual)
	_visual.add_child(_make_part(CaveShapes.get_mushroom_cap(_kind, size.y), ForestLook.get_flat(_CAP)))
	var gills: MeshInstance3D = _make_part(CaveShapes.get_mushroom_gills(_kind, size.y), ForestLook.make_glow(_GILLS, 0.45))
	gills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(gills)


func _make_part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	return part


func _land() -> void:
	_visual.visible = false
	var end: Vector3 = global_position + _way * size.y
	Crush.line(self, global_position + _way, end, 1.4, _CRUSH, &"giant_mushroom")
	Crush.line(self, end, end + _way * 0.1, size.y * 0.42, _CRUSH, &"giant_mushroom")
	RockPieces.throw(self, end + Vector3.UP, size.y * 0.24, _PIECES * 2, _way * 4.0, ForestLook.get_flat(_CAP))
	RockPieces.throw(self, global_position + _way * size.y * 0.4 + Vector3.UP * 0.5, size.x * 0.6, _PIECES, Vector3.ZERO, ForestLook.get_flat(_STEM))
	for step in 3:
		DustClouds.puff(self, end + Vector3(step - 1.0, 1.0 + step, 1.0 - step), 2.2, _SPORES)
	GameEvents.camera_shake_requested.emit(0.22)
	Sfx.play(&"impact")
	Destruction.blast(get_tree(), end + Vector3.UP, size.y * 0.35, 10.0)
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(end, find, 3)
