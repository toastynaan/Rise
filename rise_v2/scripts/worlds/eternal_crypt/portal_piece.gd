class_name PortalPiece
extends CryptPiece
## A great pointed gate over a road. Everyone runs through. When one of its
## posts is shot away, the whole top comes down on whoever is below.

const _WIDTH: float = 5.4
const _HEIGHT: float = 11.5


func _init() -> void:
	radius = 5.0
	purpose = Purpose.LANDMARK


func shape_ground(_shape: WorldShape, _spot: Spot) -> void:
	pass


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	add_portal(crypt, spot.at, _WIDTH, _HEIGHT * spot.dice.randf_range(0.92, 1.1), spot.yaw, 1.8, 2.0)
	for side: float in [-1.0, 1.0]:
		crypt.props.add_candles(spot.out(side * (_WIDTH * 0.5 - 0.6), -2.2), 1.2)


## Two posts with a pointed arch and a gable over them. Only the posts are
## solid. The top falls when a post breaks.
static func add_portal(crypt: EternalCrypt, at: Vector2, width: float, height: float, yaw: float, post: float = 2.0, thickness: float = 2.0) -> Array[BreakPiece]:
	var spot: Spot = Spot.new(at, yaw)
	var spring: float = height * 0.56
	crypt.mason.material = CryptLook.get_weak_stone()
	crypt.mason.force = 14.0
	var size: Vector3 = Vector3(width + post * 2.0, height - spring, thickness)
	var top: BreakPiece = crypt.mason.add_piece(at, size, yaw, spring, get_top(size, post))
	top.collision_layer = 0
	var result: Array[BreakPiece] = [top]
	for side: float in [-1.0, 1.0]:
		var foot: BreakPiece = crypt.mason.add_piece(spot.out(side * (width + post) * 0.5, 0.0), Vector3(post, spring + 0.3, thickness), yaw, -0.3)
		top.rest_on(foot)
		result.append(foot)
	return result


## The pointed arch with a gable and three spikes over it, standing on its
## origin inside `size`.
static func get_top(size: Vector3, post: float) -> ArrayMesh:
	return CryptShapes.get_made("portal %s %.1f" % [size, post], func(blocks: TombBlocks) -> void:
		var width: float = size.x - post
		blocks.add_pointed_arch(Vector3.ZERO, width, size.y * 0.66, post * 0.72, size.z * 0.92, 5)
		blocks.add_pointed_arch(Vector3(0.0, size.y * 0.06, 0.0), width + post * 0.5, size.y * 0.76, post * 0.4, size.z * 0.6, 5)
		for side: float in [-1.0, 1.0]:
			blocks.add_box(Vector3(side * width * 0.5, size.y * 0.14, 0.0), Vector3(post, size.y * 0.28, size.z))
			blocks.add_box(Vector3(side * width * 0.5, size.y * 0.29, 0.0), Vector3(post * 1.15, size.y * 0.05, size.z * 1.12))
			blocks.add_spike(Vector3(side * width * 0.5, size.y * 0.31, 0.0), post * 0.5, size.y * 0.55)
		blocks.add_box(Vector3(0.0, size.y * 0.83, 0.0), Vector3(post * 0.9, size.y * 0.16, size.z * 0.8))
		blocks.add_spike(Vector3(0.0, size.y * 0.90, 0.0), post * 0.34, size.y * 0.36))
