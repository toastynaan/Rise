class_name HeavyBlow
extends RefCounted
## One heavy blow that landed. KiRules sends it in `heavy_landed`, one tick
## after the hit.

## The hit itself. `hit.source` is the ability or skill.
var hit: HitInfo
## Where the player stood, and the flat way of the blow.
var origin: Vector3
var way: Vector3
## All it struck, the dead ones too. Ask is_alive() first.
var foes: Array[Foe] = []
## The states each foe had just before the blow, as Status flags, by key.
var states: Dictionary = {}
## The enemy type of each foe, by key. -1 for a boss.
var kinds: Dictionary = {}
## True for each foe that was Fading just before the blow, by key.
var fading: Dictionary = {}
## Seconds each swarm enemy had been Burning just before the blow, by key.
var burns: Dictionary = {}
## True for the free blow of Step In. It opens no other.
var is_free: bool = false
## Above 0 the blow keeps a fire inside for so many seconds (Sleeping Sun).
var seals: float = 0.0


## Where the first foe it struck stands or fell.
func get_place() -> Vector3:
	return foes[0].get_position() if not foes.is_empty() else origin
