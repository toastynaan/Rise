class_name OpenCorners
extends RefCounted
## Open Corner (Afterimage with Vanishing Blow). Each image is a hole in the
## player's shape. The first normal enemies that run into it come out of the
## image before it, in front of its fists. With no image before it they come
## out in front of the player. Owned by VanishingBlowRule.

const _TOUCH: float = 0.85
const _AHEAD: float = 1.4
## Nobody falls through twice in this time.
const _AGAIN_AFTER: float = 2.0

## Counted for tests.
var fallen_count: int = 0

var _horde: HordeSim
## The tick until which each is left alone, by serial.
var _spared_until: Dictionary = {}


func _init(horde: HordeSim) -> void:
	_horde = horde


func step(player: PlayerController) -> void:
	var images: KiImages = _horde.get_tree().get_first_node_in_group("ki_images") as KiImages
	if images == null:
		return
	var before: KiImages.Copy = null
	for image in images.get_images():
		if image.corner <= 0:
			continue
		var place: Vector3 = player.global_position
		var way: Vector3 = player.get_facing_direction()
		if before != null:
			place = before.place
			way = before.way
		_let_fall(image, place + way * _AHEAD)
		before = image


func _let_fall(image: KiImages.Copy, exit: Vector3) -> void:
	var now: int = Engine.get_physics_frames()
	for index in _horde.query_circle(image.place, _TOUCH):
		var serial: int = _horde.agents.serials[index]
		if image.corner <= 0 or now < int(_spared_until.get(serial, 0)):
			continue
		var spot: Vector3 = exit + RiftSpots.slot(image.corner, 0.45)
		if not _horde.status.rift.relocate(index, spot, true):
			continue
		image.corner -= 1
		fallen_count += 1
		_spared_until[serial] = now + roundi(_AGAIN_AFTER * Engine.physics_ticks_per_second)
	if _spared_until.size() > 200:
		_spared_until.clear()
