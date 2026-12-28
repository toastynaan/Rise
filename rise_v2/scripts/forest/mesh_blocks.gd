class_name MeshBlocks
extends RefCounted
## Builds one mesh out of simple blocks with flat faces.
##
##   var blocks: MeshBlocks = MeshBlocks.new()
##   blocks.add_box(Vector3(0, 1, 0), Vector3(1, 2, 1))
##   blocks.add_drum(Vector3.ZERO, 0.8, 0.6, 3.0, 8)
##   mesh = blocks.make()

var _tool: SurfaceTool = SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_smooth_group(-1)


## A box around `middle`. `turn` tilts it.
func add_box(middle: Vector3, size: Vector3, turn: Basis = Basis.IDENTITY) -> void:
	var half: Vector3 = size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var out: Vector3 = Vector3.ZERO
			out[axis] = side
			var a: Vector3 = Vector3.ZERO
			a[(axis + 1) % 3] = 1.0
			var b: Vector3 = Vector3.ZERO
			b[(axis + 2) % 3] = 1.0
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				corners.append(middle + turn * ((out + a * corner.x + b * corner.y) * half))
			_add_face(corners, turn * out)


## A round block of `sides` faces that stands on `foot`. `top_shift` pushes
## its top aside, so that it leans.
func add_drum(foot: Vector3, low_radius: float, high_radius: float, height: float, sides: int, top_shift: Vector3 = Vector3.ZERO) -> void:
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for n in sides:
		var out: Vector3 = Vector3(cos(TAU * n / sides), 0.0, sin(TAU * n / sides))
		low.append(foot + out * low_radius)
		high.append(foot + top_shift + out * high_radius + Vector3.UP * height)
	for n in sides:
		var next: int = (n + 1) % sides
		_add_face([low[n], low[next], high[next], high[n]] as Array[Vector3], (low[n] + low[next]) * 0.5 - foot)
	_add_face(high, Vector3.UP)
	_add_face(low, Vector3.DOWN)


## A round beam from one place to another, as thick as the two radii say.
func add_limb(from: Vector3, to: Vector3, from_radius: float, to_radius: float, sides: int = 6) -> void:
	var way: Vector3 = (to - from).normalized()
	var turn: Basis = Basis(Quaternion(Vector3.UP, way))
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for n in sides:
		var out: Vector3 = turn * Vector3(cos(TAU * n / sides), 0.0, sin(TAU * n / sides))
		low.append(from + out * from_radius)
		high.append(to + out * to_radius)
	for n in sides:
		var next: int = (n + 1) % sides
		_add_face([low[n], low[next], high[next], high[n]] as Array[Vector3], (low[n] + low[next]) * 0.5 - from)
	_add_face(high, way)


## Limbs one after the other. `radii` has one entry for each point.
func add_curve(points: Array[Vector3], radii: Array[float], sides: int = 6) -> void:
	for n in points.size() - 1:
		add_limb(points[n], points[n + 1], radii[n], radii[n + 1], sides)


func make() -> ArrayMesh:
	_tool.generate_normals()
	return _tool.commit()


## A flat face with its corners in order around it. `out` is the side it is
## seen from.
func _add_face(corners: Array[Vector3], out: Vector3) -> void:
	for n in range(1, corners.size() - 1):
		var a: Vector3 = corners[0]
		var b: Vector3 = corners[n]
		var c: Vector3 = corners[n + 1]
		if (a - c).cross(a - b).dot(out) < 0.0:
			b = corners[n + 1]
			c = corners[n]
		for point: Vector3 in [a, b, c]:
			_tool.add_vertex(point)
