extends TraitRule
## Stumbling Block (Blade passive). Normal enemies that walk over a Felled
## one trip and stop for a moment.

const _REACH: float = 0.75
const _EVERY_TICKS: int = 5
## Crawling enemies looked at each time. The next look goes on from there.
const _MOST_BODIES: int = 40

var _tick: int = 0
var _next: int = 0


func _step(_delta: float) -> void:
	_tick += 1
	if _tick % _EVERY_TICKS != 0:
		return
	var count: int = horde.get_count()
	var flags: PackedInt32Array = horde.agents.body_flags
	var looked: int = 0
	for n in count:
		var index: int = (_next + n) % count
		if flags[index] & HordeBodies.Flag.FELLED == 0:
			continue
		for other in horde.query_circle(horde.get_agent_position(index), _REACH):
			if other != index:
				horde.bodies.trip(other)
		looked += 1
		if looked >= _MOST_BODIES:
			_next = index + 1
			return
