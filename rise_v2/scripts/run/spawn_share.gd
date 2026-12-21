class_name SpawnShare
extends Resource
## How much of a floor's swarm one enemy type makes up, over the raid.
##
## Listed in FloorPlan.spawns. Shares are weights: they are compared with
## each other and need not add up to 1.

## The enemy's place in the swarm's roster. See EnemyRoster.
@export var type_id: int = 0
## Seconds into the raid before this type appears at all.
@export var from_time: float = 0.0
## The share when the type first appears.
@export var start_share: float = 1.0
## The share when the clock runs out.
@export var end_share: float = 1.0


func get_share(elapsed: float, floor_time: float) -> float:
	if elapsed < from_time:
		return 0.0
	var progress: float = clampf((elapsed - from_time) / maxf(floor_time - from_time, 1.0), 0.0, 1.0)
	return lerpf(start_share, end_share, progress)
