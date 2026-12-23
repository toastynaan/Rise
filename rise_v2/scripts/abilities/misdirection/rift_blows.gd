class_name RiftBlows
extends Node3D
## Blows that go into a small rift and come out beside somebody else. The rift
## is too small for anything else and is no portal.
##
##   var blows: RiftBlows = RiftBlows.of(self)
##   blows.land(foe, from, hit)          `from` is where it was struck
##   blows.land(foe, from, hit, 0.2)     the same, a little later
##   one.most = 40.0                     it never takes more health than this
##
## The rifts open all around the target, one after another. More blows than
## there are rifts still land, unseen. The signal `landed` tells of each one,
## and you may hit from it.

signal landed(one: Blow)

const _GROUP: String = "rift_blows"
const _VIEWS: int = 18
const _MOST: int = 90
## Seconds from the rift to the fist on the body.
const _OUT: float = 0.1
const _STAY: float = 0.1
const _SHUT: float = 0.14
const _GAP: float = 1.15
const _TURN: float = 2.39996
const _RIFT: Vector3 = Vector3(0.62, 0.78, 1.0)
const _FIST: float = 2.2


class Blow:
	var foe: Foe
	var from: Vector3
	var hit: HitInfo
	var delay: float = 0.0
	var most: float = INF
	var time: float = 0.0
	var has_struck: bool = false
	## The way the fist flies, and where its rift opens.
	var way: Vector3
	var rift: Vector3
	var view: int = -1


## Counted for tests.
var landed_count: int = 0

var _all: Array[Blow] = []
var _turn: int = 0
var _rifts: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _fists: Array[MeshInstance3D] = []
var _free: Array[int] = []


static func of(source: Node) -> RiftBlows:
	var blows: RiftBlows = source.get_tree().get_first_node_in_group(_GROUP) as RiftBlows
	if blows == null:
		blows = RiftBlows.new()
		Level.of(source).add_child(blows)
	return blows


## Null if far too many are on their way.
func land(foe: Foe, from: Vector3, hit: HitInfo, delay: float = 0.0) -> Blow:
	if _all.size() >= _MOST or not foe.is_alive():
		return null
	var one: Blow = Blow.new()
	one.foe = foe
	one.from = from
	one.hit = hit
	one.delay = delay
	_turn += 1
	one.way = Vector3.FORWARD.rotated(Vector3.UP, _turn * _TURN)
	_all.append(one)
	return one


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _VIEWS:
		var rift: MeshInstance3D = VoidLook.make_mouth(true)
		VoidLook.set_value(rift, &"darkness", 0.9)
		var look: ShaderMaterial = AegisLook.ghost(0.5)
		_rifts.append(rift)
		_arms.append(SoulLook.show(KiLook.arm(), look))
		_fists.append(SoulLook.show(KiLook.fist(), look))
		_free.append(n)
		for visual: MeshInstance3D in [_rifts[n], _arms[n], _fists[n]]:
			visual.hide()
			add_child(visual)


func _physics_process(delta: float) -> void:
	for n in range(_all.size() - 1, -1, -1):
		var one: Blow = _all[n]
		if one.delay > 0.0:
			one.delay -= delta
			continue
		if one.time == 0.0:
			_open(one)
		one.time += delta
		if not one.has_struck and one.time >= _OUT:
			one.has_struck = true
			_strike(one)
		_show(one)
		if one.time >= _OUT + _STAY + _SHUT:
			_close(one)
			_all.remove_at(n)


func _open(one: Blow) -> void:
	VoidFx.mark(self, one.from + Vector3.UP * 1.1)
	if not _free.is_empty():
		one.view = _free.pop_back()
		for visual: MeshInstance3D in [_rifts[one.view], _arms[one.view], _fists[one.view]]:
			visual.show()


func _close(one: Blow) -> void:
	if one.view == -1:
		return
	for visual: MeshInstance3D in [_rifts[one.view], _arms[one.view], _fists[one.view]]:
		visual.hide()
	_free.append(one.view)
	one.view = -1


func _strike(one: Blow) -> void:
	if not one.foe.is_alive():
		return
	var boss: BigEnemy = one.foe.get_boss()
	var hit: HitInfo = one.hit
	if boss != null and is_finite(one.most):
		var full: float = hit.damage
		hit.damage = minf(full, one.most / boss.status.get_damage_scale())
		one.foe.strike(hit, one.way)
		hit.damage = full
	else:
		one.foe.strike(hit, one.way)
	landed_count += 1
	Sfx.play(&"impact", -12.0)
	landed.emit(one)


func _show(one: Blow) -> void:
	if one.view == -1:
		return
	var size: float = 1.0
	var gap: float = _GAP
	if one.foe.get_boss() != null:
		size = one.foe.get_boss().body_scale
		gap += one.foe.get_boss().radius
	var chest: Vector3 = one.foe.get_position() + Vector3.UP * (0.95 + 0.25 * sin(one.way.x * 9.0)) * size
	one.rift = chest - one.way * gap
	var shut: float = clampf((one.time - _OUT - _STAY) / _SHUT, 0.0, 1.0)
	var open: float = clampf(one.time / 0.05, 0.0, 1.0) * (1.0 - shut)
	var rift: MeshInstance3D = _rifts[one.view]
	rift.global_transform = SoulLook.aim(one.rift, one.way, _RIFT)
	VoidLook.set_value(rift, &"open", open)
	var length: float = maxf((gap - 0.25) * clampf(one.time / _OUT, 0.0, 1.0), 0.05)
	_arms[one.view].global_transform = SoulLook.aim(one.rift, one.way, Vector3(1.4, 1.4, length))
	_fists[one.view].global_transform = SoulLook.aim(one.rift + one.way * length, one.way, Vector3.ONE * _FIST)
	(_fists[one.view].material_override as ShaderMaterial).set_shader_parameter("single_strength", 1.0 - shut)
