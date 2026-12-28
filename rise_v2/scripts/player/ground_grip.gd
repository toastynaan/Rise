class_name GroundGrip
extends RefCounted
## Decides whether a sliding player stays on the ground or flies off it.
##
## Used by PlayerSlide. The ground is made of flat pieces 1.5 m wide. Without
## a grip a fast slide leaves the ground at every edge between two of them, and
## lands again a few ticks later. So the player holds on, and lets go only
## where the ground really falls away: over the top of a hill, or off a ledge.
##
## It looks a moment ahead. If the player, flying freely, would then be well
## above the ground, they fly.

## The feet follow ground that is this far below them after a move, in meters.
const SNAP: float = 0.5
## Seconds ahead. Longer sees a wide round hilltop, and small edges less.
const _LOOK: float = 0.25
## This far above the ground by then counts as flying, in meters.
const _GAP: float = 0.3
const _SEARCH: float = 4.0

var _player: PlayerController
var _feel: MovementFeel = MovementFeel.get_feel()


func _init(player: PlayerController) -> void:
	_player = player


## True if the player stays on the ground at this velocity.
func holds(velocity: Vector3) -> bool:
	var flight: Vector3 = velocity * _LOOK + Vector3.DOWN * _feel.gravity * _LOOK * _LOOK * 0.5
	var place: Vector3 = _player.global_position + flight
	# From above the feet, so that rising ground ahead is found too.
	var from: Vector3 = place + Vector3.UP * _SEARCH
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, place + Vector3.DOWN * _GAP, _player.collision_mask, [_player.get_rid()])
	return not _player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
