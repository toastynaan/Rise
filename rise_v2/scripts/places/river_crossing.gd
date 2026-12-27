class_name RiverCrossing
extends WorldGate
## Base script for a way over the river that has to be opened. It stands in
## the middle of the river. Once open it is solid ground for everyone.

const _THICK: float = 0.6
## How far it reaches onto each bank, in meters.
const _ONTO_BANK: float = 1.6


func _build() -> void:
	reach = RiverLine.HALF_WIDTH + 4.0


## Lays the bridge: `width` along the river, with its top at `height`.
func lay_bridge(width: float, height: float) -> void:
	var length: float = (RiverLine.HALF_WIDTH + _ONTO_BANK) * 2.0
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(width, _THICK, length)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	collider.position.y = height - _THICK * 0.5
	body.add_child(collider)
	add_child(body)
	var area: AABB = AABB(global_position - Vector3(width * 0.5, 1.0, length * 0.5), Vector3(width, 3.0, length))
	HordeSim.find(self).nav.queue_resample(area)
