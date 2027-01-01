class_name SnowGlobe
extends Node3D
## Snow Globe: a ball of ice around a group that has just been folded. For
## three seconds nobody inside can leave or strike, and nobody walks in.
## Attacks can enter. When it breaks, those inside are crushed and the snow
## bursts out and freezes everybody near.
##
## Made by Collapse: set the values, then add it where the group is.

const MOST: int = 20
const _SNOW_REACH: float = 3.0
const _GROW_TIME: float = 0.2
const _FREEZE_TIME: float = 2.5
const _LUMPS: int = 16
const _SHADER: Shader = preload("res://shaders/snow_globe.gdshader")

## The serials of those shut in.
var prisoners: Array[int] = []
var radius: float = 2.2
var time_left: float = 3.0
var hit: HitInfo

var _total: float = 3.0
var _age: float = 0.0
var _horde: HordeSim
var _ball: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_horde.status.rift.settlers.append(_keep_apart)
	_total = time_left
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	_ball = FireLook.make_visual(FireLook.sphere(), material)
	add_child(_ball)
	_ball.position.y = radius * 0.62
	_add_snow()
	_place_ball()
	Sfx.play(&"grasp", -4.0)


func _exit_tree() -> void:
	if is_instance_valid(_horde) and _horde.status != null:
		_horde.status.rift.settlers.erase(_keep_apart)


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	if time_left <= 0.0:
		_break()


func _process(_delta: float) -> void:
	_place_ball()


## Those inside stay in and cannot strike out. Others are held off.
func _keep_apart(_delta: float) -> void:
	var agents: HordeAgents = _horde.agents
	var inside: Dictionary = {}
	for serial in prisoners:
		inside[serial] = true
		var index: int = agents.find(serial)
		if index == -1:
			continue
		agents.attack_cooldowns[index] = maxf(agents.attack_cooldowns[index], 0.15)
		_hold_at(index, radius * 0.72, true)
	for index in _horde.query_circle(global_position, radius + 0.1):
		if not inside.has(agents.serials[index]) and not _horde.is_agent_heavy(index):
			_hold_at(index, radius + 0.1, false)


func _hold_at(index: int, edge: float, is_inside: bool) -> void:
	var agents: HordeAgents = _horde.agents
	if agents.body_flags[index] & HordeSteering.IN_AIR and not is_inside:
		return
	var offset: Vector3 = RiftSpots.flat(agents.positions[index] - global_position)
	var distance: float = offset.length()
	if (distance <= edge) == is_inside or distance < 0.01:
		return
	var place: Vector3 = global_position + offset / distance * edge
	if _horde.nav.is_walkable_at(place):
		place.y = _horde.nav.height_at(place)
		agents.positions[index] = place


func _break() -> void:
	for serial in prisoners:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.status.rift.release(index)
	Hits.circle(self, global_position, radius, hit)
	for index in _horde.query_circle(global_position, radius + _SNOW_REACH):
		_horde.status.ice.freeze(index, _FREEZE_TIME)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= radius + _SNOW_REACH + enemy.radius:
			_horde.status.ice.freeze_boss(enemy, _FREEZE_TIME)
	var middle: Vector3 = global_position + Vector3.UP * radius * 0.6
	IceShatter.throw(self, middle, _LUMPS, Vector3.UP * 3.0, radius)
	FrostFx.burst(self, global_position, radius + _SNOW_REACH)
	FrostFx.mist(self, middle, 1.7)
	IceSpikes.ring(self, global_position, radius + _SNOW_REACH * 0.8, 0.7, 0.4)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"blast", -5.0)
	queue_free()


func _place_ball() -> void:
	var grown: float = clampf(_age / _GROW_TIME, 0.05, 1.0)
	_ball.scale = Vector3.ONE * radius * 1.12 * grown
	var material: ShaderMaterial = _ball.material_override as ShaderMaterial
	material.set_shader_parameter("cracks", clampf(1.0 - time_left / _total, 0.0, 1.0))
	material.set_shader_parameter("opacity", lerpf(0.35, 1.0, ClearView.get_room(self, global_position + Vector3.UP, radius, radius + 1.5)))


## Snow whirls about inside.
func _add_snow() -> void:
	var snow: GPUParticles3D = GPUParticles3D.new()
	snow.amount = 90
	snow.lifetime = 1.6
	snow.preprocess = 1.0
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = radius * 0.8
	process.gravity = Vector3(0.0, -0.5, 0.0)
	process.orbit_velocity_min = 0.1
	process.orbit_velocity_max = 0.35
	process.scale_min = 0.5
	process.scale_max = 1.2
	snow.process_material = process
	snow.draw_pass_1 = FrostLook.make_flake(0.09)
	snow.position.y = radius * 0.62
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)
