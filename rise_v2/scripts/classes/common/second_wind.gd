extends TraitRule
## Second Wind (Warrior). Many kills in a short time heal the player, at most
## once in that time.

const _KILLS: int = 25
const _WINDOW: float = 10.0
const _HEAL_SHARE: float = 0.06
const _BETTER_HEAL_SHARE: float = 0.12

## Seconds left of each kill that still counts, oldest first.
var _kills: Array[float] = []
var _rest: float = 0.0


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _step(delta: float) -> void:
	_rest -= delta
	for n in _kills.size():
		_kills[n] -= delta
	while not _kills.is_empty() and _kills[0] <= 0.0:
		_kills.pop_front()


func _on_killed(_death: DeathInfo) -> void:
	if _rest > 0.0:
		return
	_kills.append(_WINDOW)
	if _kills.size() < _KILLS:
		return
	_kills.clear()
	_rest = _WINDOW
	player.health.heal(player.health.max_health * grade(_HEAL_SHARE, _BETTER_HEAL_SHARE))
	BlastRing.spawn(Level.of(self), player.global_position, 2.0, Color(0.6, 1.0, 0.6))
	Sfx.play(&"level_up", -14.0)
