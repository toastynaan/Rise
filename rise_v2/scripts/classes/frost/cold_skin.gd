extends TraitRule
## Cold Skin, a Frost passive. Once every few seconds an enemy that touches
## the player freezes instead of hitting. A heavy enemy turns Brittle, but
## its hit still lands. A pale shimmer shows that it is ready. Made by
## FrostRules.

const _WAIT: float = 3.0
const _BETTER_WAIT: float = 1.5
const _REACH: float = 1.3
const _HEIGHT: float = 1.6
const _FREEZE_TIME: float = 2.0

var _wait: float = 0.0
var _flakes: GPUParticles3D


func _ready() -> void:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.6
	process.gravity = Vector3(0.0, -0.8, 0.0)
	process.scale_curve = FrostLook.shrink_over_life()
	_flakes = GPUParticles3D.new()
	_flakes.process_material = process
	_flakes.draw_pass_1 = FrostLook.make_flake(0.07)
	_flakes.amount = 14
	_flakes.lifetime = 0.9
	add_child(_flakes)


func _step(delta: float) -> void:
	_wait -= delta
	_flakes.global_position = player.global_position + Vector3.UP
	_flakes.emitting = _wait <= 0.0
	if _wait <= 0.0 and _freeze_one():
		_wait = grade(_WAIT, _BETTER_WAIT)
		Sfx.play(&"impact", -8.0)


func _freeze_one() -> bool:
	var ice: IceRules = horde.status.ice
	var seconds: float = _FREEZE_TIME * player.stats.get_duration_multiplier()
	for index in horde.query_circle(player.global_position, _REACH):
		var place: Vector3 = horde.agents.positions[index]
		if absf(place.y - player.global_position.y) > _HEIGHT or ice.is_iced(index):
			continue
		if ice.freeze(index, seconds):
			FrostFx.burst(self, place, 1.0)
			return true
	return false
