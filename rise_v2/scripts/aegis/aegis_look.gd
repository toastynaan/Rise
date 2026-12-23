class_name AegisLook
extends RefCounted
## The shapes and materials that the Aegis school shares, all made in code.
## Visual only. Plates lie in the XY plane, about 1 m high, facing -Z.
##
##   kite()      a kite shield           tower()   a tall square shield
##   mirror()    2.6 m tall, foot at 0   hammer()  2.2 m, head down, foot at 0
##   blade()     the flat of a huge sword, 2.6 m tall, its point at 0
##   keep()      a tower with battlements, 5 m wide and 7 m high
##   shard()     a splinter of a shield
##   light(), glass(is_dark), ground(), ghost(0.3)   the materials

const TINT: Color = Color("ffc65a")
const PALE: Color = Color(1.0, 0.94, 0.76)
const DEEP: Color = Color(0.92, 0.6, 0.2)

static var _meshes: Dictionary = {}
static var _light: ShaderMaterial
static var _glass: Array[ShaderMaterial] = []


static func kite() -> Mesh:
	if not _meshes.has(&"kite"):
		_meshes[&"kite"] = _plate(PackedVector2Array([Vector2(0.0, 0.5), Vector2(0.2, 0.47), Vector2(0.37, 0.4), Vector2(0.4, 0.2), Vector2(0.37, 0.0), Vector2(0.28, -0.22), Vector2(0.14, -0.41), Vector2(0.0, -0.52), Vector2(-0.14, -0.41), Vector2(-0.28, -0.22), Vector2(-0.37, 0.0), Vector2(-0.4, 0.2), Vector2(-0.37, 0.4), Vector2(-0.2, 0.47)]), 0.13)
	return _meshes[&"kite"]


static func tower() -> Mesh:
	if not _meshes.has(&"tower"):
		_meshes[&"tower"] = _plate(PackedVector2Array([Vector2(0.0, 0.54), Vector2(0.16, 0.52), Vector2(0.3, 0.46), Vector2(0.32, 0.2), Vector2(0.32, -0.2), Vector2(0.3, -0.47), Vector2(0.15, -0.5), Vector2(0.0, -0.5), Vector2(-0.15, -0.5), Vector2(-0.3, -0.47), Vector2(-0.32, -0.2), Vector2(-0.32, 0.2), Vector2(-0.3, 0.46), Vector2(-0.16, 0.52)]), 0.12)
	return _meshes[&"tower"]


static func mirror() -> Mesh:
	if not _meshes.has(&"mirror"):
		var outline: PackedVector2Array = PackedVector2Array([Vector2(0.75, -1.25), Vector2(0.75, -0.4), Vector2(0.75, 0.55)])
		for n in 9:
			outline.append(Vector2(cos(PI * n / 8.0), sin(PI * n / 8.0)) * 0.75 + Vector2(0.0, 0.6))
		outline.append_array(PackedVector2Array([Vector2(-0.75, 0.55), Vector2(-0.75, -0.4), Vector2(-0.75, -1.25), Vector2(0.0, -1.25)]))
		_meshes[&"mirror"] = _plate(outline, 0.0, 1.25)
	return _meshes[&"mirror"]


static func blade() -> Mesh:
	if not _meshes.has(&"blade"):
		_meshes[&"blade"] = _plate(PackedVector2Array([Vector2(0.0, -1.3), Vector2(0.38, -0.95), Vector2(0.5, 0.0), Vector2(0.5, 0.72), Vector2(0.98, 0.74), Vector2(0.98, 0.95), Vector2(0.12, 0.98), Vector2(0.12, 1.3), Vector2(-0.12, 1.3), Vector2(-0.12, 0.98), Vector2(-0.98, 0.95), Vector2(-0.98, 0.74), Vector2(-0.5, 0.72), Vector2(-0.5, 0.0), Vector2(-0.38, -0.95)]), 0.0, 1.3)
	return _meshes[&"blade"]


static func shard() -> Mesh:
	if not _meshes.has(&"shard"):
		_meshes[&"shard"] = _plate(PackedVector2Array([Vector2(0.05, 0.3), Vector2(0.17, 0.02), Vector2(0.03, -0.24), Vector2(-0.14, -0.06)]), 0.02)
	return _meshes[&"shard"]


