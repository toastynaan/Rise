class_name AegisBlow
extends RefCounted
## One blow that reached a player who has a barrier. AegisBarrier makes it and
## sends it out with `struck`.

enum Landing {
	## The barrier took it. What was too much for it went on to health.
	BARRIER,
	## The player is Broken, so it reached health.
	HEALTH,
	## Something of the player's caught it. See `catcher`.
	CAUGHT,
	## The player is Broken, but it struck somebody else instead.
	DIVERTED,
}

## A blow from a heavy enemy or a boss counts as this many, for Retribution.
const HEAVY_WEIGHT: int = 3

## Who struck. Null for an explosion that belongs to nobody.
var striker: Foe
## Where it came from, and the flat way there from the player.
var place: Vector3
var way: Vector3
## The damage, after armor.
var amount: float = 0.0
var landing: Landing = Landing.BARRIER
## What caught it: &"guardian_shields", &"mirror_ward" or a Fusion's own name.
var catcher: StringName = &""
## A catcher sets this if the next blow may be caught as well. Only for a rule
## that says so.
var is_free_catch: bool = false
var style: EnemyAttacks.Style = EnemyAttacks.Style.TOUCH
## True if the barrier was full, or if the player was Broken, as it landed.
var was_full: bool = false
var is_broken: bool = false
var is_heavy: bool = false
## True if the striker already carried a Brand as it struck.
var was_branded: bool = false


func get_weight() -> int:
	return HEAVY_WEIGHT if is_heavy else 1
