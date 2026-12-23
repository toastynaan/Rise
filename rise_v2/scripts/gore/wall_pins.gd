class_name WallPins
extends Node3D
## The dead that a sword carries to the wall behind them and nails there.
## The limbs hang from it.
##
## DeathDirector calls WallPins.try_pin() for a death whose hit `pins`. The
## first call makes one of these in the level. At most 12 hang at once, each
## for as long as its ragdoll lasts.

const _GROUP: StringName = &"wall_pins"
const _MOST: int = 12
const _REACH: float = 7.0
const _SPEED: float = 26.0
const _CHEST: float = 1.25
## From the wall to the middle of the chest, for a body of size 1.
const _DEPTH: float = 0.2
const _SWORD_SIZE: float = 1.15


class Pin:
	var ragdoll: Ragdoll
	var sword: MeshInstance3D
	var from: Vector3
	var place: Vector3
	var time: float
	var age: float = 0.0
	var has_hit: bool = false


var _pins: Array[Pin] = []


## Nails the body to a wall that the hit drives it at. False if none is
## near or enough hang already.
static func try_pin(source: Node, ragdolls: RagdollPool, death: DeathInfo) -> bool:
	var pins: WallPins = source.get_tree().get_first_node_in_group(_GROUP) as WallPins
	if pins == null:
		pins = WallPins.new()
		pins.add_to_group(_GROUP)
		Level.of(source).add_child(pins)
	return pins._try_pin(ragdolls, death)


func get_count() -> int:
	return _pins.size()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _try_pin(ragdolls: RagdollPool, death: DeathInfo) -> bool:
	var way: Vector3 = Vector3(death.velocity.x, 0.0, death.velocity.z)
	if _pins.size() >= _MOST or way.length_squared() < 0.01:
		return false
	way = way.normalized()
	var chest: Vector3 = death.position + Vector3.UP * _CHEST * death.body_scale
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(chest, chest + way * _REACH, 1)
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if wall.is_empty() or absf(wall["normal"].y) > 0.3:
		return false
	var ragdoll: Ragdoll = ragdolls.acquire()
	if ragdoll == null:
		return false
	# The back is to the wall.
	death.yaw = atan2(-wall["normal"].x, -wall["normal"].z)
	ragdoll.activate(death, [])
	var pin: Pin = Pin.new()
	pin.ragdoll = ragdoll
	pin.from = chest
	pin.place = wall["position"] + wall["normal"] * _DEPTH * death.body_scale
	pin.place.y += randf_range(0.1, 0.7)
	pin.time = maxf(chest.distance_to(pin.place) / _SPEED, 0.05)
	pin.sword = SwordMesh.make_steel()
	add_child(pin.sword)
	pin.sword.look_at_from_position(chest, chest - wall["normal"] + Vector3.DOWN * randf_range(0.0, 0.3), Vector3.UP)
	pin.sword.scale = Vector3.ONE * _SWORD_SIZE
	_pins.append(pin)
	return true


func _physics_process(delta: float) -> void:
	for n in range(_pins.size() - 1, -1, -1):
		var pin: Pin = _pins[n]
		pin.age += delta
		# The pool may have taken the ragdoll back for a newer death.
		if not pin.ragdoll.is_active() or pin.ragdoll.age < pin.age - 0.2:
			pin.sword.queue_free()
			_pins.remove_at(n)
			continue
		var share: float = minf(pin.age / pin.time, 1.0)
		var place: Vector3 = pin.from.lerp(pin.place, share)
		if share < 1.0:
			pin.ragdoll.carry((pin.place - pin.from) / pin.time)
		else:
			pin.ragdoll.hold_chest(place)
		# The guard stays outside the chest.
		pin.sword.global_position = place + pin.sword.global_basis.z.normalized() * 0.3
		if share >= 1.0 and not pin.has_hit:
			pin.has_hit = true
			SteelSparks.fire(self, place, pin.sword.global_basis.z.normalized())
			Sfx.play(&"impact", -6.0)
