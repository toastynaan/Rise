extends TraitRule
## Tears, a Void passive. A Corrupted enemy that dies leaves a small tear for
## two seconds. The next normal enemy to step in it is sent to the back of
## the crowd. At most ten at once. Made by VoidRules.

const _MOST: int = 10
const _TIME: float = 2.0
const _REACH: float = 0.7
const _SIZE: Vector3 = Vector3(0.5, 0.62, 1.0)
const _LIES_FLAT: float = -1.25

## Each one is [place, seconds left, look].
var _tears: Array[Array] = []
var _spare: Array[MeshInstance3D] = []


func count() -> int:
	return _tears.size()


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _end() -> void:
	horde.agent_killed.disconnect(_on_killed)
	for tear in _tears:
		if is_instance_valid(tear[2]):
			(tear[2] as Node).queue_free()
	for look in _spare:
		if is_instance_valid(look):
			look.queue_free()


func _step(delta: float) -> void:
	for n in range(_tears.size() - 1, -1, -1):
		var tear: Array = _tears[n]
		tear[1] -= delta
		VoidLook.set_value(tear[2], &"open", clampf(minf((_TIME - tear[1]) / 0.12, tear[1] / 0.2), 0.0, 1.0))
		if tear[1] <= 0.0 or _swallows(tear[0]):
			(tear[2] as MeshInstance3D).hide()
			_spare.append(tear[2])
			_tears.remove_at(n)


func _swallows(place: Vector3) -> bool:
	for index in horde.query_circle(place, _REACH):
		if horde.status.rift.send_back(index):
			return true
	return false


func _on_killed(death: DeathInfo) -> void:
	if death.statuses & (1 << Status.Kind.CORRUPTED) == 0 or _tears.size() >= _MOST:
		return
	var look: MeshInstance3D = _spare.pop_back() if not _spare.is_empty() else null
	if look == null:
		look = VoidLook.make_mouth(true)
		look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		VoidLook.set_value(look, &"darkness", 0.8)
		Level.of(self).add_child(look)
	var place: Vector3 = RiftSpots.on_floor(horde, death.position)
	look.global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, _LIES_FLAT) * Basis.from_scale(_SIZE), place + Vector3.UP * 0.16)
	VoidLook.set_value(look, &"open", 0.0)
	look.show()
	_tears.append([place, _TIME, look])
