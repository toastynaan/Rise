class_name CellarFloor
extends KingdomWall
## A slab over a cellar. It lies flush with the ground, and the swarm walks
## over it. A blast breaks it, and so does anyone who lands on it from a jump:
## the player falls in, and so does everyone around them.
##
## Slabs next to each other go one after the other. See CellarPiece.

const _HARD_LANDING: float = 6.0

var _player: PlayerController
var _last_fall: float = 0.0


func _ready() -> void:
	super()
	set_process(true)


func _process(_delta: float) -> void:
	if _is_broken or _is_falling:
		set_process(false)
		return
	if _player == null:
		_player = PlayerController.find(self)
		return
	var gap: Vector3 = to_local(_player.global_position)
	if absf(gap.x) < size.x * 0.5 and absf(gap.z) < size.z * 0.5 and gap.y > 0.0 and gap.y < size.y + 0.5 and _player.is_on_floor() and _last_fall > _HARD_LANDING:
		_break_apart(_player.global_position + Vector3.UP, 5.0)
	_last_fall = -_player.velocity.y
