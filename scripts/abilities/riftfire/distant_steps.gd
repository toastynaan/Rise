class_name DistantSteps
extends RefCounted
## Distant Footsteps: draws the player's burning trail around the far rift as
## well, step for step. Owned by the Flame Trail ability.


## Lights the same patch where the far rift is. `place` is the player's step.
static func draw(source: Node, place: Vector3, patch: FirePatch) -> FirePatch:
	var rule: RiftfireRule = RiftfireRule.find(source)
	var portal: Portal = rule.get_open() if rule != null else null
	if portal == null:
		return null
	# This one is there already. The rift must not copy it again.
	patch.has_crossed = true
	var twin: FirePatch = FirePatches.light(source, place + get_offset(portal), patch.radius, patch.time_left, patch.hit, patch.look)
	if twin != null:
		twin.has_crossed = true
	return twin


## Closes the player's loop around the far rift too. Null without a rift.
static func move_loop(source: Node, loop: PackedVector2Array) -> PackedVector2Array:
	var rule: RiftfireRule = RiftfireRule.find(source)
	var portal: Portal = rule.get_open() if rule != null else null
	if portal == null:
		return PackedVector2Array()
	var offset: Vector3 = get_offset(portal)
	var moved: PackedVector2Array = PackedVector2Array()
	for point in loop:
		moved.append(point + Vector2(offset.x, offset.z))
	return moved


static func get_offset(portal: Portal) -> Vector3:
	return portal.far - portal.near
