class_name FloorCast
extends Resource
## Who lives on a floor: the swarm, the packs, the elites and the boss.
##
## One file per floor in resources/enemies/casts/, floor_1.tres to
## floor_6.tres. How many there are, how fast they grow and how strong bosses
## are is in the floor's FloorPlan instead.
##
##   FloorCast.current()       the cast of the floor the run is on

const _PATH: String = "res://resources/enemies/casts/floor_%d.tres"
const _FLOORS: int = 6

## Who is in the swarm, and when. The type ids are explained in EnemyRoster.
@export var spawns: Array[SpawnShare] = []
@export_group("Groups")
## The fast ones that come together. See PackSpawns.
@export var pack_type: int = 2
## They wait on the ceiling and drop around the player.
@export var pack_drops: bool = false
## The ones that explode, one or two at a time.
@export var elite_type: int = 3
@export_group("Boss")
## Takes the place of the guardian that stands in the level.
@export var guardian: PackedScene
## The type its call brings.
@export var called_type: int = 0


static func of(depth: int) -> FloorCast:
	return load(_PATH % clampi(depth, 1, _FLOORS)) as FloorCast


static func current() -> FloorCast:
	return of(Ascent.depth)


## Writes each type's share of the swarm into `mix`, by type id.
func fill_mix(mix: PackedFloat32Array, elapsed: float, floor_time: float) -> void:
	mix.fill(0.0)
	for entry in spawns:
		if entry.type_id < mix.size():
			mix[entry.type_id] += entry.get_share(elapsed, floor_time)


## Every type that can appear here, each once.
func get_type_ids() -> Array[int]:
	var ids: Array[int] = [pack_type, elite_type, called_type]
	for entry in spawns:
		ids.append(entry.type_id)
	var once: Array[int] = []
	for id in ids:
		if id not in once:
			once.append(id)
	return once
