class_name SpiritFist
extends Node3D
## One ghost fist in flight. It strikes each enemy in its way once, goes
## through `pierce` of them and is gone after the last, or at a wall.
##
## Made in code: create it, set the values below, add it to the level, then
## call launch().

const _HALF_WIDTH: float = 0.55
const _LOOK_SIZE: float = 2.1
## It starts this far in front of the player, so that it hides nobody.
const _START: float = 0.9

var hit: HitInfo
var speed: float = 17.0
var reach: float = 15.0
var pierce: int = 2
## 1 is an ordinary fist.
var size: float = 1.0
var is_heavy: bool = false
## True if it stops what an archer or a mage is preparing.
var stops_attacks: bool = false

var _way: Vector3
var _flown: float = 0.0
var _left: int = 0
var _struck: Dictionary = {}
var _nav: NavGrid
var _look: ShaderMaterial


func launch(from: Vector3, way: Vector3) -> void:
	add_to_group(PortalShots.SHOTS)
	_way = way
	_left = pierce
	_nav = HordeSim.find(self).nav
	_look = KiLook.ghost(0.7)
	var fist: MeshInstance3D = SoulLook.show(KiLook.fist(), _look)
	var tail: MeshInstance3D = SoulLook.show(KiLook.arm(), KiLook.ghost(0.35))
	fist.scale = Vector3.ONE * _LOOK_SIZE * sqrt(size) * (1.15 if is_heavy else 1.0)
	tail.scale = Vector3(size, size, 1.3)
	tail.position.z = 1.3
	add_child(fist)
	add_child(tail)
	add_child(ShotTrail.make(Schools.School.KI, 0.3 * size, 3.2))
	global_transform = SoulLook.aim(from + way * _START, way, Vector3.ONE)
	reset_physics_interpolation()


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	_way = direction
	_flown = maxf(_flown - more_range, 0.0)
	global_transform = SoulLook.aim(Vector3(place.x, global_position.y, place.z), direction, Vector3.ONE)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var from: Vector3 = global_position
	var to: Vector3 = from + _way * speed * delta
	_flown += speed * delta
	for foe in LightningTargets.along(self, from, to, _HALF_WIDTH * size, _struck):
		_strike(foe)
		if _left <= 0:
			queue_free()
			return
	if _flown >= reach or not _nav.is_walkable_at(to):
		KiFx.ring(self, RiftSpots.on_floor(HordeSim.find(self), from), 0.8 * size)
		queue_free()
		return
	global_position = to


func _strike(foe: Foe) -> void:
	_left -= 1
	var boss: BigEnemy = foe.get_boss()
	if stops_attacks and boss != null and boss.interrupt():
		KiFx.ring(self, boss.global_position, 2.0)
	if is_heavy:
		KiRules.find(self).open_blow(hit, global_position, _way)
	foe.strike(hit, _way)
	Sfx.play(&"impact", -8.0)
