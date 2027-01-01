class_name FrozenRoad
extends RefCounted
## Frozen Road, Ki Wave with the White Crane Fusion. The wave leaves enemies
## Frozen and standing, one every 3 m along its path. KiWaveFront asks it
## about each enemy the wave reaches.
##
##   road.takes(horde, foe, place, way)   true if this one keeps standing

const _GAP: float = 3.0
const _FREEZE: float = 3.5

var _left: int
var _seconds: float
var _last: Vector3 = Vector3.INF


func _init(count: int, duration: float) -> void:
	_left = count
	_seconds = _FREEZE * duration


func takes(horde: HordeSim, foe: Foe, place: Vector3, way: Vector3) -> bool:
	var ice: IceRules = horde.status.ice
	var index: int = foe.get_index()
	# What already stands frozen stays standing, also when the wave comes back.
	if index != -1 and ice.is_iced(index):
		return true
	if _left <= 0 or (_last.is_finite() and RiftSpots.flat_distance(place, _last) < _GAP):
		return false
	var is_iced: bool = ice.freeze(index, _seconds) if index != -1 else ice.freeze_boss(foe.get_boss(), _seconds)
	if not is_iced:
		return false
	_left -= 1
	_last = place
	IceSpikes.raise(horde, foe.get_position() - way * 0.5, 0.9, 0.35, 0.8, way * 0.3)
	FrostFx.chips(horde, foe.get_position() + Vector3.UP)
	return true
