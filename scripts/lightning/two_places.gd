class_name TwoPlaces
extends RefCounted
## Two Places at Once, the Stormrunner's Synergy step. After Lightning Step
## or Ride the Lightning the next ability of another school fires twice:
## where the player was, and where they are. Ability does the firing.

const _WAIT: float = 5.0


## A skill calls this with the place that the player has just left. Does
## nothing without the trait.
static func leave(player: PlayerController, place: Vector3) -> void:
	if not player.traits.has(&"two_places_at_once"):
		return
	player.offense.second_place = place
	player.offense.second_place_until = Engine.get_physics_frames() + ceili(_WAIT * Engine.physics_ticks_per_second)
	FloorCharges.of(player).mark(place, 0.9, _WAIT)
