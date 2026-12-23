class_name ThunderLater
extends Node3D
## Bolts from the sky that land a moment after they were asked for.
##
##   ThunderLater.book(self, place, 1.0, 1.5, hit)
##       after 1 second a bolt hits everything within 1.5 m of `place`
##
## With `is_marked` a closing ring shows where. The Fusions can use it too.

const _GROUP: String = "thunder_later"
const _MOST: int = 40

## Each one is [ticks left, place, radius, hit, size].
var _waiting: Array[Array] = []


static func book(source: Node, place: Vector3, seconds: float, radius: float, hit: HitInfo, is_marked: bool = true, size: float = 1.0) -> void:
	var node: ThunderLater = source.get_tree().get_first_node_in_group(_GROUP) as ThunderLater
	if node == null:
		node = ThunderLater.new()
		Level.of(source).add_child(node)
	if node._waiting.size() >= _MOST:
		return
	node._waiting.append([ceili(seconds * Engine.physics_ticks_per_second), place, radius, hit, size])
	if is_marked:
		FloorCharges.of(source).mark(place, radius, seconds)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _physics_process(_delta: float) -> void:
	for n in range(_waiting.size() - 1, -1, -1):
		var thunder: Array = _waiting[n]
		thunder[0] -= 1
		if thunder[0] <= 0:
			_waiting.remove_at(n)
			Hits.circle(self, thunder[1], thunder[2], thunder[3])
			LightningFx.strike(self, thunder[1], thunder[2], thunder[4])
			Sfx.play(&"bolt", -8.0)
