class_name ChaserAI
extends MeleeEnemyAI
## Brain for the Chaser: a fast enemy that comes at the player from the side.
##
## It works like MeleeEnemyAI with one change. While it is far from the
## player it runs toward a point beside the player, not at the player. Each
## Chaser picks its own side, so a group spreads out and surrounds. Once it
## is within flank_release_range it turns in and attacks.

## How far to the side of the player the Chaser aims, in meters.
@export var flank_distance: float = 4.0
## Inside this distance the Chaser stops flanking and goes for the player.
@export var flank_release_range: float = 5.0
## Each Chaser swings out by an angle between these two, in degrees, to the
## left or the right.
@export_range(0.0, 120.0, 1.0, "degrees") var min_flank_angle_degrees: float = 30.0
@export_range(0.0, 120.0, 1.0, "degrees") var max_flank_angle_degrees: float = 75.0

var _flank_angle: float = 0.0


func _ready() -> void:
	super()
	_flank_angle = deg_to_rad(randf_range(min_flank_angle_degrees, max_flank_angle_degrees))
	if randf() < 0.5:
		_flank_angle = -_flank_angle


func _get_approach_point() -> Vector3:
	var from_target: Vector3 = _body.global_position - _target.global_position
	from_target.y = 0.0
	if from_target.length() <= flank_release_range:
		return _target.global_position

	var side_offset: Vector3 = from_target.normalized().rotated(Vector3.UP, _flank_angle) * flank_distance
	return _target.global_position + side_offset
