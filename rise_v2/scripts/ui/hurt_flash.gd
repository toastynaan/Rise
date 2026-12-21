extends ColorRect
## Flashes the screen red when the player is hurt.
##
## Attach to a full-screen ColorRect in the HUD, named "HurtFlash", with
## its mouse filter set to Ignore.

## Damage that gives the strongest flash.
const _FULL_DAMAGE: float = 25.0

var _strength: float = 0.0


func _ready() -> void:
	color = Color(0.7, 0.0, 0.0, 0.0)
	_connect.call_deferred()


func _process(delta: float) -> void:
	_strength = maxf(_strength - delta * 1.8, 0.0)
	color.a = _strength * 0.45


func _connect() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group("player") as PlayerController
	if player != null:
		player.health.damaged.connect(_on_damaged)


func _on_damaged(amount: float) -> void:
	_strength = clampf(_strength + amount / _FULL_DAMAGE, 0.0, 1.0)
	Sfx.play(&"hurt", -4.0)
