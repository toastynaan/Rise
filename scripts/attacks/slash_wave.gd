class_name SlashWave
extends Node3D
## One cutting wave. It flies in a straight line and cuts the enemies it
## passes over, each one once.
##
## Made in code by an ability (see SeveringSlash): create it, add it to
## the level, set the values below, then call launch().
##
## Each physics tick the wave moves forward and hits the enemies in the
## strip of ground it just crossed. A wall it cannot slice ends it, or
## turns it round while it has `crossings` left.

const WAVE_SHADER: Shader = preload("res://shaders/slash_wave.gdshader")
## Waves that turn at walls are in this group, so they can be counted.
const ENDLESS_GROUP: StringName = &"endless_waves"
## How hard a wall-cutting wave hits walls. Breakable walls need their
## `break_force`.
const _WALL_FORCE: float = 20.0
## The hole in a sliced wall opens a moment after the cut. The wave flies
## on blindly for this many meters.
const _BREACH_LENGTH: float = 5.0
## A crossing of the room ends after this distance even with no wall met.
const _LONGEST_CROSSING: float = 45.0
## A low wave strikes sparks from the floor this often.
const _SPARK_EVERY_TICKS: int = 4
## A wave that grows stops at this many times its first width.
const _MOST_GROWTH: float = 3.0
## The crescent leaves the blade closed and snaps open in this time.
const _OPEN_TIME: float = 0.07

## Meters per second.
var speed: float = 40.0
var max_distance: float = 14.0
## Half the width of the wave, in meters.
var half_width: float = 1.7
## The wave stops after cutting this many enemies.
var max_hits: int = 1
## This many of the enemies it kills do not count toward `max_hits`.
var free_kills: int = 0
## True for a wave that slices through breakable walls on its way.
var cuts_walls: bool = false
## Above 1 the wave turns round at walls and flies this many times across
## the room, whatever `max_distance` says.
var crossings: int = 1
## True for a wave that skims the floor. The player can jump over it.
var is_low: bool = false
## True for Closing Walls, with Searing Edge: the wave leaves a line along
## both sides of its path in place of one.
var leaves_walls: bool = false
## Above 0 the wave is of blood, and gains this many meters to each side
## with every body it slices (Red Crescent).
var grows: float = 0.0
## The school whose colours it has. See BladePaint.
var school: int = Schools.School.BLADE

var _origin: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
var _side: Vector3 = Vector3.RIGHT
var _travelled: float = 0.0
var _breach_end: float = -1.0
var _hits_done: int = 0
var _hit: HitInfo
var _horde: HordeSim
var _bosses_cut: Array[BigEnemy] = []
var _material: ShaderMaterial = ShaderMaterial.new()
var _visual: MeshInstance3D
var _first_width: float = 1.7
## How high over the ground a low wave flies. It follows slopes.
var _above: float = 1.0


