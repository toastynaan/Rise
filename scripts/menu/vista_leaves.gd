class_name VistaLeaves
extends RefCounted
## The bushes and the tree crown in the view behind the main menu.
##
##   VistaLeaves.grow(land)
##
## The model has an empty at every place where leaves grow. The first part of its
## name is a kind from _KINDS, and its size is how far the leaves reach. All
## leaves of one kind become one mesh.

## Leaves for each square meter of bush, the length of one, and its colours: in
## the shade, in the light, and how much it shines by itself.
const _KINDS: Dictionary[String, Array] = {
	"crown": [70.0, 0.34, Color("10163a"), Color("2f4a72"), 0.05],
	"dark": [90.0, 0.24, Color("2a1450"), Color("7a3fc0"), 0.10],
	"near": [110.0, 0.22, Color("1d4a48"), Color("86a84e"), 0.05],
	"bright": [44.0, 0.46, Color("1d5048"), Color("9cc455"), 0.06],
	"far": [16.0, 0.50, Color("2c5f80"), Color("74a97a"), 0.10],
}
const _LUMPS: int = 4


static func grow(land: Node3D) -> void:
	for kind in _KINDS:
		var look: Array = _KINDS[kind]
		var bush: MeshInstance3D = MeshInstance3D.new()
		bush.name = "Leaves_" + kind
		bush.mesh = _build(land, kind, look[0], look[1])
		bush.material_override = ForestLook.make_blossom(look[2], look[3], look[4])
		land.add_child(bush)


static func _build(land: Node3D, kind: String, count: float, size: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = hash(kind)
	for place: Node in land.find_children(kind + "_*", "Node3D", false, false):
		var spot: Node3D = place as Node3D
		var reach: float = spot.scale.x
		var leaves: LeafShapes = LeafShapes.new(-reach * 0.8, reach)
		# One large clump, and smaller ones that break its outline.
		leaves.add_clump(Vector3.ZERO, Vector3(reach, reach * 0.72, reach) * 0.78, int(count * reach * reach), size)
		for n in _LUMPS:
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + luck.randf()) / _LUMPS)
			var middle: Vector3 = way * reach * 0.62 + Vector3.UP * reach * luck.randf_range(-0.2, 0.45)
			leaves.add_clump(middle, Vector3.ONE * reach * luck.randf_range(0.30, 0.48), int(count * reach * reach * 0.35), size)
		tool.append_from(leaves.make(), 0, Transform3D(Basis.IDENTITY, spot.position))
	return tool.commit()
