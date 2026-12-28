class_name WeakWall
extends BreakableRock
## The weak wall at the back of a rock room. From inside the player runs
## right through it, so a room is never a dead end. From outside it takes
## the force of a great rock.
##
## Its +Z side looks into the room.

const _CHECK_EVERY: int = 4
const _REACH: float = 1.3
const _PUSH: float = 12.0

var _player: PlayerController


func _physics_process(_delta: float) -> void:
	if is_broken() or Engine.get_physics_frames() % _CHECK_EVERY != 0:
		return
	if _player == null:
		_player = PlayerController.find(self)
		return
	var at: Vector3 = to_local(_player.global_position)
	if at.z < 0.0 or at.z > size.z * 0.5 + _REACH or absf(at.x) > size.x * 0.5:
		return
	if _player.get_move_direction().dot(-global_basis.z) > 0.4:
		_break_apart(_player.global_position, _PUSH)


func _make_mesh() -> ArrayMesh:
	return RuinShapes.make_wall(size, true)
