class_name WeepingShields
extends RefCounted
## Weeping Shields, what Guardian Shields becomes with Martyr. A shield that has
## shattered on a blow bleeds until it is whole again, so a player under attack
## leaves a trail of spilled blood. guardian_shields.gd calls step().

const _GAP: float = 0.22
const _RADIUS: float = 0.62

var _wait: float = 0.0


func step(player: PlayerController, shields: Array[OrbitShield], delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _GAP
	var horde: HordeSim = HordeSim.find(player)
	for shield in shields:
		if shield.is_whole():
			continue
		var from: Vector3 = shield.global_position
		var place: Vector3 = RiftSpots.on_floor(horde, from)
		SpilledBlood.of(player).spill(place, _RADIUS)
		BloodFx.tendril(player, from, place + Vector3.UP * 0.05, 0.05)
