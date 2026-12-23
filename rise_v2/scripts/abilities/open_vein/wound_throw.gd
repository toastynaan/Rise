class_name WoundThrow
extends Node3D
## One Exit Wound. A red tear opens before the player and swallows the
## light enemies it was given. They are thrown out of the most wounded enemy
## in view, one after another, and each body hurts it. A boss can be the way
## out, but the bodies leave it its last health. With no way out they drop
## where `drop` is.
##
## With `stays` the tear stands for a while. Normal enemies that run into it
## are thrown out as well (Both Ends Open).
##
## Made by the skill: set the values, add it where the tear opens. Whoever is
## inside when it ends is let out.

const _DRAG_TIME: float = 0.24
const _FIRST_OUT: float = 0.42
const _OUT_EVERY: int = 2
## Bodies that hurt the enemy they come out of in one blow, or it would do
## nothing but flash.
const _BLOW: int = 4
const _LOW: float = 6.0
const _HIGH: float = 10.5
const _LIFT: float = 5.5
const _TOUCH: float = 1.1
const _MOST_LATER: int = 15
const _TEAR_SIZE: float = 1.35
const _SHUT_TIME: float = 0.25

## Serials of those it swallows.
var serials: Array[int] = []
var exit: Prey
var drop: Vector3
## Each body deals this to the enemy it comes out of.
var body_hit: HitInfo
## Damage of a body's landing, on itself and those beneath.
var landing: float = 0.0
var stays: float = 0.0

## Counted for tests.
var thrown_count: int = 0

var _horde: HordeSim
var _store: RiftStore
var _age: float = 0.0
var _tick: int = 0
var _later_left: int = _MOST_LATER
var _shut: float = -1.0
## Bodies whose blow has not landed yet.
var _owed: int = 0
var _near: MeshInstance3D
var _far: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_store = RiftStore.new(_horde)
	_near = VeinTears.make()
	_far = VeinTears.make()
	add_child(_near)
	add_child(_far)
	_near.position.y = 1.35
	var n: int = 0
	for serial in serials:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.status.rift.fold(index, global_position + RiftSpots.slot(n, 0.12), 0.3)
			n += 1
	Sfx.play(&"well", -2.0)
	_place_tears()


func _exit_tree() -> void:
	_store.let_out(_get_way_out())


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	if _shut >= 0.0:
		_shut += delta
		if _shut >= _SHUT_TIME:
			queue_free()
		return
	if _age < _DRAG_TIME:
		return
	if not serials.is_empty():
		_swallow()
	if _age < _FIRST_OUT:
		return
	if _store.get_count() > 0:
		if _tick % _OUT_EVERY == 0:
			_throw_one()
		return
	if _age - _FIRST_OUT < stays and _later_left > 0:
		_take_touching()
	else:
		_shut = 0.0


func _process(_delta: float) -> void:
	_place_tears()


func _swallow() -> void:
	for serial in serials:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_store.take(index)
	serials.clear()
	BloodFx.burst(self, global_position, 2.2)
	VoidFx.implode(self, global_position, 3.0, false)
	GameEvents.camera_shake_requested.emit(0.25)


## Both Ends Open: whoever runs into the tear.
func _take_touching() -> void:
	for index in _horde.query_circle(global_position, _TOUCH):
		if _later_left <= 0:
			return
		if exit != null and _horde.agents.serials[index] == exit.key:
			continue
		if _store.take(index):
			_later_left -= 1
			BloodFx.ring(self, global_position, 1.2)


func _throw_one() -> void:
	var out: Vector3 = _get_way_out()
	var came: Array[int] = _store.spill(out, 1)
	if came.is_empty():
		return
	var index: int = _horde.agents.find(came[0])
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, thrown_count * 2.4)
	thrown_count += 1
	_horde.bodies.toss(index, way * randf_range(_LOW, _HIGH) + Vector3.UP * _LIFT, landing, body_hit.source)
	_horde.agents.positions[index].y += 1.1
	_horde.agents.previous_positions[index] = _horde.agents.positions[index]
	_owed += 1
	if exit == null or not exit.is_alive():
		return
	if _owed >= _BLOW or _store.get_count() == 0:
		exit.strike(_spare_boss(PortalShots.copy_hit(body_hit, _owed)), -way)
		_owed = 0
		BloodFx.spray(self, _far.global_position, way + Vector3.UP * 0.5, 1.6)
		SpilledBlood.of(self).spill(out, 1.2)
		Sfx.play(&"impact", -7.0)


## A boss keeps its last health.
func _spare_boss(hit: HitInfo) -> HitInfo:
	var boss: BigEnemy = instance_from_id(-exit.key) as BigEnemy if exit.is_boss() else null
	if boss == null:
		return hit
	var most: float = (boss.health.get_current_health() - 1.0) / boss.status.get_damage_scale()
	if hit.damage <= most:
		return hit
	var weak: HitInfo = PortalShots.copy_hit(hit, 1.0)
	weak.damage = maxf(most, 0.0)
	# Another wound could burst it.
	weak.wounds = 0
	return weak


func _get_way_out() -> Vector3:
	return exit.get_place() if exit != null else drop


func _place_tears() -> void:
	var open: float = clampf(_age / 0.12, 0.0, 1.0)
	if _shut >= 0.0:
		open = 1.0 - clampf(_shut / _SHUT_TIME, 0.0, 1.0)
	var size: float = exit.get_size() if exit != null else 1.0
	_far.global_position = _get_way_out() + Vector3.UP * (1.15 * size if exit != null else 1.9)
	for tear: MeshInstance3D in [_near, _far]:
		VeinTears.face(tear)
		VoidLook.set_value(tear, &"open", open)
	_near.scale = Vector3(0.7, 1.0, 1.0) * _TEAR_SIZE
	_far.scale = Vector3(0.7, 1.0, 1.0) * _TEAR_SIZE * sqrt(size)
