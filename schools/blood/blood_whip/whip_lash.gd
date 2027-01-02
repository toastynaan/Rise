class_name WhipLash
extends Node3D
## One lash of the Blood Whip: a long strand that sweeps from one side to the other.
## Its end lags behind and then cracks over, and hits hardest there.
##
## Made in code by blood_whip.gd: set the values below and add it to the player's
## level. It stays at the player while it sweeps.

const _POINTS: int = 22
const _HAND: float = 1.15
const _HALF_WIDTH: float = 0.095
const _HIT_WIDTH: float = 0.65
## The end of the whip starts this much of the lash later than the hand.
const _LAG: float = 0.42
const _TIP_FROM: float = 0.72
const _PULL_SPEED: float = 9.0
const _SHED_PER_TICK: int = 2

var player: PlayerController
var hit: HitInfo
var tip_hit: HitInfo
var reach: float = 5.0
var facing: Vector3 = Vector3.FORWARD
## How far it swings to each side, in radians. 0 to PI.
var swing: float = 1.35
## 1 from left to right, -1 the other way.
var side: float = 1.0
var seconds: float = 0.3
var delay: float = 0.0
## Hooked Lash: it pulls those it hits toward the player.
var pulls: bool = false
var spills: bool = false

var _age: float = 0.0
var _strand: BloodStrand
var _cuts: CutOnce = CutOnce.new()
var _tip_cuts: CutOnce = CutOnce.new()
var _tip_before: Vector3
var _has_cracked: bool = false
var _horde: HordeSim


func _ready() -> void:
	_horde = HordeSim.find(self)
	_age = -delay
	_strand = BloodStrand.make(_HALF_WIDTH * clampf(reach / 5.0, 0.8, 1.5), 0, 9.0)
	add_child(_strand)
	_tip_before = _get_point(1.0, 0.0)


func _process(_delta: float) -> void:
	if _age < 0.0:
		return
	var share: float = (_age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second) / seconds
	var points: PackedVector3Array = PackedVector3Array()
	for n in _POINTS:
		points.append(_get_point(float(n) / (_POINTS - 1), share))
	_strand.show_path(points)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < 0.0:
		return
	var share: float = _age / seconds
	if share >= 1.0:
		_strand.let_go(0.16)
		queue_free()
		return
	# The whip in three straight pieces, the last one is its end.
	var near: Vector3 = _get_point(0.1, share)
	var middle: Vector3 = _get_point(0.4, share)
	var far: Vector3 = _get_point(_TIP_FROM, share)
	var tip: Vector3 = _get_point(1.0, share)
	_tip_cuts.strip(self, far, tip, _HIT_WIDTH, tip_hit, _get_push(tip))
	for key: int in _tip_cuts.get_cut():
		_cuts.spare(key)
	_cuts.strip(self, near, middle, _HIT_WIDTH, hit, _get_push(middle))
	_cuts.strip(self, middle, far, _HIT_WIDTH, hit, _get_push(far))
	if pulls:
		_pull()
	_shed(tip, delta)
	if share > 0.62 and not _has_cracked:
		_has_cracked = true
		_crack(tip)
	_tip_before = tip


## A place on the whip: 0 is the hand, 1 its end. `share` is how far the lash is.
func _get_point(along: float, share: float) -> Vector3:
	var own: float = clampf((share - along * _LAG) / (1.0 - _LAG), 0.0, 1.0)
	own = own * own * (3.0 - 2.0 * own)
	var angle: float = lerpf(-swing, swing, own) * side
	# It unrolls as it swings, and comes in again at the end.
	var out: float = reach * along * (0.55 + 0.45 * sin(clampf(share * 1.25, 0.0, 1.0) * PI * 0.5))
	var wave: float = sin(along * 7.0 - share * 14.0) * 0.28 * along * (1.0 - share * 0.5)
	var place: Vector3 = player.global_position + facing.rotated(Vector3.UP, -angle) * out
	var ground: float = _horde.nav.height_at(place) if _horde.nav.is_walkable_at(place) else player.global_position.y
	place.y = lerpf(player.global_position.y + _HAND, maxf(ground, player.global_position.y - 2.0) + 0.75, along) + wave
	return place


func _get_push(place: Vector3) -> Vector3:
	var out: Vector3 = (place - player.global_position).slide(Vector3.UP).normalized()
	return -out if pulls else out


func _pull() -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(player.global_position, reach + 1.0):
		if not _cuts.was_cut(agents.serials[index]):
			continue
		var gap: Vector3 = (player.global_position - agents.positions[index]).slide(Vector3.UP)
		var pace: float = _PULL_SPEED * _horde.enemy_types[agents.type_ids[index]].knockback_scale * clampf(gap.length() / 2.2 - 0.6, 0.0, 1.0)
		agents.knock_x[index] = gap.normalized().x * pace
		agents.knock_z[index] = gap.normalized().z * pace


## Drops fly off its end the way it swings.
func _shed(tip: Vector3, delta: float) -> void:
	var shed: BloodShed = BloodShed.of(self)
	var pace: Vector3 = (tip - _tip_before) / delta
	for n in _SHED_PER_TICK:
		var place: Vector3 = _get_point(randf_range(0.5, 1.0), _age / seconds)
		if randf() < 0.5:
			shed.strings.add(place, pace * 0.3 + Vector3.UP * randf_range(0.0, 3.0), randf_range(0.02, 0.045))
		else:
			shed.drops.add(place, pace * 0.3 + Vector3.UP * randf_range(0.0, 3.0), randf_range(0.02, 0.05))
	if spills and _horde.nav.is_walkable_at(tip):
		SpilledBlood.of(self).spill(Vector3(tip.x, _horde.nav.height_at(tip), tip.z), 0.0)


func _crack(tip: Vector3) -> void:
	ImpactFx.pop(self, tip, Schools.School.BLOOD, 0.8)
	BloodSplash.hit(self, tip, (tip - player.global_position).normalized(), 1.2)
	Sfx.play(&"impact", -9.0)
