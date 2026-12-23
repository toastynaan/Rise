class_name SlideTrails
extends Node3D
## The scratches that sliding bodies leave on the floor: thin, pale lines
## that show how the group broke apart. They fade within a second. Visual
## only. Made by GlacialCataclysmRule.

const _CAPACITY: int = 90
const _FADE_TIME: float = 0.9
const _WIDTH: float = 0.34
const _COLOR: Color = Color(0.55, 0.85, 1.0, 0.55)

var slides: IceSlides

var _batch: MultiMesh
## Finished stretches: [from, to, age].
var _old: Array[Array] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	_batch = PooledBatch.add_to(self, _make_line(), material, _CAPACITY, false)
	slides.on_stretch = _add


func _add(from: Vector3, to: Vector3) -> void:
	if _old.size() >= _CAPACITY / 2:
		_old.pop_front()
	_old.append([from, to, 0.0])


func _process(delta: float) -> void:
	var shown: int = 0
	for n in range(_old.size() - 1, -1, -1):
		_old[n][2] += delta
		if _old[n][2] >= _FADE_TIME:
			_old.remove_at(n)
	for line in _old:
		shown = _write(shown, line[0], line[1], 1.0 - line[2] / _FADE_TIME)
	for slide in slides.all:
		shown = _write(shown, slide.start, slide.last, 1.0)
	_batch.visible_instance_count = shown


func _write(slot: int, from: Vector3, to: Vector3, strength: float) -> int:
	var way: Vector3 = to - from
	if slot >= _CAPACITY or Vector2(way.x, way.z).length() < 0.3:
		return slot
	var turn: Basis = Basis.looking_at(way, Vector3.UP).scaled_local(Vector3(_WIDTH, 1.0, way.length()))
	_batch.set_instance_transform(slot, Transform3D(turn, from + Vector3.UP * 0.06))
	_batch.set_instance_color(slot, Color(_COLOR, _COLOR.a * strength))
	return slot + 1


## A flat line 1 m long along -Z. It is widest and brightest at its end, and
## its sides are soft.
func _make_line() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clear: Color = Color(1.0, 1.0, 1.0, 0.0)
	for hand: float in [-0.5, 0.5]:
		var corners: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(hand, 0.0, -1.0)]
		var colors: Array[Color] = [clear, Color.WHITE, clear]
		for n in 3:
			tool.set_color(colors[n])
			tool.add_vertex(corners[n])
	return tool.commit()
