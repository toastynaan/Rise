class_name AegisHammers
extends Node3D
## Things of light that fall on enemies: hammers, the tower-sized shield of
## Skyfall and the keep of a Bastion.
##
##   var drop: AegisHammers.Drop = AegisHammers.of(self).drop(foe, hit, 1.0)
##   drop.delay = 0.3          seconds before it falls
##   drop.brands = 2.5         also Brands everyone within so many meters
##   drop.shape = AegisLook.keep()
##
## It follows its target until it falls, and falls on the place where that
## target was if it dies. The signal `landed` tells of each one.

signal landed(one: Drop)

const _GROUP: String = "aegis_hammers"
const _FALL_TIME: float = 0.16
const _REST: float = 0.3
const _FADE: float = 0.25
const _MOST: int = 40
## A hammer looks larger than the spot it hits, or the crowd hides it.
const _HAMMER_SIZE: float = 1.7


class Drop:
	var foe: Foe
	var place: Vector3
	var hit: HitInfo
	var radius: float = 1.0
	var delay: float = 0.0
	var brands: float = 0.0
	var size: float = 1.0
	var shape: Mesh
	var is_plate: bool = false
	## Shapes as large as a house: thin, and clear near the camera.
	var is_huge: bool = false
	## How far up it hangs before it falls.
	var height: float = 6.0
	## Above 0 it breaks marked walls that near.
	var breaks_walls: float = 0.0
	var time: float = 0.0
	var has_struck: bool = false
	var yaw: float = 0.0
	var visual: MeshInstance3D


var _drops: Array[Drop] = []


static func of(source: Node) -> AegisHammers:
	var hammers: AegisHammers = source.get_tree().get_first_node_in_group(_GROUP) as AegisHammers
	if hammers == null:
		hammers = AegisHammers.new()
		Level.of(source).add_child(hammers)
	return hammers


## `foe` may be null. Then set `place`.
func drop(foe: Foe, hit: HitInfo, radius: float) -> Drop:
	var one: Drop = Drop.new()
	one.foe = foe
	one.hit = hit
	one.radius = radius
	one.shape = AegisLook.hammer()
	one.yaw = randf() * TAU
	if foe != null:
		one.place = foe.get_position()
	if _drops.size() < _MOST:
		_drops.append(one)
	return one


func get_drops() -> Array[Drop]:
	return _drops


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _physics_process(delta: float) -> void:
	for n in range(_drops.size() - 1, -1, -1):
		var one: Drop = _drops[n]
		one.time += delta
		if one.time < one.delay:
			continue
		if not one.has_struck and one.foe != null and one.foe.is_alive():
			one.place = one.foe.get_position()
		if not one.has_struck and one.time >= one.delay + _FALL_TIME:
			one.has_struck = true
			_strike(one)
		_show(one)
		if one.time > one.delay + _FALL_TIME + _REST + _FADE:
			one.visual.queue_free()
			_drops.remove_at(n)


func _show(one: Drop) -> void:
	if one.visual == null:
		var look: ShaderMaterial = AegisLook.ghost(0.75)
		if one.is_plate:
			look = AegisLook.light()
		one.visual = SoulLook.show(one.shape, look)
		if one.is_huge:
			var thin: ShaderMaterial = one.visual.material_override
			thin.set_shader_parameter("body", 0.05)
			thin.set_shader_parameter("outline", 0.55)
			thin.set_shader_parameter("near_fade", Vector2(7.0, 15.0))
		add_child(one.visual)
	var fall: float = clampf((one.time - one.delay) / _FALL_TIME, 0.0, 1.0)
	var fade: float = 1.0 - clampf((one.time - one.delay - _FALL_TIME - _REST) / _FADE, 0.0, 1.0)
	var lift: float = one.height * (1.0 - fall * fall)
	if one.is_plate:
		lift += one.size * 0.46
		one.visual.set_instance_shader_parameter("strength", fade)
	else:
		(one.visual.material_override as ShaderMaterial).set_shader_parameter("single_strength", fade)
	var shape: Vector3 = _get_squash(one.time - one.delay - _FALL_TIME) * one.size
	if one.shape == AegisLook.hammer():
		shape *= _HAMMER_SIZE
	one.visual.global_transform = Transform3D(Basis(Vector3.UP, one.yaw) * Basis.from_scale(shape), one.place + Vector3.UP * lift)


## Drawn out while it falls, flat as it lands, then it settles.
func _get_squash(since_landing: float) -> Vector3:
	var flat: float = -0.3
	if since_landing > 0.0:
		flat = 0.28 * exp(-since_landing * 16.0) * cos(since_landing * 38.0)
	return Vector3(1.0 + flat * 0.5, 1.0 - flat, 1.0 + flat * 0.5)


func _strike(one: Drop) -> void:
	var is_big: bool = one.radius >= 2.5
	Hits.circle(self, one.place, one.radius, one.hit)
	if one.brands > 0.0:
		AegisBrand.put_near(self, one.place, one.brands)
	if one.breaks_walls > 0.0:
		Destruction.blast(get_tree(), one.place, one.breaks_walls, 30.0)
	AegisFx.ring(self, one.place, maxf(one.radius, one.brands))
	GroundMarks.crack(self, one.place, maxf(one.radius, 1.2), Schools.School.AEGIS)
	DustClouds.puff(self, one.place, 1.6 if is_big else 0.6)
	GameEvents.camera_shake_requested.emit(0.55 if is_big else 0.14)
	Sfx.play(&"judgement" if is_big else &"impact", -3.0 if is_big else -8.0)
	landed.emit(one)
