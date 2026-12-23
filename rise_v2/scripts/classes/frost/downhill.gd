class_name DownhillRule
extends TraitRule
## Downhill, the Icebreaker's Specialization step. Each body that Breaker
## breaks makes the player run faster for a moment. At full speed Breaker
## kills at any health. Made by FrostRules.
##
## With the "head_on" trait (Epic), running into a Brittle enemy at full
## speed breaks its ice at once, harder than it would break by itself. That
## spends the speed.

const _PER_BREAK: float = 0.04
const _MOST: int = 10
const _TIME: float = 3.0
const _HEAD_ON_STRENGTH: float = 1.5
const _HEAD_ON_REACH: float = 1.5

var _breaks: int = 0
var _time_left: float = 0.0
var _breaker: BreakerRule
var _trail: GPUParticles3D


func is_at_full_speed() -> bool:
	return _breaks >= _MOST


func _ready() -> void:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.4, 0.7, 0.4)
	process.gravity = Vector3(0.0, -2.0, 0.0)
	process.scale_curve = FrostLook.shrink_over_life()
	_trail = GPUParticles3D.new()
	_trail.process_material = process
	_trail.draw_pass_1 = FrostLook.make_flake(0.1)
	_trail.amount = 50
	_trail.lifetime = 0.7
	_trail.emitting = false
	add_child(_trail)


func _end() -> void:
	player.stats.set_pace(&"downhill", 0.0)
	if is_instance_valid(_breaker):
		_breaker.is_at_full_speed = false


func _step(delta: float) -> void:
	if not is_instance_valid(_breaker):
		_breaker = get_parent().get_node_or_null("Breaker") as BreakerRule
		if _breaker == null:
			return
		_breaker.broke.connect(_on_broke)
	_time_left -= delta
	if _time_left <= 0.0:
		_breaks = 0
	if is_at_full_speed() and player.traits.has(&"head_on") and _ram_brittle():
		_breaks = 0
	_breaker.is_at_full_speed = is_at_full_speed()
	player.stats.set_pace(&"downhill", _breaks * _PER_BREAK)
	_trail.global_position = player.global_position + Vector3.UP * 0.9
	_trail.emitting = _breaks > 0
	_trail.amount_ratio = float(_breaks) / _MOST


func _on_broke(_place: Vector3) -> void:
	_breaks = mini(_breaks + 1, _MOST)
	_time_left = _TIME


func _ram_brittle() -> bool:
	var ice: IceRules = horde.status.ice
	var place: Vector3 = player.global_position
	for index in horde.query_circle(place, _HEAD_ON_REACH):
		if ice.is_brittle(index) and ice.break_ice(index, _HEAD_ON_STRENGTH):
			_show_blow()
			return true
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(place) <= enemy.radius + _HEAD_ON_REACH * 0.7 and ice.break_boss_ice(enemy, _HEAD_ON_STRENGTH):
			_show_blow()
			return true
	return false


func _show_blow() -> void:
	GameEvents.camera_shake_requested.emit(0.45)
	HitStop.stop(0.05)
	Sfx.play(&"blast", -3.0)
