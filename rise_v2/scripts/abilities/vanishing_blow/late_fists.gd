class_name LateFists
extends Node3D
## The fist that a heavy blow leaves in the air on a heavy enemy or a boss.
## Two seconds later the same blow lands again, if the enemy has not moved
## more than two meters. Made by VanishingBlowRule.
##
##   fists.leave(foe, way, damage)

const WAIT: float = 2.0
const MOST_MOVED: float = 2.0
const _MOST: int = 12
const _SIZE: float = 2.0
const _HEIGHT: float = 1.3


class Late:
	var foe: Foe
	var place: Vector3
	var way: Vector3
	var damage: float
	var left: float = WAIT
	var look: MeshInstance3D


var ki: KiRules
## Counted for tests.
var landed_count: int = 0

var _all: Array[Late] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func get_count() -> int:
	return _all.size()


## `damage` is a finished number.
func leave(foe: Foe, way: Vector3, damage: float) -> void:
	if _all.size() >= _MOST or not foe.is_alive():
		return
	var late: Late = Late.new()
	late.foe = foe
	late.place = foe.get_position()
	late.way = way
	late.damage = damage
	var material: ShaderMaterial = KiLook.ghost(0.25)
	material.set_shader_parameter("deep", Color(0.3, 0.12, 0.62))
	material.set_shader_parameter("pale", Color(0.82, 0.6, 1.0))
	late.look = SoulLook.show(KiLook.fist(), material)
	add_child(late.look)
	late.look.global_transform = SoulLook.aim(_get_fist_place(late), way, Vector3.ONE * _SIZE)
	_all.append(late)


func _physics_process(delta: float) -> void:
	for n in range(_all.size() - 1, -1, -1):
		var late: Late = _all[n]
		late.left -= delta
		if late.left > 0.0 and late.foe.is_alive():
			continue
		_all.remove_at(n)
		if late.foe.is_alive() and RiftSpots.flat_distance(late.foe.get_position(), late.place) <= MOST_MOVED:
			_land(late)
		late.look.queue_free()


func _land(late: Late) -> void:
	landed_count += 1
	var hit: HitInfo = ki.make_hit(VanishingBlowRule.SOURCE, 0.0, 4.0)
	hit.damage = late.damage
	hit.is_secondary = true
	var from: Vector3 = _get_fist_place(late)
	KiFx.punch(self, from, late.foe.get_position() + Vector3.UP * _HEIGHT, _SIZE, true)
	late.foe.strike(hit, late.way)
	Sfx.play(&"impact", -8.0)


func _get_fist_place(late: Late) -> Vector3:
	var edge: float = late.foe.get_boss().radius if late.foe.get_boss() != null else 0.6
	return late.place - late.way * (edge + 0.5) + Vector3.UP * _HEIGHT