## Starts the wave. `direction` must be flat and normalized.
func launch(origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	_hit = hit
	_first_width = half_width
	_horde = HordeSim.find(self)
	if crossings > 1:
		add_to_group(ENDLESS_GROUP)
		max_distance = _LONGEST_CROSSING
	add_to_group(PortalShots.SHOTS)
	_add_visual()
	_start_crossing(origin, direction)


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	_leave_line()
	max_distance = maxf(max_distance - _travelled + more_range, 1.0)
	_start_crossing(place, direction)


func _start_crossing(origin: Vector3, direction: Vector3) -> void:
	_origin = origin
	_direction = direction
	_side = direction.cross(Vector3.UP)
	_travelled = 0.0
	if _horde != null:
		_above = _horde.nav.get_height_over(origin)
	_breach_end = -1.0
	_bosses_cut.clear()
	global_transform = Transform3D(Basis.looking_at(direction, Vector3.UP), origin)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var previous: float = _travelled
	_travelled = minf(_travelled + speed * delta, max_distance)
	_cut_swarm(previous, _travelled)
	_cut_bosses(previous, _travelled)
	if cuts_walls and Destruction.blast(get_tree(), _origin + _direction * _travelled, half_width, _WALL_FORCE) > 0:
		_breach_end = _travelled + _BREACH_LENGTH
	global_position = _origin + _direction * _travelled
	# Only a wave that skims the floor follows it. Any other would look as if it
	# rode up every hill.
	if is_low and _horde != null:
		global_position.y = _horde.nav.glide(global_position, _above)
	if is_low and Engine.get_physics_frames() % _SPARK_EVERY_TICKS == 0:
		SteelSparks.fire(self, global_position + _side * randf_range(-0.6, 0.6) * half_width, -_direction)
	if crossings <= 1:
		_material.set_shader_parameter("fade", 1.0 - _travelled / max_distance)
	if _hits_done >= max_hits:
		_leave_line()
		queue_free()
	elif _travelled >= max_distance or _is_at_wall():
		_end_crossing()


## Searing Edge: the way it flew hangs in the air.
func _leave_line() -> void:
	if leaves_walls:
		SearingEdgeRule.leave_walls(self, _origin, global_position, half_width, _hit)
	else:
		SearingEdgeRule.leave(self, _origin, global_position, _hit)


func _end_crossing() -> void:
	_leave_line()
	crossings -= 1
	if crossings <= 0:
		queue_free()
		return
	SlashFlash.along(Level.of(self), global_position, _side + Vector3.UP * 0.4, half_width * 2.0)
	# One step back, so the wave does not start inside the wall.
	_start_crossing(global_position - _direction, -_direction)


func _is_at_wall() -> bool:
	if _horde == null or not _horde.is_running() or _travelled <= _breach_end:
		return false
	var ahead: Vector3 = global_position + _direction * 0.5
	return not _horde.nav.is_walkable_at(ahead) or _horde.nav.get_height_over(ahead) < 0.0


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
			_grow()
			if free_kills > 0 and _horde.get_agent_health(index) <= 0.0:
				free_kills -= 1
			else:
				_hits_done += 1


func _cut_bosses(near: float, far: float) -> void:
	for enemy in Hits.get_big_enemies(self):
		if enemy in _bosses_cut or _hits_done >= max_hits:
			continue
		if _is_in_strip(enemy.global_position, near, far, enemy.radius):
			enemy.take_hit(_hit, _direction)
			_grow()
			_bosses_cut.append(enemy)
			_hits_done += 1


func _grow() -> void:
	if grows <= 0.0:
		return
	half_width = minf(half_width + grows, _first_width * _MOST_GROWTH)
	_material.set_shader_parameter("half_width", half_width * 1.1)


## The picture catches up with the width.
func _process(delta: float) -> void:
	if grows > 0.0:
		_visual.scale.x = move_toward(_visual.scale.x, half_width / _first_width, 14.0 * delta)


func _is_in_strip(position: Vector3, near: float, far: float, margin: float) -> bool:
	var offset: Vector3 = position - _origin
	var along: float = offset.dot(_direction)
	if along < near - margin or along > far + margin:
		return false
	return absf(offset.dot(_side)) <= half_width + margin


func _add_visual() -> void:
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(half_width * 2.2, half_width * 1.2 + 1.2)
	_material.shader = WAVE_SHADER
	_material.set_shader_parameter("half_width", half_width * 1.1)
	_material.set_shader_parameter("half_depth", quad.size.y * 0.5)
	_material.set_shader_parameter("seed", randf() * 9.0)
	SchoolPaint.fill(_material, school)
	_material.set_shader_parameter("open", 0.35)
	create_tween().tween_property(_material, "shader_parameter/open", 1.0, _OPEN_TIME).set_ease(Tween.EASE_OUT)
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = quad
	visual.material_override = _material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tilted like a diagonal cut, so it is not edge-on to a low camera. A
	# low wave lies flat on the floor.
	if not is_low:
		visual.rotation.z = randf_range(0.3, 0.6) * signf(randf() - 0.5)
	add_child(visual)
	_visual = visual
