extends TraitRule
## Nothing Is Whole (Severer, Mythic). A normal enemy that comes near the
## player loses an arm. The first cut that lands on it takes its leg.

const _REACH: float = 10.0
const _EVERY_TICKS: int = 4
## The rest of a big crowd follows a few ticks later.
const _MOST_AT_ONCE: int = 6

var _tick: int = 0


func _on_horde_ready() -> void:
	horde.bodies.cuts_fell_maimed = true


func _end() -> void:
	horde.bodies.cuts_fell_maimed = false


func _step(_delta: float) -> void:
	_tick += 1
	if _tick % _EVERY_TICKS != 0:
		return
	var origin: Vector3 = player.global_position
	var taken: int = 0
	for index in horde.query_circle(origin, _REACH):
		if horde.bodies.has(index, HordeBodies.Flag.MAIMED) or horde.is_agent_heavy(index):
			continue
		var place: Vector3 = horde.get_agent_position(index)
		horde.bodies.maim(index, (place - origin).slide(Vector3.UP).normalized())
		if taken < 2:
			SlashFlash.spawn(Level.of(self), place + Vector3.UP * 1.3, 1.6)
		taken += 1
		if taken >= _MOST_AT_ONCE:
			return
