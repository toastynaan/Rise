extends TraitRule
## Heat, the Ashwalker's Core. The more enemies burn near the player, the
## faster the player attacks. Embers and a glow around the player show how
## hot it is. Made by FireRules.

const GROUP: String = "player_heat"
const _RANGE: float = 7.0
## This many burning enemies in range are full Heat.
const _FULL: float = 16.0
const _MAX_HASTE: float = 0.6
const _BETTER_MAX_HASTE: float = 1.0
const _BEAT: float = 0.2
const _BOSS_WEIGHT: float = 6.0

## From 0 to 1.
var heat: float = 0.0

var _wait: float = 0.0
var _goal: float = 0.0
var _light: OmniLight3D
var _embers: GPUParticles3D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.4, 0.12)
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	add_child(_light)
	_embers = GPUParticles3D.new()
	_embers.process_material = FireLook.make_spark_process(0.7, 3.0, 35.0)
	_embers.draw_pass_1 = FireLook.make_spark_mesh(0.055)
	_embers.amount = 40
	_embers.lifetime = 0.9
	_embers.amount_ratio = 0.0
	add_child(_embers)


func _end() -> void:
	player.stats.set_haste(&"heat", 0.0)


func _step(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BEAT
		_goal = _measure()
		player.stats.set_haste(&"heat", heat * grade(_MAX_HASTE, _BETTER_MAX_HASTE))
	# It rises fast and cools slowly.
	heat = move_toward(heat, _goal, delta * (1.6 if _goal > heat else 0.35))


func _measure() -> float:
	var count: float = horde.status.burn.find_near(player.global_position, _RANGE).size()
	for enemy in BurnRules.get_burning_bosses(self):
		if enemy.get_flat_distance_to(player.global_position) <= _RANGE + enemy.radius:
			count += _BOSS_WEIGHT
	return clampf(count / _FULL, 0.0, 1.0)


func _process(_delta: float) -> void:
	var place: Vector3 = player.get_global_transform_interpolated().origin
	_light.global_position = place + Vector3.UP * 1.3
	_light.light_energy = heat * 1.8
	_embers.global_position = place + Vector3.UP * 0.7
	_embers.amount_ratio = heat
	_embers.emitting = heat > 0.05
