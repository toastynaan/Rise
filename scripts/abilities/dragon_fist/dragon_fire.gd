class_name DragonFire
extends Node3D
## Draws all the flames of the Dragon Fist Fusion in one batch: the cones, the
## dragons and the rush. A flame that stands between the camera and the player,
## or right in front of the camera, is left out.
##
##   DragonFire.of(self).add(place, 0.5, 0.9, seed)            once a frame
##   DragonFire.of(self).add(place, 0.5, 0.9, seed, 1.0, true) low flames that
##                                                             may be near the
##                                                             player's feet
##
## `way` is where a flame is blown to.
##
## Visual only.

const _GROUP: String = "dragon_fire"
const _MOST: int = 900
const _CAMERA_NEAR: float = 3.0

var _cards: FlameCards


static func of(source: Node) -> DragonFire:
	var fire: DragonFire = source.get_tree().get_first_node_in_group(_GROUP) as DragonFire
	if fire == null:
		fire = DragonFire.new()
		Level.of(source).add_child(fire)
	return fire


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# After everything that adds a flame.
	process_priority = 90
	_cards = FlameCards.make(_MOST)
	add_child(_cards)


func add(place: Vector3, width: float, height: float, look_seed: float, heat: float = 1.0, is_low: bool = false, way: Vector3 = Vector3.ZERO) -> void:
	var middle: Vector3 = place + Vector3.UP * height * 0.6
	var room: float = ClearView.get_room(self, middle, 0.35, 1.0) if is_low else ClearView.get_room(self, middle, 0.7, 1.9)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(middle) < _CAMERA_NEAR:
		return
	if room > 0.05:
		var lean: float = way.dot(camera.global_basis.x) if camera != null else 0.0
		_cards.add(place, width * room, height * room, look_seed, heat, lean)


func _process(_delta: float) -> void:
	_cards.show_cards()
	_cards.clear()
