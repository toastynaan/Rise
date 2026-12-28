class_name BodyOverlay
extends Node3D
## Lays one look over many bodies: a soul, glowing cracks, an outline. Each
## copy has the shape of the body it belongs to, so the soul of a Goblin is a
## Goblin. One batch for each kind of body that is in use. Visual only.
##
##   _overlay = BodyOverlay.make(self, parts, material, 120)    once
##   _overlay.begin()                                           in _process
##   _overlay.add(BodyKind.of(type), transform, numbers)        for each body
##   _overlay.finish()                                          at the end

var _parts: Array[int] = []
var _material: Material
var _capacity: int = 0
## BodyKind -> MultiMesh, and how many of each are in use.
var _batches: Dictionary = {}
var _used: Dictionary = {}
var _count: int = 0


static func make(parent: Node3D, parts: Array[int], material: Material, capacity: int) -> BodyOverlay:
	var overlay: BodyOverlay = BodyOverlay.new()
	overlay._parts = parts
	overlay._material = material
	overlay._capacity = capacity
	overlay.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(overlay)
	return overlay


func begin() -> void:
	_count = 0
	for kind: BodyKind in _used:
		_used[kind] = 0


func is_full() -> bool:
	return _count >= _capacity


func get_count() -> int:
	return _count


## `numbers` are the custom numbers of the shader.
func add(kind: BodyKind, at: Transform3D, numbers: Color) -> void:
	if is_full():
		return
	if not _batches.has(kind):
		_batches[kind] = PooledBatch.add_to(self, MannequinMesh.build(_parts, Vector3.ZERO, kind), _material, _capacity, false)
		_used[kind] = 0
	var batch: MultiMesh = _batches[kind]
	var slot: int = _used[kind]
	batch.set_instance_transform(slot, at)
	batch.set_instance_custom_data(slot, numbers)
	_used[kind] = slot + 1
	_count += 1


func finish() -> void:
	for kind: BodyKind in _batches:
		(_batches[kind] as MultiMesh).visible_instance_count = _used[kind]
