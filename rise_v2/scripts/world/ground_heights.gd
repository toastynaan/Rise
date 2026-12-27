class_name GroundHeights
extends Resource
## The shape of sloping ground: a square of heights, one every `cell`
## meters, with its middle at the middle of the floor.
##
## The ground's collision, the ground you see, the grass, the trees and the
## swarm's NavGrid all read the same one, so they agree. Made by a floor
## builder in tools/ and saved as a resource.

@export var cell: float = 1.5
## Heights along one side. The square is (points - 1) * cell meters wide.
@export var points: int = 161
@export var heights: PackedFloat32Array = PackedFloat32Array()


## The height of the ground under a place. Past the edge it stays as it is at
## the edge.
func get_height(place: Vector3) -> float:
	var x: float = _to_grid(place.x)
	var z: float = _to_grid(place.z)
	var left: int = mini(int(x), points - 2)
	var near: int = mini(int(z), points - 2)
	var row: int = near * points + left
	var share_x: float = x - left
	var a: float = lerpf(heights[row], heights[row + 1], share_x)
	var b: float = lerpf(heights[row + points], heights[row + points + 1], share_x)
	return lerpf(a, b, z - near)


## Which way is straight up from the ground at a place.
func get_normal(place: Vector3) -> Vector3:
	var x: float = get_height(place - Vector3(cell, 0.0, 0.0)) - get_height(place + Vector3(cell, 0.0, 0.0))
	var z: float = get_height(place - Vector3(0.0, 0.0, cell)) - get_height(place + Vector3(0.0, 0.0, cell))
	return Vector3(x, cell * 2.0, z).normalized()


## The same place, on the ground.
func put(place: Vector3) -> Vector3:
	return Vector3(place.x, get_height(place), place.z)


## The heights as a picture, for shaders. See ground_height.gdshaderinc.
func make_texture() -> ImageTexture:
	var image: Image = Image.create_from_data(points, points, false, Image.FORMAT_RF, heights.to_byte_array())
	# Half as exact, because not every graphics card blends the full ones.
	image.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(image)


func _to_grid(value: float) -> float:
	return clampf(value / cell + (points - 1) * 0.5, 0.0, points - 1.0)
