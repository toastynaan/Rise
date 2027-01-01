class_name FlameWaveFront
extends Node3D
## One Flame Wave on its way: a line of fire that erupts out of the ground,
## step by step, wider and taller the further it gets. It burns each enemy once
## and pushes it along.
##
## The flames stay where they erupted and burn out behind it. Nothing of it
## slides over the floor. Made in code by flame_wave.gd: set the values, then
## call roll().

## Meters between two rows of flames, and between two flames of a row.
const _ROW_GAP: float = 0.6
const _FLAME_GAP: float = 0.55
## How wide and tall it starts, as a share of its whole size.
const _STARTS_AT: float = 0.35
## The sides of a row hang back by this much of its half width.
const _BEND: float = 0.45
const _HEIGHT: float = 1.35
const _ROW_TIME: float = 0.5
const _DEPTH: float = 0.6
const _MARK_GAP: float = 1.6
## Wildfront: how much wider each burned enemy makes it, and the most.
const _WIDENS: float = 0.1
const _WIDEST: float = 1.8
## The rows of its last moment stand taller.
const _BREAK_HEIGHT: float = 1.3

var hit: HitInfo
var speed: float = 13.0
var length: float = 8.0
var half_width: float = 1.5
## Wildfront: every enemy it burns makes it wider.
var widens: bool = false
## Hot Ground: seconds its way keeps burning, and what that does.
var ground_time: float = 0.0
var ground_hit: HitInfo
## Called once with the place where it ends.
var on_end: Callable

var _way: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
var _next_row_at: float = 0.0
var _next_mark_at: float = 0.8
var _grown: float = 1.0
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


func roll(source: Node, from: Vector3, way: Vector3) -> void:
	_way = way
	Level.of(source).add_child(self)
	_horde = HordeSim.find(self)
	global_position = from


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _physics_process(delta: float) -> void:
	var from: Vector3 = global_position
	_travelled = minf(_travelled + speed * delta, length)
	var place: Vector3 = from + _way * speed * delta
	if _horde != null:
		if not _horde.nav.is_walkable_at(place):
			_break()
			return
		place.y = _horde.nav.height_at(place)
	global_position = place
	_burn(from, place)
	while _next_row_at <= _travelled:
		_next_row_at += _ROW_GAP
		_erupt(1.0, _ROW_TIME)
	if _travelled >= _next_mark_at:
		_next_mark_at += _MARK_GAP
		_mark()
	if _travelled >= length:
		_break()


func _process(_delta: float) -> void:
	FireLights.offer(self, global_position + Vector3.UP * 0.5, 1.6)


func _get_half_width() -> float:
	return half_width * _grown * lerpf(_STARTS_AT, 1.0, smoothstep(0.0, 0.75, _travelled / length))


## The front is a strip across its way.
func _burn(from: Vector3, to: Vector3) -> void:
	var side: Vector3 = _way.cross(Vector3.UP) * _get_half_width()
	var middle: Vector3 = (from + to) * 0.5
	var burned: int = _cuts.strip(self, middle - side, middle + side, _DEPTH, hit, _way)
	if widens and burned > 0:
		_grown = minf(_grown + _WIDENS * burned, _WIDEST)


## One row of flames comes out of the ground.
func _erupt(height: float, seconds: float) -> void:
	var batch: FlameBatch = FlameBatch.of(self)
	var shed: FireShed = FireShed.of(self)
	var wide: float = _get_half_width()
	var side: Vector3 = _way.cross(Vector3.UP)
	var tall: float = _HEIGHT * height * lerpf(0.55, 1.0, _travelled / length) * clampf(0.7 + half_width * 0.2, 0.8, 1.7)
	var count: int = maxi(ceili(wide * 2.0 / _FLAME_GAP), 2)
	for n in count:
		var across: float = lerpf(-1.0, 1.0, (n + randf_range(0.15, 0.85)) / count)
		var foot: Vector3 = global_position + side * across * wide - _way * (across * across * _BEND * wide + randf_range(-0.2, 0.2))
		if _horde != null:
			if not _horde.nav.is_walkable_at(foot):
				continue
			foot.y = _horde.nav.height_at(foot)
		var own_height: float = tall * randf_range(0.7, 1.25) * (1.0 - 0.4 * across * across)
		batch.add(foot, randf_range(0.4, 0.6), own_height, _way * randf_range(0.2, 0.5), seconds, randf() * 0.03)
		for spark in 2:
			shed.flecks.add(foot + Vector3.UP * own_height * 0.6, _way * speed * randf_range(0.5, 1.2) + Vector3.UP * randf_range(1.0, 5.0), randf_range(0.04, 0.085), 0.0, foot.y)
		if n % 4 == 1:
			shed.ropes.add(foot + Vector3.UP * 0.4, _way * speed * randf_range(0.6, 1.1) + Vector3.UP * randf_range(2.0, 6.0) + side * across * 3.0, randf_range(0.04, 0.075), 0.0, foot.y)


## It leaves a strip of black ground, which Hot Ground keeps alight.
func _mark() -> void:
	var wide: float = _get_half_width()
	var back: Vector3 = _way * _MARK_GAP
	BurntGround.burn_line(self, global_position - back, global_position, wide * 0.9, 0.35)
	if ground_time > 0.0 and ground_hit != null:
		FirePatches.light(self, global_position, wide * 0.8, ground_time, ground_hit, FirePatch.Look.ROUND)


## It breaks over whoever stands at its end.
func _break() -> void:
	set_physics_process(false)
	_erupt(_BREAK_HEIGHT, _ROW_TIME * 1.3)
	if on_end.is_valid():
		on_end.call(global_position)
	queue_free()
