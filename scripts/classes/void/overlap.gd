extends TraitRule
## Overlap, the Voidheart's Synergy step. When another school hits an enemy
## that Void moved in the last two seconds, up to three enemies touching it
## are struck too, at half strength. Made by VoidRules.

const _SHARE: float = 0.5
const _TARGETS: int = 3
const _TOUCH: float = 1.15
const _MOST_PER_TICK: int = 8

## Each one is [serial, place, hit].
var _booked: Array[Array] = []


func _on_horde_ready() -> void:
	horde.status.rift.hit_listeners.append(_on_hit)


func _end() -> void:
	horde.status.rift.hit_listeners.erase(_on_hit)


func _on_hit(index: int, hit: HitInfo) -> void:
	if hit.school == Schools.School.VOID or _booked.size() >= _MOST_PER_TICK or not horde.status.rift.was_moved(index):
		return
	_booked.append([horde.agents.serials[index], horde.agents.positions[index], hit])


func _step(_delta: float) -> void:
	for entry in _booked:
		var hit: HitInfo = PortalShots.copy_hit(entry[2], _SHARE)
		hit.is_secondary = true
		hit.source = &"overlap"
		hit.throws = false
		var struck: int = 0
		for index in horde.query_circle(entry[1], _TOUCH):
			if horde.agents.serials[index] == int(entry[0]):
				continue
			horde.damage_agent(index, hit, Vector3.ZERO)
			struck += 1
			if struck >= _TARGETS:
				break
		if struck > 0:
			VoidFx.ring(self, entry[1], _TOUCH)
	_booked.clear()
