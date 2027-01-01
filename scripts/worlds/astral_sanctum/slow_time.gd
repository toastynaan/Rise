class_name SlowTime
extends RuleShift
## Time runs thin. The swarm, the bosses and everything this world turns by
## itself crawl, and the player does not. The stars draw circles meanwhile.
## A child of RuleShifts.

const _SWARM: float = 0.25
const _BOSSES: float = 0.42
const _WORLD: float = 0.12


func _init() -> void:
	title = "TIME RUNS THIN"
	hint = "The swarm crawls. You do not"
	color = Color(1.0, 0.74, 0.34)
	shade_color = Color(0.68, 0.52, 0.62)
	moon_color = Color(1.0, 0.82, 0.55)
	seconds = 12.0


func begin() -> void:
	_set_pace(_SWARM, _BOSSES, _WORLD)


func end() -> void:
	_set_pace(1.0, 1.0, 1.0)


func paint(sky: ShaderMaterial, share: float) -> void:
	sky.set_shader_parameter("trails", share)


func _set_pace(swarm: float, bosses: float, world: float) -> void:
	if is_instance_valid(horde):
		horde.tempo = swarm
	EnemyAttacks.tempo = bosses
	RuleShifts.world_pace = world
