class_name BarrierBreak
extends RefCounted
## The barrier has broken. AegisBarrier makes it and sends it out with `broke`.

## Where the player stood.
var place: Vector3
## The size of the whole barrier, and the share that was left when the player
## broke it by hand. 0 if a blow did it.
var full: float = 0.0
var share_left: float = 0.0
## How many pieces fly: one for every ten points of its size, 4 to 16.
var pieces: int = 4
## Who struck last. Null if the player broke it.
var striker: Foe
## The name of the skill that broke it. Empty for a blow.
var source: StringName = &""
## False if the skill deals its own damage in place of the pieces.
var has_burst: bool = true
