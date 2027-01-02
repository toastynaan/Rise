class_name BoneShot
extends BoltShot
## A bone in flight: a Bone Spear, a Bone Shard, or a splinter of either. It flies
## straight, hits one enemy after another, never the same one twice, and breaks in
## the last.
##
## Made in code: set the values of BoltShot and these, then call launch() and, if its
## target stands higher or lower, aim_at().

## An enemy is this tall at body_scale 1, and a bone this far over its head misses.
const _TALL: float = 2.25
const _BOSS_TALL: float = 3.4

## A name of BoneProps, and its size.
var prop: StringName = &"bone_spear"
var size: float = 1.0
## Turns around its own length, in radians a second.
var spin: float = 0.0
var tail_width: float = 0.07
var tail_length: float = 2.2
## How close to an enemy's middle it must come, in meters.
var touch: float = 0.9
## Enemies it still goes through, the one it breaks in counted.
var hits_left: int = 1
## The keys of those it has hit, or must leave alone.
var struck: Dictionary = {}
## Called after each hit with this shot, the enemy and where its chest was.
var on_hit: Callable

var _look: MeshInstance3D
var _tail: BloodTail
var _turned: float = 0.0


func get_hit() -> HitInfo:
	return _hit


func get_direction() -> Vector3:
	return _direction


func _physics_process(delta: float) -> void:
	fly(delta)
	_travelled += speed * delta
	var is_stopped: bool = _has_reached_wall()
	var foe: Foe = LightningTargets.nearest(self, global_position, touch, struck)
	if foe != null and _is_low_enough(foe):
		_strike(foe)
	if hits_left <= 0 or is_stopped or _travelled >= max_distance:
		_shatter()


func fly(delta: float) -> void:
	super(delta)
	_turned += spin * delta
	_point()


func _is_low_enough(foe: Foe) -> bool:
	var tall: float = _BOSS_TALL if foe.get_boss() != null else _TALL * foe.get_body_scale()
	return global_position.y - foe.get_position().y < tall


func _strike(foe: Foe) -> void:
	struck[foe.get_key()] = true
	hits_left -= 1
	var chest: Vector3 = NecroMove.get_chest(foe)
	foe.strike(_hit, _direction)
	NecroFx.hit(self, chest, _direction, 0.45 + size * 0.4)
	if on_hit.is_valid():
		on_hit.call(self, foe, chest)


func _shatter() -> void:
	NecroFx.bones(self, global_position, 2 + int(size > 0.9), _direction * 3.0, 0.4 + size * 0.2)
	_tail.let_go()
	queue_free()


func _add_visual() -> void:
	_look = BoneProps.make(prop, size)
	_look.set_instance_shader_parameter("heat", 0.18)
	add_child(_look)
	_tail = SoulRope.tail(tail_width, tail_length)
	add_child(_tail)
	_point()


func _point() -> void:
	var way: Vector3 = get_velocity().normalized()
	_look.global_basis = Basis.looking_at(way).rotated(way, _turned).scaled(Vector3.ONE * size)
