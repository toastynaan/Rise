class_name Perch
extends Node3D
## The Perch, Ice Prison with the White Crane Fusion. The bars grow into a
## pillar around the prisoner. The player can land on top and stand there out
## of the crowd's reach. Then it cracks. WhiteCraneRule moves the player.
##
## Added to an IcePrison as a child. One stands at a time.

const _GROUP: String = "perch"
const _LOWEST: float = 2.15
const _TALLEST: float = 3.6
const _PER_BODY: float = 1.95
const _COLUMNS: int = 6

var prison: IcePrison
var stand_time: float = 2.0

var _top: float = _LOWEST
var _is_used: bool = false


static func find(source: Node) -> Perch:
	for node in source.get_tree().get_nodes_in_group(_GROUP):
		if not node.is_queued_for_deletion():
			return node
	return null


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_top = clampf(_PER_BODY * prison.size, _LOWEST, _TALLEST)
	_build()
	scale = Vector3(1.0, 0.05, 1.0)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_standing() -> bool:
	return prison.is_shut()


func can_be_used() -> bool:
	return not _is_used and is_standing()


## The player stands on it now. The prison holds at least that long.
func use() -> void:
	_is_used = true
	prison.hold_on(stand_time + 0.1)
	FrostFx.ring(self, get_top(), 1.0)


func get_top() -> Vector3:
	return global_position + Vector3.UP * _top


func get_key() -> int:
	return prison.foe.get_key()


func crack() -> void:
	if prison.is_shut():
		prison.crack()
		FrostFx.burst(self, get_top(), 1.6)


## Columns with a flat slab on them, open between, so that the prisoner shows.
func _build() -> void:
	var out: float = 0.72 * minf(prison.size, 1.9)
	var column: CylinderMesh = CylinderMesh.new()
	column.top_radius = 0.13
	column.bottom_radius = 0.2
	column.height = _top
	column.radial_segments = 5
	column.rings = 1
	var slab: CylinderMesh = CylinderMesh.new()
	slab.top_radius = out + 0.22
	slab.bottom_radius = out - 0.05
	slab.height = 0.26
	slab.radial_segments = 7
	slab.rings = 1
	var ice: ShaderMaterial = FrostLook.ice_single(1.8)
	for n in _COLUMNS:
		var place: Vector3 = Vector3(out, _top * 0.5, 0.0).rotated(Vector3.UP, TAU * n / _COLUMNS)
		_add(column, ice, place)
	_add(slab, ice, Vector3.UP * (_top - 0.13))


func _add(mesh: Mesh, ice: Material, place: Vector3) -> void:
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = ice
	visual.position = place
	add_child(visual)