static func hammer() -> Mesh:
	if not _meshes.has(&"hammer"):
		var pieces: MeshPieces = MeshPieces.new()
		pieces.box(Vector3(0.0, 0.32, 0.0), Vector3(1.0, 0.56, 0.6), PALE)
		pieces.box(Vector3(0.56, 0.32, 0.0), Vector3(0.14, 0.68, 0.72), PALE)
		pieces.box(Vector3(-0.56, 0.32, 0.0), Vector3(0.14, 0.68, 0.72), PALE)
		pieces.rod(Vector3(0.0, 0.6, 0.0), Vector3(0.0, 2.1, 0.0), 0.08, PALE)
		pieces.ball(Vector3(0.0, 2.15, 0.0), Vector3.ONE * 0.13, PALE)
		_meshes[&"hammer"] = pieces.commit()
	return _meshes[&"hammer"]


static func keep() -> Mesh:
	if not _meshes.has(&"keep"):
		var pieces: MeshPieces = MeshPieces.new()
		pieces.box(Vector3(0.0, 3.0, 0.0), Vector3(4.2, 6.0, 4.2), PALE)
		pieces.box(Vector3(0.0, 6.1, 0.0), Vector3(5.0, 0.5, 5.0), PALE)
		for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
			pieces.rod(Vector3(corner.x * 2.3, 0.0, corner.y * 2.3), Vector3(corner.x * 2.3, 6.8, corner.y * 2.3), 0.62, PALE)
			pieces.box(Vector3(corner.x * 2.25, 6.6, 0.0), Vector3(0.45, 0.7, 0.9), PALE)
			pieces.box(Vector3(0.0, 6.6, corner.y * 2.25), Vector3(0.9, 0.7, 0.45), PALE)
		_meshes[&"keep"] = pieces.commit()
	return _meshes[&"keep"]


## One material for every plate. Each sets its own instance value `strength`.
static func light() -> ShaderMaterial:
	if _light == null:
		_light = _make(preload("res://shaders/aegis_light.gdshader"))
	return _light


## Thins a plate out while it is between the camera and the player.
static func clear_view(plate: MeshInstance3D, size: float) -> void:
	var room: float = ClearView.get_room(plate, plate.global_position, 0.5 * size, 1.3 * size)
	plate.set_instance_shader_parameter(&"strength", lerpf(0.15, 1.0, room))


static func glass(is_dark: bool) -> ShaderMaterial:
	if _glass.is_empty():
		for dark: float in [0.0, 1.0]:
			var look: ShaderMaterial = _make(preload("res://shaders/aegis_mirror.gdshader"))
			look.set_shader_parameter("dark", dark)
			_glass.append(look)
	return _glass[1 if is_dark else 0]


static func ground() -> ShaderMaterial:
	return _make(preload("res://shaders/aegis_ground.gdshader"))


## Bright outline and thin middle, for round shapes and bodies.
static func ghost(body: float) -> ShaderMaterial:
	var look: ShaderMaterial = KiLook.ghost(body)
	look.set_shader_parameter("deep", DEEP)
	look.set_shader_parameter("pale", PALE)
	return look


## A mannequin of light: the reflection of whoever struck.
static func body(solid: float) -> MeshInstance3D:
	var visual: MeshInstance3D = KiLook.body(solid)
	var look: ShaderMaterial = visual.material_override
	look.set_shader_parameter("deep", DEEP)
	look.set_shader_parameter("pale", PALE)
	return visual


static func plane() -> PlaneMesh:
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	return mesh


static func _make(shader: Shader) -> ShaderMaterial:
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = shader
	return look


## A curved plate inside `outline`. UV.x runs from 0 in the middle to 1 at the
## rim, UV2 is the place on it.
static func _plate(outline: PackedVector2Array, bulge: float, lift: float = 0.0) -> ArrayMesh:
	var rings: Array[float] = [0.0, 0.35, 0.65, 0.85, 1.0]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in rings.size() - 1:
		for n in outline.size():
			var a: Vector2 = outline[n]
			var b: Vector2 = outline[(n + 1) % outline.size()]
			for corner: Array in [[a, ring], [b, ring + 1], [b, ring], [a, ring], [a, ring + 1], [b, ring + 1]]:
				var share: float = rings[corner[1]]
				var place: Vector2 = corner[0] * share
				tool.set_uv(Vector2(share, 0.0))
				tool.set_uv2(place)
				tool.add_vertex(Vector3(place.x, place.y + lift, -bulge * (1.0 - share * share)))
	tool.index()
	tool.generate_normals()
	return tool.commit()
