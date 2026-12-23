class_name TwoCups
extends RefCounted
## Feast of Two Cups, Soul Devour with the Soul Reaver Fusion. Each body it
## takes bursts. The blood wounds those beside it, wets the floor and flows
## to the player as healing.

const _REACH: float = 1.9
const _MOST_WOUNDED: int = 5
const _MOST_BURSTS: int = 24
const _MOST_SHOWN: int = 7
const _WOUNDS: int = 2


static func pour(devour: Ability, bodies: PackedVector3Array, hit: HitInfo, heal: float) -> void:
	var horde: HordeSim = HordeSim.find(devour)
	var blood: SpilledBlood = SpilledBlood.of(devour)
	for n in mini(bodies.size(), _MOST_BURSTS):
		var place: Vector3 = bodies[n]
		blood.spill(place, 1.1)
		horde.wounds.open_around(place, _REACH, _MOST_WOUNDED, _WOUNDS, hit.damage)
		BloodFx.draw_in(devour, place + Vector3.UP, devour.player, 0.26, n * 0.025)
		if n < _MOST_SHOWN:
			BloodFx.burst(devour, place + Vector3.UP * 0.3, 1.6)
	devour.player.blood.heal_share(heal * bodies.size())
	if not bodies.is_empty():
		Sfx.play(&"kill", -3.0)
