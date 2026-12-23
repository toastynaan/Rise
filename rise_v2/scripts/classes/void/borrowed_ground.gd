extends TraitRule
## Borrowed Ground, the Voidheart's Core step. Every four seconds eight
## normal enemies from the thickest group are folded to a spot in front of
## the player. They arrive Corrupted and cannot attack for a second. It waits
## while enough enemies are near. Made by VoidRules.
##
## With the "no_room" trait (Specialization) an armful that is still standing
## when the next one lands is pressed into the same space and crushed.

const _WAIT: float = 4.0
const _COUNT: int = 8
const _FROM_NEAREST: float = 5.0
const _FROM_FURTHEST: float = 15.0
const _FROM_RADIUS: float = 4.0
const _AHEAD: float = 3.0
const _HELPLESS: float = 1.0
const _CROWDED: int = 10
const _CROWD_RADIUS: float = 5.0
const _CRUSH_DAMAGE: float = 55.0
const _CRUSH_RADIUS: float = 2.2
const _LEAST_LEFT: int = 2

var _left: float = 1.0
## The last armful.
var _armful: Array[int] = []


func _step(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = 0.25
	if horde.query_circle(player.global_position, _CROWD_RADIUS).size() >= _CROWDED:
		return
	var group: Vector3 = horde.bodies.force.find_group(player.global_position, _FROM_NEAREST, _FROM_FURTHEST)
	if not group.is_finite():
		return
	var spot: Vector3 = Portals.of(self).find_near(player.get_facing_direction(), _AHEAD)
	if spot.is_finite() and _bring(group, spot):
		_left = _WAIT


func _bring(group: Vector3, spot: Vector3) -> bool:
	var rift: RiftRules = horde.status.rift
	var brought: Array[int] = rift.pack(rift.gather(group, _FROM_RADIUS, _COUNT), spot, 0.35, 0, 0.5)
	if brought.is_empty():
		return false
	for serial in brought:
		var index: int = horde.agents.find(serial)
		rift.corrupt(index, VoidRules.CORRUPT_TIME, VoidRules.CORRUPT_SHARE)
		horde.agents.attack_cooldowns[index] = maxf(horde.agents.attack_cooldowns[index], _HELPLESS)
	VoidFx.implode(self, spot, 1.8, false)
	VoidFx.thread(self, group + Vector3.UP * 0.4, spot + Vector3.UP * 0.4, 0.1)
	if player.traits.has(&"no_room"):
		_press(spot, brought.size())
	_armful = brought
	return true


## No Room. What is left of the last armful joins the new one.
func _press(spot: Vector3, first: int) -> void:
	var left: PackedInt32Array = PackedInt32Array()
	for serial in _armful:
		var index: int = horde.agents.find(serial)
		if index != -1:
			left.append(index)
	if left.size() < _LEAST_LEFT:
		return
	horde.status.rift.pack(left, spot, 0.35, first, 0.4)
	CrushLater.book(self, spot, _CRUSH_RADIUS, VoidRules.make_hit(player, &"no_room", _CRUSH_DAMAGE), null, 14)
