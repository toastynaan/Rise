class_name BanishedRing
extends Node3D
## One Banishing Thunder. It holds the enemies that vanished. Then they stand
## in a wide ring around this node, and a bolt runs to each from where the
## crowd stood. Nobody is struck by more than three bolts of one fan.
##
## It can also
##   close   the ring folds in on its middle and a great bolt strikes the
##           heap (The Ring Closes)
##   turn    the bolts stay as a wheel of lightning (StormWheel)
##
## Made by the skill: set the values, add it where the ring will be.

const _MOST_EACH: int = 3
const _CLOSE_AFTER: float = 1.5
const _HEAP_TIME: float = 0.45
const _HEAP_REACH: float = 2.6
const _BIG: float = 2.0

var store: RiftStore
## Where the crowd stood.
var from: Vector3
var radius: float = 6.0
var wait: float = 1.0
var hit: HitInfo
## The great bolt at the end. Null if the ring stays open.
var close_hit: HitInfo
## What the wheel deals. Null for no wheel.
var wheel_hit: HitInfo

## Serials of those in the ring.
var serials: Array[int] = []

var _age: float = 0.0
var _total: int = 0
var _has_opened: bool = false
var _look: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_total = store.get_count()
	_look = VoidLook.make_floor(0.35, 1.8)
	_look.position.y = 0.1
	add_child(_look)
	FloorCharges.of(self).mark(global_position, radius if _total > 0 else 1.8, wait)


func _exit_tree() -> void:
	store.let_out(global_position)


func _process(_delta: float) -> void:
	var grown: float = clampf(_age / wait, 0.0, 1.0)
	_look.scale = Vector3(radius, 1.0, radius) * maxf(grown, 0.02)
	VoidLook.set_value(_look, &"fade", 0.7 * (grown if not _has_opened else clampf(1.0 - (_age - wait) / 0.5, 0.0, 1.0)))


func _physics_process(delta: float) -> void:
	_age += delta
	if not _has_opened:
		if _age >= wait:
			_has_opened = true
			_open()
	elif close_hit == null or serials.is_empty():
		if _age >= wait + 0.5:
			queue_free()
	elif _age >= wait + _CLOSE_AFTER:
		_close()
		queue_free()


func _open() -> void:
	var rule: DimensionalStormRule = DimensionalStormRule.find(self)
	if _total == 0:
		if rule != null:
			rule.strike_line(from, global_position, hit)
		LightningFx.strike(self, global_position, 1.8)
		Hits.circle(self, global_position, 1.8, hit)
		Sfx.play(&"bolt", -3.0)
		return
	var counts: Dictionary = {}
	for n in _total:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _total)
		var came: Array[int] = store.spill(global_position + way * radius, 1)
		if came.is_empty():
			break
		serials.append(came[0])
	# Whoever finds no room now comes out in the middle.
	store.let_out(global_position)
	var horde: HordeSim = HordeSim.find(self)
	var skip: Dictionary = {}
	for serial in serials:
		skip[serial] = true
	for serial in serials:
		if rule != null:
			rule.spare(serial)
			rule.strike_line(from, horde.agents.positions[horde.agents.find(serial)], hit, skip, counts, _MOST_EACH)
	if wheel_hit != null:
		StormWheel.turn(self, global_position, radius, wheel_hit)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast", -4.0)


## The survivors are folded into one heap.
func _close() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var left: PackedInt32Array = PackedInt32Array()
	for serial in serials:
		var index: int = horde.agents.find(serial)
		if index != -1:
			left.append(index)
	horde.status.rift.pack(left, global_position, _HEAP_TIME)
	VoidFx.implode(self, global_position, radius)
	ThunderLater.book(self, global_position, _HEAP_TIME, _HEAP_REACH, close_hit, true, _BIG)
	Sfx.play(&"well", -3.0)
