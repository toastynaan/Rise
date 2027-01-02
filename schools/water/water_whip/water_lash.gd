class_name WaterLash
extends Node3D
## One lash of the Water Whip. It swings out in a wide bow from one side, cracks on its
## enemy and runs on into those next to it. Or it goes once around the player.
##
## Made in code by water_whip.gd: set the values below and add it to the level. It
## stays at the player while it swings.

const _POINTS: int = 26
const _SECONDS: float = 0.3
const _TURN_SECONDS: float = 0.42
## The moment of the lash at which its end is on the enemy.
const _CRACKS_AT: float = 0.52
const _HAND: float = 1.2
const _CHEST: float = 1.0
const _HALF_WIDTH: float = 0.12
## How far the bow swings out to the side, as a share of the way.
const _BOW: float = 0.75
## It runs on to enemies this close to the one it cracked on.
const _NEXT_REACH: float = 2.6
const _TURN_WIDTH: float = 0.7

var player: PlayerController
var foe: Foe
var hit: HitInfo
var reach: float = 5.5
## 1 from the right, -1 from the left.
var side: float = 1.0
var delay: float = 0.0
## How many enemies it hits.
var most: int = 1
var is_full_turn: bool = false
## Dark Water: nearly black, and whoever survives is Frozen for `freeze_time`.
var is_dark: bool = false
var freeze_time: float = 0.0

var _age: float = 0.0
var _aim: Vector3
var _has_cracked: bool = false
var _rope: BloodStrand
var _tip_before: Vector3
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


func _ready() -> void:
	_horde = HordeSim.find(self)
	_age = -delay
	_aim = foe.get_position()
	_rope = WaterRope.make(_HALF_WIDTH * clampf(reach / 5.5, 0.85, 1.5), is_dark)
	add_child(_rope)
	_tip_before = _get_point(1.0, 0.0)


func _get_seconds() -> float:
	return _TURN_SECONDS if is_full_turn else _SECONDS


func _process(_delta: float) -> void:
	if _age < 0.0:
		return
	var share: float = (_age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second) / _get_seconds()
	var points: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for n in _POINTS:
		var along: float = float(n) / (_POINTS - 1)
		points.append(_get_point(along, share))
		# Thin at the hand, thick in the middle, a point at its end.
		widths.append(lerpf(0.55, 1.15, sin(along * PI)) * minf((1.0 - along) * 5.0, 1.0))
	_rope.show_path(points, widths)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < 0.0:
		return
	var share: float = _age / _get_seconds()
	var tip: Vector3 = _get_point(1.0, minf(share, 1.0))
	_shed(tip, delta)
	_tip_before = tip
	if is_full_turn:
		_sweep(minf(share, 1.0))
	elif share >= _CRACKS_AT and not _has_cracked:
		_has_cracked = true
		_crack()
	if share >= 1.0:
		_rope.let_go(0.16)
		queue_free()


## A place on the whip: 0 is the hand, 1 its end. `share` is how far the lash is.
func _get_point(along: float, share: float) -> Vector3:
	var hand: Vector3 = player.global_position + Vector3.UP * _HAND
	if is_full_turn:
		return _get_turn_point(hand, along, share)
	if foe.is_alive() and not _has_cracked:
		_aim = foe.get_position()
	var goal: Vector3 = _aim + Vector3.UP * _CHEST
	var gap: Vector3 = (goal - hand).limit_length(reach + 1.0)
	var across: Vector3 = gap.slide(Vector3.UP).normalized().cross(Vector3.UP) * side
	# Its end is late: it comes around from the side and then shoots straight.
	var out: float = smoothstep(0.0, _CRACKS_AT, share + (1.0 - along) * 0.12)
	var swing: float = 1.0 - smoothstep(0.1, _CRACKS_AT, share)
	var back: float = smoothstep(_CRACKS_AT, 1.1, share)
	var wave: float = sin(along * 9.0 - share * 15.0) * 0.22 * sin(along * PI)
	var place: Vector3 = hand + gap * along * (0.25 + 0.75 * out) * (1.0 - 0.3 * back)
	place += across * gap.length() * _BOW * swing * along * along
	place -= across * gap.length() * 0.35 * back * along * along
	return place + across * wave + Vector3.UP * (sin(along * PI) * 0.45 + wave)


func _get_turn_point(hand: Vector3, along: float, share: float) -> Vector3:
	var start: float = (foe.get_position() - player.global_position).signed_angle_to(Vector3.FORWARD, Vector3.DOWN)
	var turned: float = clampf(share * 1.18 - along * 0.18, 0.0, 1.0) * TAU * side
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, start + turned)
	var out: float = reach * along * smoothstep(0.0, 0.2, share + 0.05)
	return hand + way * out + Vector3.DOWN * 0.35 * along + Vector3.UP * sin(along * 8.0 - share * 20.0) * 0.16 * along


func _sweep(share: float) -> void:
	var near: Vector3 = _get_point(0.1, share)
	var far: Vector3 = _get_point(1.0, share)
	var middle: Vector3 = _get_point(0.55, share)
	var push: Vector3 = (far - player.global_position).slide(Vector3.UP).normalized()
	var before: Dictionary = _cuts.get_cut()
	_cuts.strip(self, near, middle, _TURN_WIDTH, hit, push, most)
	_cuts.strip(self, middle, far, _TURN_WIDTH, hit, push, most)
	if is_dark:
		for key: int in _cuts.get_cut():
			if not before.has(key):
				_freeze_key(key)


## It hits its enemy, and then those that stand nearest to it.
func _crack() -> void:
	var place: Vector3 = foe.get_position()
	var out: Vector3 = (place - player.global_position).slide(Vector3.UP).normalized()
	var push: Vector3 = (out - out.cross(Vector3.UP) * side * 0.9).normalized()
	for struck in _find_row(place):
		struck.strike(hit, push)
		if is_dark:
			_freeze_key(struck.get_key())
		WaterFx.hit(self, struck.get_position() + Vector3.UP * _CHEST, push, 0.9, is_dark)
	Sfx.play(&"water_hit", -7.0)


func _find_row(place: Vector3) -> Array[Foe]:
	var row: Array[Foe] = [foe]
	if most <= 1:
		return row
	var near: Array[int] = []
	near.assign(_horde.query_circle(place, _NEXT_REACH * sqrt(maxf(most * 0.4, 1.0))))
	near.sort_custom(func(a: int, b: int) -> bool:
		return _horde.agents.positions[a].distance_squared_to(place) < _horde.agents.positions[b].distance_squared_to(place))
	for index in near:
		if row.size() < most and _horde.agents.serials[index] != foe.get_key():
			row.append(Foe.from_swarm(_horde, index))
	return row


## The freeze comes after the blow, so whom the whip kills is not ice yet and stays in
## one piece.
func _freeze_key(key: int) -> void:
	if key >= 0:
		var index: int = _horde.agents.find(key)
		if index != -1 and _horde.status.ice.freeze(index, freeze_time):
			FrostFx.chips(self, _horde.agents.positions[index] + Vector3.UP)
		return
	for boss in Hits.get_big_enemies(self):
		if -boss.get_instance_id() == key:
			_horde.status.ice.freeze_boss(boss, freeze_time)


func _shed(tip: Vector3, delta: float) -> void:
	var pace: Vector3 = ((tip - _tip_before) / delta).limit_length(20.0)
	for n in 2:
		WaterFx.spray(self, _get_point(randf_range(0.4, 1.0), clampf(_age / _get_seconds(), 0.0, 1.0)), pace * 0.3 + Vector3.UP * randf_range(0.0, 2.5), 1.0, is_dark)
