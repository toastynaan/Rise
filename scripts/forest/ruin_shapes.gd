class_name RuinShapes
extends RefCounted
## The meshes of the ruins. Each stands on its origin and fills the box
## `size`: width, height and depth.

## Stones in a full arch.
const _ARCH_STONES: int = 9


## A tall stone, narrower at the top and leaning.
static func make_stone(size: Vector3) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var lean: Vector3 = Vector3(size.x * 0.22, 0.0, size.z * 0.1)
	blocks.add_drum(Vector3.DOWN * 0.6, size.x * 0.56, size.x * 0.46, size.y * 0.7 + 0.6, 6, lean * 0.7)
	blocks.add_drum(lean * 0.7 + Vector3.UP * size.y * 0.7, size.x * 0.46, size.x * 0.2, size.y * 0.3, 6, lean * 0.6)
	return blocks.make()


## Two posts and an arch between them, of which some stones have fallen.
static func make_arch(size: Vector3) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var post: float = size.x * 0.2
	var spring: float = size.y * 0.6
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * size.x * 0.4, spring * 0.5 - 0.4, 0.0), Vector3(post, spring + 0.8, size.z))
		blocks.add_box(Vector3(side * size.x * 0.4, spring, 0.0), Vector3(post * 1.35, size.y * 0.07, size.z * 1.25))
	for n in _ARCH_STONES:
		# The gap shows that it is a ruin.
		if n == 5 or n == 6:
			continue
		var angle: float = PI * (n + 0.5) / _ARCH_STONES
		var out: Vector3 = Vector3(cos(angle), sin(angle), 0.0)
		var place: Vector3 = Vector3(out.x * size.x * 0.4, spring + out.y * size.y * 0.34, 0.0)
		blocks.add_box(place, Vector3(post * 0.95, size.x * 0.4 * PI / _ARCH_STONES * 0.94, size.z * 0.92), Basis(Vector3.BACK, angle))
	return blocks.make()


## Large stones side by side that end in steps, or reach the top everywhere.
static func make_wall(size: Vector3, is_whole: bool = false) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var tops: Array[float] = [1.0, 0.86, 0.92, 0.6, 0.38]
	if is_whole:
		tops = [0.95, 1.0, 0.92, 1.0, 0.94]
	var width: float = size.x / tops.size()
	for n in tops.size():
		var height: float = size.y * tops[n]
		blocks.add_box(Vector3((n + 0.5) * width - size.x * 0.5, height * 0.5 - 0.4, 0.0), Vector3(width * 0.97, height + 0.8, size.z * (1.0 - 0.06 * (n % 2))))
	return blocks.make()


## A round column with a foot and a broken top.
static func make_column(size: Vector3) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var radius: float = size.x * 0.5
	blocks.add_box(Vector3.UP * 0.05, Vector3(size.x * 1.25, 0.9, size.x * 1.25))
	blocks.add_drum(Vector3.UP * 0.5, radius, radius * 0.92, size.y * 0.46 - 0.5, 8)
	blocks.add_drum(Vector3.UP * size.y * 0.47, radius * 0.92, radius * 0.86, size.y * 0.36, 8)
	blocks.add_drum(Vector3.UP * size.y * 0.84, radius * 0.86, radius * 0.5, size.y * 0.16, 8, Vector3(radius * 0.3, 0.0, 0.0))
	return blocks.make()
