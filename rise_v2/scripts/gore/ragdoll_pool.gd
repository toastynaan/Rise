class_name RagdollPool
extends Node3D
## A fixed set of ragdolls that are reused for every "full" death.
##
## Add as a child of Gore, named "Ragdolls".
##
## The pool size is the cap on live ragdolls. When every ragdoll is busy,
## acquire() takes over the oldest one, as long as it has been on screen
## long enough to have been seen.

@export var pool_size: int = 45
## A busy ragdoll younger than this is never taken over.
@export var min_age_to_recycle: float = 1.5

var _ragdolls: Array[Ragdoll] = []


func _ready() -> void:
	for n in pool_size:
		var ragdoll: Ragdoll = Ragdoll.new()
		ragdoll.name = "Ragdoll%d" % n
		add_child(ragdoll)
		_ragdolls.append(ragdoll)


## A ragdoll ready for activate(), or null when none can be spared.
func acquire() -> Ragdoll:
	var oldest: Ragdoll = null
	for ragdoll in _ragdolls:
		if not ragdoll.is_active():
			return ragdoll
		if oldest == null or ragdoll.age > oldest.age:
			oldest = ragdoll
	if oldest != null and oldest.age >= min_age_to_recycle:
		return oldest
	return null


func get_active_count() -> int:
	var active: int = 0
	for ragdoll in _ragdolls:
		if ragdoll.is_active():
			active += 1
	return active


## Throws every ragdoll within `radius` of `center` away from it.
func push(center: Vector3, radius: float, force: float, lift: float) -> void:
	for ragdoll in _ragdolls:
		if ragdoll.is_active():
			ragdoll.push(center, radius, force, lift)
