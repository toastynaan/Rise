class_name BoltShot
extends Node3D
## One bolt in flight: a Psychic Bolt, a Fireball, an Ice Shard, a Soul
## Shard or a Spirit Fist. It flies through the air and bursts on the first
## enemy, wall, rock, tree or floor it touches. With more than one burst it
## flies on through enemies and bursts again further along.
##
## It never follows the ground. A shot that keeps its height over the floor
## looks as if it rode up every hill.
##
## Made in code by the bolt abilities (common/shot_ability.gd): create it, add it to the
## level, set the values below, then call launch(), and aim_at() if its
## target stands higher or lower.

const _TOUCH_RADIUS: float = 0.75
## An enemy is this tall at body_scale 1. A shot higher over its head than
## this misses it.
const _BODY_HEIGHT: float = 1.82
const _BOSS_HEIGHT: float = 3.0
const _REACH_UP: float = 0.45
## The physics layers that stop it: floors, walls and rocks, and trees.
const _SOLID_LAYERS: int = 1 | 32
## The steepest it is aimed: this many meters up for each meter ahead.
const _STEEPEST: float = 1.5

var color: Color = Color(0.95, 0.8, 0.45)
var speed: float = 28.0
var max_distance: float = 18.0
## Everything within this distance of the impact is hit.
var burst_radius: float = 0.9
## How many times the bolt bursts before it is spent.
var bursts: int = 1
## How big the bolt looks, in meters. It changes nothing about what it hits.
var visual_radius: float = 0.28

var _direction: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
## The bolt does not burst again until it has travelled this far, so one
## enemy is not hit by two bursts in a row.
var _next_burst_at: float = 0.0
var _hit: HitInfo
var _horde: HordeSim
## How fast it rises now, in m/s. Below 0 it goes down.
var _rise: float = 0.0
## How fast it falls, in m/s². 0 flies straight.
var _fall: float = 0.0
## Where it was a tick ago.
var _place_before: Vector3


## Starts the bolt. `direction` must be flat and normalized.
func launch(origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	_direction = direction
	_hit = hit
	_horde = HordeSim.find(self)
	add_to_group(PortalShots.SHOTS)
	_add_visual()
	global_position = origin
	_place_before = origin
	reset_physics_interpolation()


## Flies straight at a place that is higher or lower. Call after launch().
func aim_at(place: Vector3) -> void:
	var way: Vector3 = place - global_position
	var flat: float = way.slide(Vector3.UP).length()
	if flat > 0.3:
		_set_rise(clampf(way.y / flat, -_STEEPEST, _STEEPEST) * speed)


func get_velocity() -> Vector3:
	return _direction * speed + Vector3.UP * _rise


## Turns its look up or down with its flight.
func _set_rise(rise: float) -> void:
	var before: Vector3 = get_velocity().normalized()
	_rise = rise
	var after: Vector3 = get_velocity().normalized()
	if not before.is_equal_approx(after):
		basis = Basis(Quaternion(before, after)) * basis


func _physics_process(delta: float) -> void:
	fly(delta)
	_travelled += speed * delta
	var at_wall: bool = _has_reached_wall()
	if at_wall or (_travelled >= _next_burst_at and _has_reached_enemy()):
		_burst()
		bursts -= 1
		_next_burst_at = _travelled + maxf(burst_radius * 1.5, 1.5)
		if at_wall or bursts <= 0:
			queue_free()
	elif _travelled >= max_distance:
		queue_free()


## Moves it along for one tick.
func fly(delta: float) -> void:
	_place_before = global_position
	_rise -= _fall * delta
	global_position += get_velocity() * delta


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	_set_rise(0.0)
	rotate_y(_direction.signed_angle_to(direction, Vector3.UP))
	_direction = direction
	_travelled = maxf(_travelled - more_range, 0.0)
	_next_burst_at = minf(_next_burst_at, _travelled)
	global_position = place
	_place_before = place
	reset_physics_interpolation()


## Override to do more than hurt everything in reach.
func _burst() -> void:
	Hits.circle(self, global_position, burst_radius, _hit)


## True if it met something solid in this tick. It is then put there.
func _has_reached_wall() -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_place_before, global_position, _SOLID_LAYERS)
	var found: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if not found.is_empty():
		global_position = found["position"] + found["normal"] * visual_radius * 0.5
		return true
	if _horde != null and _horde.nav.is_walkable_at(global_position) and _horde.nav.get_height_over(global_position) < 0.0:
		global_position.y = _horde.nav.height_at(global_position) + visual_radius * 0.5
		return true
	return false


func _has_reached_enemy() -> bool:
	if _horde == null:
		return false
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(global_position, _TOUCH_RADIUS):
		var top: float = _BODY_HEIGHT * _horde.enemy_types[agents.type_ids[index]].body_scale + _REACH_UP
		if global_position.y - agents.positions[index].y < top:
			return true
	for enemy in Hits.get_big_enemies(self):
		var offset: Vector3 = enemy.global_position - global_position
		if offset.slide(Vector3.UP).length() <= enemy.radius + _TOUCH_RADIUS and -offset.y < _BOSS_HEIGHT:
			return true
	return false


func _add_visual() -> void:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = visual_radius
	sphere.height = visual_radius * 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	var material: ShaderMaterial = ForceLook.glow(1.0)
	SchoolPaint.fill_with(material, color)
	sphere.material = material
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = sphere
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
