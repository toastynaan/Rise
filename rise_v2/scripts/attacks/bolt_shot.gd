class_name BoltShot
extends Node3D
## One bolt in flight: a Psychic Bolt, a Fireball, an Ice Shard, a Soul
## Shard or a Spirit Fist. It flies straight and bursts on the first
## enemy or wall it reaches. With more than one burst it flies on through
## enemies and bursts again further along. A wall always stops it.
##
## Made in code by the bolt abilities (common/shot_ability.gd): create it, add it to the
## level, set the values below, then call launch().

const _TOUCH_RADIUS: float = 0.75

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
## How high over the ground it flies. It follows slopes.
var _above: float = 1.0


## Starts the bolt. `direction` must be flat and normalized.
func launch(origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	_direction = direction
	_hit = hit
	_horde = HordeSim.find(self)
	add_to_group(PortalShots.SHOTS)
	_add_visual()
	global_position = origin
	if _horde != null:
		_above = _horde.nav.get_height_over(origin)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	fly(delta)
	_travelled += speed * delta
	var at_wall: bool = _horde != null and not _horde.nav.is_walkable_at(global_position)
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
	global_position += _direction * speed * delta
	if _horde != null:
		global_position.y = _horde.nav.glide(global_position, _above)


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	rotate_y(_direction.signed_angle_to(direction, Vector3.UP))
	_direction = direction
	_travelled = maxf(_travelled - more_range, 0.0)
	_next_burst_at = minf(_next_burst_at, _travelled)
	global_position = place
	reset_physics_interpolation()


## Override to do more than hurt everything in reach.
func _burst() -> void:
	Hits.circle(self, global_position, burst_radius, _hit)


func _has_reached_enemy() -> bool:
	if _horde == null:
		return false
	if not _horde.query_circle(global_position, _TOUCH_RADIUS).is_empty():
		return true
	for enemy in Hits.get_big_enemies(self):
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		if offset.length() <= enemy.radius + _TOUCH_RADIUS:
			return true
	return false


func _add_visual() -> void:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = visual_radius
	sphere.height = visual_radius * 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	sphere.material = material
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = sphere
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
