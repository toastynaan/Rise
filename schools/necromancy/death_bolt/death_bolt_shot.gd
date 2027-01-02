class_name DeathBoltShot
extends BoltShot
## One Death Bolt in flight. It bends after its enemy, and after the next one when that
## one dies first.
##
## Made in code by death_bolt.gd: set the values of BoltShot and these, then call
## launch().

const _TOUCH: float = 0.7
const _LONGEST: float = 1.8
const _NEXT_REACH: float = 7.0
## How fast it bends right after it came out of a body. Any slower, and it circles around
## somebody close by until its way is used up.
const SHARP_TURN: float = 18.0
## The steepest it flies up or down, in radians.
const _STEEPEST_TILT: float = 1.1
const _HEAD: Shader = preload("res://schools/necromancy/death_bolt/death_head.gdshader")

static var _head_mesh: SphereMesh

var foe: Foe
## How fast it bends, in radians a second. It grows while it flies, so that it never
## circles around anybody.
var turn_speed: float = 5.0
## Enemies it still goes on to after a kill.
var jumps: int = 0
## Called with whoever it has killed, and where the chest was.
var on_kill: Callable

var _way: Vector3 = Vector3.FORWARD
var _age: float = 0.0
var _tail: BloodTail
var _look: MeshInstance3D
var _struck: Dictionary = {}


func launch(origin: Vector3, direction: Vector3, hit: HitInfo) -> void:
	_way = direction
	super(origin, direction, hit)


func get_velocity() -> Vector3:
	return _way * speed


func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	super(place, direction, more_range)
	_way = direction
	foe = null


func _physics_process(delta: float) -> void:
	_age += delta
	turn_speed += delta * 22.0
	_follow(delta)
	fly(delta)
	_travelled += speed * delta
	if _has_reached_wall() or _travelled >= max_distance or _age > _LONGEST:
		_go_out()
	elif foe != null and _is_at(foe):
		_strike()


func fly(delta: float) -> void:
	_place_before = global_position
	global_position += _way * speed * delta
	_look.global_basis = Basis.looking_at(_way).scaled(Vector3.ONE * visual_radius)


func _follow(delta: float) -> void:
	if foe == null or not foe.is_alive():
		foe = LightningTargets.nearest(self, global_position, _NEXT_REACH, _struck)
	if foe == null:
		return
	# It turns to the side and tilts apart from each other. Straight around, it would
	# dive through the floor after somebody behind it.
	var wanted: Vector3 = (NecroMove.get_chest(foe) - global_position).normalized()
	var most: float = turn_speed * delta
	var flat: Vector3 = _way.slide(Vector3.UP).normalized()
	var wanted_flat: Vector3 = wanted.slide(Vector3.UP)
	if wanted_flat.length() > 0.05:
		flat = flat.rotated(Vector3.UP, clampf(flat.signed_angle_to(wanted_flat.normalized(), Vector3.UP), -most, most))
	var tilt: float = move_toward(asin(clampf(_way.y, -1.0, 1.0)), clampf(asin(clampf(wanted.y, -1.0, 1.0)), -_STEEPEST_TILT, _STEEPEST_TILT), most)
	_way = flat * cos(tilt) + Vector3.UP * sin(tilt)


func _is_at(target: Foe) -> bool:
	var chest: Vector3 = NecroMove.get_chest(target)
	var near: float = _TOUCH * maxf(target.get_body_scale(), 1.0)
	if target.get_boss() != null:
		near = maxf(near, target.get_boss().radius + 0.3)
	return Geometry3D.get_closest_point_to_segment(chest, _place_before, global_position).distance_to(chest) < near


func _strike() -> void:
	var chest: Vector3 = NecroMove.get_chest(foe)
	_struck[foe.get_key()] = true
	foe.strike(_hit, _way.slide(Vector3.UP).normalized())
	NecroFx.hit(self, chest, _way, 0.5 + visual_radius * 2.5)
	var has_killed: bool = not foe.is_alive()
	if has_killed and on_kill.is_valid():
		on_kill.call(foe, chest)
	if not has_killed or jumps <= 0:
		_go_out()
		return
	jumps -= 1
	turn_speed = maxf(turn_speed, SHARP_TURN)
	_age = 0.0
	_travelled = 0.0


func _go_out() -> void:
	NecroFx.wisps(self, global_position, _way * 3.0, 3)
	_tail.let_go()
	queue_free()


func _add_visual() -> void:
	if _head_mesh == null:
		_head_mesh = SphereMesh.new()
		_head_mesh.radius = 1.0
		_head_mesh.height = 2.0
		_head_mesh.radial_segments = 14
		_head_mesh.rings = 9
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = _HEAD
		_head_mesh.material = paint
	_look = MeshInstance3D.new()
	_look.mesh = _head_mesh
	_look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look.basis = Basis.looking_at(_way).scaled(Vector3.ONE * visual_radius)
	add_child(_look)
	_tail = SoulRope.tail(visual_radius * 0.85, visual_radius * 15.0)
	add_child(_tail)
