class_name SlashWave
extends Node3D
## One cutting wave. It flies in a straight line and cuts the enemies it
## passes over, each one once.
##
## Made in code by an ability (see SeveringSlash): create it, add it to
## the level, set the values below, then call launch().
##
## Each physics tick the wave moves forward and hits the enemies in the
## strip of ground it just crossed.

const WAVE_SHADER: Shader = preload("res://shaders/slash_wave.gdshader")
## How hard a wall-cutting wave hits walls. Breakable walls need their
## `break_force`.
const _WALL_FORCE: float = 20.0

## Meters per second.
var speed: float = 40.0
var max_distance: float = 14.0
## Half the width of the wave, in meters.
var half_width: float = 1.7
## The wave stops after cutting this many enemies.
var max_hits: int = 1
## True for a wave that slices through breakable walls on its way.
var cuts_walls: bool = false

var _origin: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
var _side: Vector3 = Vector3.RIGHT
var _travelled: float = 0.0
var _hits_done: int = 0
var _hit: HitInfo
var _horde: HordeSim
var _bosses_cut: Array[BigEnemy] = []
var _material: ShaderMaterial = ShaderMaterial.new()


## Starts the wave. `direction` must be flat and normalized.
func launch(origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	_origin = origin
	_direction = direction
	_side = direction.cross(Vector3.UP)
	_hit = hit
	_horde = HordeSim.find(self)
	_add_visual()
	global_transform = Transform3D(Basis.looking_at(direction, Vector3.UP), origin)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var previous: float = _travelled
	_travelled = minf(_travelled + speed * delta, max_distance)
	_cut_swarm(previous, _travelled)
	_cut_bosses(previous, _travelled)
	if cuts_walls:
		Destruction.blast(get_tree(), _origin + _direction * _travelled, half_width, _WALL_FORCE)
	global_position = _origin + _direction * _travelled
	_material.set_shader_parameter("fade", 1.0 - _travelled / max_distance)
	if _travelled >= max_distance or _hits_done >= max_hits:
		queue_free()


## Hits the swarm enemies in the strip between two distances along the path.
func _cut_swarm(near: float, far: float) -> void:
	if _horde == null:
		return
	var middle: Vector3 = _origin + _direction * (near + far) * 0.5
	var search_radius: float = half_width + (far - near) * 0.5 + 0.5
	for index in _horde.query_circle(middle, search_radius):
		if _hits_done >= max_hits:
			return
		if _is_in_strip(_horde.get_agent_position(index), near, far, 0.0):
			_horde.damage_agent(index, _hit, _direction)
			_hits_done += 1


func _cut_bosses(near: float, far: float) -> void:
	for enemy in Hits.get_big_enemies(self):
		if enemy in _bosses_cut or _hits_done >= max_hits:
			continue
		if _is_in_strip(enemy.global_position, near, far, enemy.radius):
			enemy.take_hit(_hit, _direction)
			_bosses_cut.append(enemy)
			_hits_done += 1


func _is_in_strip(position: Vector3, near: float, far: float, margin: float) -> bool:
	var offset: Vector3 = position - _origin
	var along: float = offset.dot(_direction)
	if along < near - margin or along > far + margin:
		return false
	return absf(offset.dot(_side)) <= half_width + margin


func _add_visual() -> void:
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(half_width * 2.3, half_width * 1.5)
	_material.shader = WAVE_SHADER
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = quad
	visual.material_override = _material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tilted like a diagonal cut, so it is not edge-on to a low camera.
	visual.rotation.z = randf_range(0.3, 0.6) * signf(randf() - 0.5)
	add_child(visual)
