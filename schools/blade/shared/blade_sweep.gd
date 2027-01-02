class_name BladeSweep
extends Node3D
## One slash that races round a place, from the moment it starts until it has come
## round. It cuts each enemy as it passes, so a crowd falls one after another and
## not all at once. Used by Blade Orbit, and by Flying Sword's Dance of Steel.
##
## Set the values below, add it to the player or to the level, put it where its
## middle is, and call start(). It goes wherever its parent goes. On a slope it lies
## along the slope, so that no part of it is under the grass.

## Whoever is pressed against the swordsman is cut wherever they stand.
const _CORE: float = 1.0
const _FULL_TURN: float = 6.1
## The steepest it lies, as a tangent.
const _STEEPEST: float = 0.6

## Seconds until it has come round.
var seconds: float = 0.2
var radius: float = 3.2
## Nobody nearer than this is cut. For a slash outside of another.
var inner: float = 0.0
## How far to each side of the middle it cuts, in radians.
var half_angle: float = 2.1
## 1 goes round to the right, -1 to the left.
var turn: float = 1.0
## How broad it is drawn. 1 is normal.
var weight: float = 1.0
var school: int = Schools.School.BLADE
## It leans by this much, in radians.
var lean: float = 0.0

var _way: Vector3 = Vector3.FORWARD
var _hit: HitInfo
var _age: float = 0.0
var _done: CutOnce = CutOnce.new()


func start(way: Vector3, hit: HitInfo) -> void:
	_way = way
	_hit = hit
	global_basis = _get_ground_tilt() * Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, lean)
	# A full turn is drawn a little short, so that its point does not run into
	# its tail.
	var look: SweepLook = SweepLook.make(radius, minf(half_angle * 2.0 + 0.7, _FULL_TURN), turn, school, weight)
	add_child(look)
	look.tree_exited.connect(queue_free)
	look.play(seconds)
	reset_physics_interpolation()


## Turns something level so that it lies along the ground around here.
func _get_ground_tilt() -> Basis:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.nav.ground == null:
		return Basis.IDENTITY
	var slope: Vector2 = Vector2(_get_rise(horde.nav, Vector3.RIGHT), _get_rise(horde.nav, Vector3.BACK)).limit_length(_STEEPEST)
	return Basis(Quaternion(Vector3.UP, Vector3(-slope.x, 1.0, -slope.y).normalized()))


## How much the ground rises with every meter along `way`.
func _get_rise(nav: NavGrid, way: Vector3) -> float:
	var ends: Array[float] = []
	for place: Vector3 in [global_position - way * radius, global_position + way * radius]:
		if not nav.is_walkable_at(place):
			# A wall or a drop is no slope.
			place = global_position
		ends.append(nav.height_at(place))
	return (ends[1] - ends[0]) / (radius * 2.0)


func _physics_process(delta: float) -> void:
	if _age >= seconds:
		return
	_age += delta
	_cut_until(clampf(_age / seconds, 0.0, 1.0))


## Cuts everyone the blade has reached by now.
func _cut_until(share: float) -> void:
	var center: Vector3 = global_position
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.query_circle(center, radius):
			var out: Vector3 = (horde.get_agent_position(index) - center).slide(Vector3.UP)
			var key: int = horde.agents.serials[index]
			if _has_reached(out, 0.0, share) and not _done.was_cut(key):
				_done.spare(key)
				horde.damage_agent(index, _hit, out.normalized())
	for boss in Hits.get_big_enemies(self):
		var out: Vector3 = (boss.global_position - center).slide(Vector3.UP)
		var key: int = -boss.get_instance_id()
		if out.length() <= radius + boss.radius and _has_reached(out, boss.radius, share) and not _done.was_cut(key):
			_done.spare(key)
			boss.take_hit(_hit, out.normalized())


func _has_reached(out: Vector3, size: float, share: float) -> bool:
	if out.length() < inner - size:
		return false
	if out.length() < _CORE + size:
		return true
	# Positive is further round the way the blade goes.
	var angle: float = -_way.signed_angle_to(out, Vector3.UP) * turn
	return absf(angle) <= half_angle and angle <= lerpf(-half_angle, half_angle, share)
