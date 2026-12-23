class_name ReturnFare
extends RefCounted
## Return Fare: for every five enemies that go into the near mouth of a Rift
## Portal, one of the passing dead walks back out of it, up to four.
##
##   portal.on_enemy = ReturnFare.make(self, portal, 14.0)

const _PRICE: int = 5
const _MOST: int = 4
const _STEP_OUT: float = 0.8
const _WALK: float = 2.5


## What a portal calls for every enemy that has just come out.
static func make(source: Node, portal: Portal, seconds: float) -> Callable:
	return func(_index: int) -> void:
		if portal.passed % _PRICE == 0 and portal.passed <= _PRICE * _MOST:
			_send_back(source, portal, seconds)


static func _send_back(source: Node, portal: Portal, seconds: float) -> void:
	var army: ArmySim = ArmySim.find(source)
	if army == null:
		return
	var out: Vector3 = -portal.near_way
	var spot: Vector3 = RiftSpots.find_open(army.horde, portal.near + out * _STEP_OUT, 2.0)
	if not spot.is_finite():
		return
	var dead: Summon = army.raise_passing(spot, seconds, &"rift_portal")
	if dead == null:
		return
	VoidFx.ring(source, portal.near, 1.2)
	if portal.is_flat:
		return
	# It walks out upright.
	dead.set_state(Summon.State.STANDING)
	dead.face(out)
	dead.march_to = spot + out * _WALK
