class_name FloorPlan
extends Resource
## Everything that changes from one floor to the next: who is in the
## swarm, how fast it grows, how strong the bosses are and how good the
## cards are.
##
## One file per floor in resources/floors/. Ascent lists them in order.
##
## The idea behind the numbers:
##   A floor opens with few enemies, so a new build has time to level.
##   After `growth_delay` seconds every enemy starts to gain health and
##   damage by the minute, and the crowd thickens all the way through.
##   Inside a floor the same enemy still grows only a little (a bit over
##   twice the health by the end). The big steps come from tougher types
##   joining.
##   Each floor's own types are a step above the last floor's, so a new
##   floor opens ahead of the player. The old, weak types still appear,
##   which is how the player sees how far they have come.

@export var display_name: String = "The Crypt"
## One line under the name, while the floor loads.
@export var tagline: String = ""

@export_group("Swarm")
## Enemies alive at the start of the raid, and at its thickest.
@export var start_count: int = 30
@export var peak_count: int = 300
## Seconds from the start of the raid to the peak count.
@export var ramp_time: float = 420.0
## 1 is a straight rise. Higher keeps the first minutes thin and saves
## the flood for the end.
@export var ramp_curve: float = 1.5
## Enemies added per second at the start of the raid, and at its end. The
## spawn speed is what a strong build is really fighting: the faster it
## kills, the more arrive.
@export var start_rate: float = 4.0
@export var peak_rate: float = 36.0
## Who is in the swarm, and when.
@export var spawns: Array[SpawnShare] = []
## The swarm's speed when the raid starts, as a share of its normal
## speed. 0.75 means a quarter slower. It rises to normal over
## `opening_time` seconds. 1 means no slow opening.
@export_range(0.3, 1.0) var opening_speed: float = 1.0
@export var opening_time: float = 150.0
## Seconds into the raid before enemies start to grow. Until then they
## have the numbers in their data files.
@export var growth_delay: float = 90.0
## 1.1 means every enemy has 10% more health each minute once growth has
## started, a bit over twice as much by the end of a ten-minute clock.
@export var health_growth: float = 1.1
@export var damage_growth: float = 1.045
@export var speed_growth: float = 1.012

## Multiplies the health and the damage of every enemy from the start, for
## the deep floors.
@export var enemy_health: float = 1.0
@export var enemy_damage: float = 1.0

@export_group("Bosses")
## Multiplies the health of adventurers and the floor guardian.
@export var boss_health: float = 1.0
## Multiplies the damage of every boss attack and every explosion.
@export var boss_damage: float = 1.0

@export_group("Cards")
## Multiplies the experience every enemy gives. Deeper floors have
## tougher enemies that are worth far more, so they need less than 1.
@export var xp_scale: float = 1.0
## The tier a new ability is offered at on this floor.
@export var new_ability_tier: AbilityTier.Tier = AbilityTier.Tier.COMMON
## Rerolls handed out on arrival.
@export var rerolls_gained: int = 1


## Writes each type's share of the swarm into `mix`, by type id.
func fill_mix(mix: PackedFloat32Array, elapsed: float, floor_time: float) -> void:
	mix.fill(0.0)
	for entry in spawns:
		if entry.type_id < mix.size():
			mix[entry.type_id] += entry.get_share(elapsed, floor_time)


func get_health_scale(seconds: float) -> float:
	return enemy_health * pow(health_growth, _get_growth_minutes(seconds))


func get_damage_scale(seconds: float) -> float:
	return enemy_damage * pow(damage_growth, _get_growth_minutes(seconds))


func get_speed_scale(seconds: float) -> float:
	var opening: float = lerpf(opening_speed, 1.0, clampf(seconds / maxf(opening_time, 1.0), 0.0, 1.0))
	return opening * pow(speed_growth, _get_growth_minutes(seconds))


## Minutes since enemies started to grow.
func _get_growth_minutes(seconds: float) -> float:
	return maxf(seconds - growth_delay, 0.0) / 60.0
