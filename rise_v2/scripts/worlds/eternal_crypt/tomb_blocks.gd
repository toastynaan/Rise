class_name TombBlocks
extends MeshBlocks
## MeshBlocks with the shapes that tombs are made of: gabled roofs, pointed
## arches, spikes and round lumps for skulls.

const _LUMP_SIDES: int = 6


## A roof with its ridge along z. `size` is its width, its height and its
## depth.
func add_gable(foot: Vector3, size: Vector3) -> void:
	var x: float = size.x * 0.5
	var z: float = size.z * 0.5
	var front: Vector3 = foot + Vector3(0.0, size.y, -z)
	var back: Vector3 = foot + Vector3(0.0, size.y, z)
	var corners: Array[Vector3] = [foot + Vector3(-x, 0.0, -z), foot + Vector3(x, 0.0, -z), foot + Vector3(x, 0.0, z), foot + Vector3(-x, 0.0, z)]
	_add_face([corners[0], corners[1], front] as Array[Vector3], Vector3.FORWARD)
	_add_face([corners[3], corners[2], back] as Array[Vector3], Vector3.BACK)
	_add_face([corners[0], corners[3], back, front] as Array[Vector3], Vector3(-size.y, x, 0.0))
	_add_face([corners[1], corners[2], back, front] as Array[Vector3], Vector3(size.y, x, 0.0))
	_add_face(corners, Vector3.DOWN)


## The stones of a pointed arch without its posts. It springs at `foot`, is
## `width` wide between its middle lines and rises by `rise`.
func add_pointed_arch(foot: Vector3, width: float, rise: float, thick: float, depth: float, stones: int = 5) -> void:
	for side: float in [-1.0, 1.0]:
		for n in stones:
			var a: Vector2 = _get_arch_point(float(n) / stones, width, rise)
			var b: Vector2 = _get_arch_point(float(n + 1) / stones, width, rise)
			var way: Vector2 = b - a
			var turn: float = atan2(-way.x * side, way.y)
			var middle: Vector2 = (a + b) * 0.5
			add_box(foot + Vector3(middle.x * side, middle.y, 0.0), Vector3(thick, way.length() * 1.12, depth), Basis(Vector3.BACK, turn))


func add_spike(foot: Vector3, radius: float, height: float, sides: int = 4) -> void:
	add_drum(foot, radius, 0.02, height, sides)


## A round lump with flat faces, for skulls and heaps.
func add_lump(middle: Vector3, size: Vector3) -> void:
	var rings: Array[Vector2] = [Vector2(0.0, 0.5), Vector2(0.40, 0.30), Vector2(0.5, -0.05), Vector2(0.30, -0.42), Vector2(0.0, -0.5)]
	for ring in rings.size() - 1:
		for side in _LUMP_SIDES:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (side + 0.5) / _LUMP_SIDES)
			var corners: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(ring, side), Vector2i(ring, side + 1), Vector2i(ring + 1, side + 1), Vector2i(ring + 1, side)]:
				var spoke: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * corner.y / _LUMP_SIDES)
				var point: Vector3 = (spoke * rings[corner.x].x + Vector3.UP * rings[corner.x].y) * size
				if corners.is_empty() or not corners[-1].is_equal_approx(middle + point):
					corners.append(middle + point)
			if corners.size() >= 3:
				_add_face(corners, out + Vector3.UP * (rings[ring].y + rings[ring + 1].y) * 1.4)


## The right half of the arch, from its spring (0) to its point (1).
func _get_arch_point(share: float, width: float, rise: float) -> Vector2:
	var angle: float = lerpf(0.0, PI / 3.0, share)
	var half: float = width * 0.5
	return Vector2(-half + width * cos(angle), width * sin(angle) * rise / (half * sqrt(3.0)))
