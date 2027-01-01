class_name BarrageSword
extends Node3D
## One sword of Blade Barrage. It forms beside the swordsman's shoulder and hangs
## there with its point ahead. Then it is shot, straight and as fast as a bullet.
##
## Made by blade_barrage.gd: set the values, add it to the level, call hang() on
## every tick, and launch() once. From then on it looks after itself.

const _GLIDE: float = 16.0
## The physics layers that stop it: floors, walls and rocks, and trees.
const _SOLID_LAYERS: int = 1 | 32
const _HALF_WIDTH: float = 0.5
const _STREAK_LENGTH: float = 4.5
## Seconds it stays in a wall, and how deep it goes in, as a share of its blade.
const _STUCK_TIME: float = 0.7
const _DEPTH: float = 0.45
## How sharply a Seeking sword turns, in radians a second.
const _TURN_SPEED: float = 9.0
## It draws back this far just before it is shot, in meters.
const _DRAW_BACK: float = 0.45

var length: float = 1.3
var school: int = Schools.School.BLADE
var speed: float = 55.0
var max_distance: float = 20.0
## How many enemies it cuts before it breaks.
var pierce: int = 1
## True for Seeking: it turns after its target.
var seeks: bool = false
## Seconds a normal enemy is held where it was hit.
var pins: float = 0.0
## Whom it is shot at, for Seeking and Greatswords. Null for a sword that goes
## into a portal.
var foe: Foe
var hit: HitInfo

var _sword: SpiritSword
var _streak: SwordStreak
var _way: Vector3 = Vector3.FORWARD
var _flown: float = 0.0
## Where it was shot from, or where it left a portal.
var _begin: Vector3 = Vector3.ZERO
## How far it had flown when its tail began.
var _tail_from: float = 0.0
var _is_shot: bool = false
var _cuts: CutOnce = CutOnce.new()


func _ready() -> void:
	_sword = SpiritSword.make(SwordForge.Shape.WINGED, length, school)
	_sword.position.z = length * 0.5
	add_child(_sword)
	_sword.appear(0.22)


## Stays at its place beside the swordsman, its point toward `aim`. `drawn` is how
## far it has drawn back for the shot, from 0 to 1.
func hang(place: Vector3, aim: Vector3, drawn: float, delta: float) -> void:
	var way: Vector3 = aim - place
	if way.length_squared() < 0.01 or absf(way.normalized().y) > 0.97:
		return
	var goal: Transform3D = Transform3D(Basis.looking_at(way, Vector3.UP), place - way.normalized() * _DRAW_BACK * drawn)
	global_transform = global_transform.interpolate_with(goal, 1.0 - exp(-_GLIDE * delta))


func launch(place: Vector3, way: Vector3) -> void:
	_is_shot = true
	add_to_group(PortalShots.SHOTS)
	_put(place, way)
	_sword.flash(0.12)
	Sfx.play(&"blade_shot", -7.0)


## PortalShots calls this.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	_leave_line()
	_streak.let_go()
	max_distance += more_range
	_put(place, direction)


## Lets it fly on from a place, with a new tail.
func _put(place: Vector3, way: Vector3) -> void:
	global_position = place
	_begin = place
	_tail_from = _flown
	_way = way.normalized()
	_turn()
	reset_physics_interpolation()
	_streak = SwordStreak.make(length * 0.15, _STREAK_LENGTH, school)
	add_child(_streak)


## For the Searing Edge: the way it has flown.
func _leave_line() -> void:
	SearingEdgeRule.leave(self, _begin, global_position, hit)


## For one that is not needed any more.
func vanish() -> void:
	_sword.fade(0.15)
	_sword.tree_exited.connect(queue_free)


func _turn() -> void:
	if absf(_way.y) < 0.99:
		global_basis = Basis.looking_at(_way, Vector3.UP)


func _physics_process(delta: float) -> void:
	if not _is_shot:
		return
	if seeks and foe != null and foe.is_alive():
		var wish: Vector3 = (foe.get_position() + Vector3.UP * foe.get_body_scale() - global_position).normalized()
		_way = _way.slerp(wish, clampf(_TURN_SPEED * delta / maxf(_way.angle_to(wish), 0.001), 0.0, 1.0)).normalized()
		_turn()
	var before: Vector3 = global_position
	var after: Vector3 = before + _way * speed * delta
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(before, after, _SOLID_LAYERS))
	if not wall.is_empty():
		after = wall["position"]
	global_position = after
	_flown += before.distance_to(after)
	_streak.grow(_flown - _tail_from)
	var struck: int = _cuts.strip(self, before, after, _HALF_WIDTH, hit, _way.slide(Vector3.UP).normalized(), pierce)
	pierce -= struck
	if struck > 0 and pins > 0.0:
		_pin()
	if pierce <= 0:
		_break()
	elif not wall.is_empty():
		_stick()
	elif _flown >= max_distance:
		_end(0.12)


## It breaks in the body of the last one it cuts.
func _break() -> void:
	_leave_line()
	_streak.let_go()
	_sword.shatter(_way, 9.0)
	SteelSparks.glint(self, global_position, 1.0, 4.0)
	queue_free()


## It stays in the wall or the ground for a moment.
func _stick() -> void:
	global_position += _way * length * (_DEPTH - 0.5)
	SteelShards.burst(self, global_position + _way * length * 0.1, -_way, 0.8, 6.0, 0.35, 6, school)
	_end(_STUCK_TIME)


func _end(seconds: float) -> void:
	_is_shot = false
	remove_from_group(PortalShots.SHOTS)
	_leave_line()
	_streak.let_go()
	_sword.fade(seconds)
	_sword.tree_exited.connect(queue_free)


func _pin() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and foe != null and foe.get_index() != -1 and _cuts.was_cut(foe.get_key()):
		horde.bodies.hold(foe.get_index(), pins)
