extends TraitRule
## Brace (Guardian). Every few seconds one blow is halved.

const _WAIT: float = 6.0
const _BETTER_WAIT: float = 3.0
const _SCALE: float = 0.5
const _STEEL: Color = Color(1.0, 0.94, 0.75)

var _wait: float = 0.0


func _on_horde_ready() -> void:
	player.health.damaged.connect(_on_hurt)


func _step(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		player.health.set_harm_scale(&"brace", _SCALE)


func _end() -> void:
	player.health.set_harm_scale(&"brace", 1.0)


func _on_hurt(_amount: float) -> void:
	if _wait > 0.0:
		return
	_wait = grade(_WAIT, _BETTER_WAIT)
	player.health.set_harm_scale(&"brace", 1.0)
	BlastRing.spawn(Level.of(self), player.global_position, 1.4, _STEEL)
