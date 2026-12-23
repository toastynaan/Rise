class_name ThrowRules
extends RefCounted
## The numbers that passives and classes change about Force's throws.
##
## Owned by ForceThrows (`horde.bodies.force.rules`). ForceTraits, on the
## player, sets them from the player's traits.

## How far around its landing a thrown body hurts others. Aftershock
## raises it from what the body touches to everything near.
var splash_radius: float = 0.8
## True if a landing also knocks down what it hurts.
var knocks_down: bool = false
## Loaded Bodies: a body with another school's state lands like an armored
## one.
var loads_bodies: bool = false
## Suspension: seconds such a body hangs before it is thrown.
var suspend_time: float = 0.0
## Third Hand: every this many bodies one is caught and thrown on. 0 for
## never.
var catch_every: int = 0
## Backstop: seconds a body driven into a wall is pinned there.
var pin_time: float = 0.0
## Pile-Up: how many enemies trip over one that is down.
var trip_count: int = 0
## Sword Dominion: bodies slice what they fly through and land on.
var slices: bool = false


func reset() -> void:
	splash_radius = 0.8
	knocks_down = false
	loads_bodies = false
	suspend_time = 0.0
	catch_every = 0
	pin_time = 0.0
	trip_count = 0
	slices = false
