class_name AegisReflections
extends Node3D
## The reflections that step out of mirrors, eight at most. One is a copy of
## whoever struck, which charges and hits everything on its way. It can also be
## the blow itself: a shot, a cleave or a slam. It uses the hit it is given,
## never the enemy's own numbers.
##
##   var one: AegisReflections.Copy = AegisReflections.of(self).send(place, way, hit)
##   one.reach = 8.0
##   AegisReflections.get_worth(foe, horde)   1 normal, 3 heavy or elite, 6 boss
##
## `keepers` are asked when a charge ends: func(one) -> bool. True if the body
## does not fade, because the keeper takes it over.
##
## The signal `sent` tells of each one, and `touched` of everybody it hits. You
## may hit from a handler.

signal sent(one: Copy)
signal touched(one: Copy, foe: Foe)

const MOST: int = 8
const HEAVY_WORTH: float = 3.0
const BOSS_WORTH: float = 6.0
const _GROUP: String = "aegis_reflections"
const _SPEED: float = 13.0
const _SHOT_SPEED: float = 34.0
const _FADE: float = 0.25


class Copy:
	var place: Vector3
	var way: Vector3
	var hit: HitInfo
	var reach: float = 8.0
	var half_width: float = 0.75
	var size: float = 1.0
	var speed: float = _SPEED
	## How often it may still come out of another mirror.
	var passes: int = 3
	var struck: Dictionary = {}
	var flown: float = 0.0
	var visual: MeshInstance3D
	var is_shot: bool = false


## Mirrors of the Hall that stand now: [place, end tick].
var hall: Array[Array] = []
var keepers: Array[Callable] = []

var _copies: Array[Copy] = []


static func of(source: Node) -> AegisReflections:
	var all: AegisReflections = source.get_tree().get_first_node_in_group(_GROUP) as AegisReflections
	if all == null:
		all = AegisReflections.new()
		Level.of(source).add_child(all)
	return all


static func get_worth(foe: Foe, horde: HordeSim) -> float:
	if foe == null or not foe.is_alive():
		return 1.0
	if foe.get_boss() != null:
		return BOSS_WORTH
	return HEAVY_WORTH if horde.is_agent_heavy(foe.get_index()) else 1.0


## Null if eight are on their way already.
func send(place: Vector3, way: Vector3, hit: HitInfo, is_shot: bool = false) -> Copy:
	if _copies.size() >= MOST:
		return null
	var one: Copy = Copy.new()
	one.place = place
	one.way = way
	one.hit = hit
	one.is_shot = is_shot
	if is_shot:
		one.speed = _SHOT_SPEED
		one.half_width = 0.5
		one.visual = SoulLook.show(KiLook.arm(), AegisLook.ghost(0.6))
	else:
		one.visual = AegisLook.body(0.3)
	add_child(one.visual)
	_copies.append(one)
	sent.emit(one)
	return one


func get_copies() -> Array[Copy]:
	return _copies


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _physics_process(delta: float) -> void:
	var now: int = Engine.get_physics_frames()
	for n in range(hall.size() - 1, -1, -1):
		if now > int(hall[n][1]):
			hall.remove_at(n)
	for n in range(_copies.size() - 1, -1, -1):
		var one: Copy = _copies[n]
		_run(one, delta)
		if one.flown >= one.reach:
			if not _is_kept(one):
				_fade(one)
			_copies.remove_at(n)


func _run(one: Copy, delta: float) -> void:
	var from: Vector3 = one.place
	var horde: HordeSim = HordeSim.find(self)
	one.place = RiftSpots.on_floor(horde, from + one.way * one.speed * delta)
	one.flown += one.speed * delta
	for foe in LightningTargets.along(self, from, one.place, one.half_width * one.size, one.struck):
		foe.strike(one.hit, one.way)
		touched.emit(one, foe)
	_pass_mirror(one, from)
	if not horde.nav.is_walkable_at(one.place):
		one.flown = one.reach
	var look: ShaderMaterial = one.visual.material_override
	if one.is_shot:
		one.visual.global_transform = SoulLook.aim(one.place + Vector3.UP * 1.2 - one.way * 1.8, one.way, Vector3(1.0, 1.0, 2.2))
		return
	look.set_shader_parameter("single_walk", one.flown * 2.6)
	look.set_shader_parameter("leg_swing", 0.9)
	var lean: Transform3D = SoulLook.aim(one.place, one.way, Vector3.ONE * one.size)
	lean.basis = lean.basis * Basis(Vector3.RIGHT, -0.28)
	one.visual.global_transform = lean


## One that runs into a mirror of the Hall comes out of another, toward the
## middle of them all.
func _pass_mirror(one: Copy, from: Vector3) -> void:
	if hall.size() < 2 or one.passes <= 0 or one.flown < 1.0:
		return
	for n in hall.size():
		if Hits.distance_to_line(hall[n][0], from, one.place) > 1.0:
			continue
		var other: int = (n + 1 + randi() % (hall.size() - 1)) % hall.size()
		var middle: Vector3 = Vector3.ZERO
		for mirror in hall:
			middle += mirror[0] / hall.size()
		one.passes -= 1
		one.flown = 0.0
		one.struck.clear()
		one.place = hall[other][0]
		one.way = RiftSpots.flat(middle - one.place).normalized().rotated(Vector3.UP, randf_range(-0.35, 0.35))
		one.place += one.way * 1.1
		AegisFx.streak(self, hall[n][0], hall[other][0])
		Sfx.play(&"dash", -12.0)
		return


func _is_kept(one: Copy) -> bool:
	for keeper in keepers:
		if keeper.call(one):
			return true
	return false


func _fade(one: Copy) -> void:
	var visual: MeshInstance3D = one.visual
	var tween: Tween = create_tween()
	tween.tween_property(visual.material_override, "shader_parameter/single_strength", 0.0, _FADE)
	tween.tween_callback(visual.queue_free)
