class_name FallenSwords
extends Node3D
## The Sword Throne: the swords of Ten Thousand Swords stay in the floor
## where they fell. call_back() sends them all to the player at once, and
## they cut everyone on the way.
##
## Made in code with FallenSwords.plant(). It frees itself when the last
## sword is back, or after a while if nobody calls.

const _FALL_TIME: float = 0.22
## They cannot be called before they have stood for this long, in seconds.
const _SETTLE_TIME: float = 0.8
const _LAST_TIME: float = 12.0
const _SPREAD: float = 2.6
const _SPEED: float = 30.0
## Each sword leaves this much later than the one before it.
const _STAGGER: float = 0.012
const _PULL_TIME: float = 0.12
const _HEIGHT: float = 1.1
const _HALF_WIDTH: float = 0.6
const _CUT_AGAIN: float = 0.25
const _CUT_EVERY_TICKS: int = 3
const _SIZE: float = 1.05
const _STREAK: float = 1.6
## A returning sword gives up after this long, in seconds.
const _LONGEST_RETURN: float = 2.5

var player: PlayerController
var make_cut: Callable

var _age: float = 0.0
## Seconds since they were called, or -1.
var _called: float = -1.0
var _from: Array[Transform3D] = []
var _planted: Array[Transform3D] = []
var _now: Array[Transform3D] = []
## Where each sword was when it last cut.
var _cut_from: PackedVector3Array = PackedVector3Array()
var _is_back: Array[bool] = []
var _cuts: CutOnce = CutOnce.new()
var _tick: int = 0
var _cloud: SwordCloud


static func plant(level: Node, owner_player: PlayerController, places: Array[Transform3D], cut: Callable) -> FallenSwords:
	var swords: FallenSwords = FallenSwords.new()
	swords.player = owner_player
	swords.make_cut = cut
	swords._from = places.duplicate()
	level.add_child(swords)
	return swords


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cuts.again_after = _CUT_AGAIN
	_cloud = SwordCloud.new()
	add_child(_cloud)
	_cloud.setup(_from.size())
	var nav: NavGrid = HordeSim.find(self).nav
	for n in _from.size():
		var offset: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * _SPREAD
		var place: Vector3 = _from[n].origin + Vector3(offset.x, 0.0, offset.y)
		if not nav.is_walkable_at(place):
			place = _from[n].origin
		place.y = nav.height_at(place) + 0.72
		var way: Vector3 = Vector3(randf_range(-0.35, 0.35), -1.0, randf_range(-0.35, 0.35))
		_planted.append(Transform3D(Basis.looking_at(way, Vector3.FORWARD), place))
		_now.append(_from[n])
		_cut_from.append(place)
		_is_back.append(false)
	Sfx.play(&"impact", -4.0)


func is_ready() -> bool:
	return _called < 0.0 and _age >= _SETTLE_TIME


## Calls every sword back to the player. Does nothing before they are ready.
func call_back() -> void:
	if not is_ready():
		return
	_called = 0.0
	SteelSparks.glint(self, player.global_position + Vector3.UP * 1.5, 2.0, 7.0)
	Sfx.play(&"judgement", -5.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	if _called < 0.0:
		_stand()
		return
	_called += delta
	var hit: HitInfo = make_cut.call()
	var left: int = 0
	for n in _now.size():
		if _is_back[n]:
			continue
		left += 1
		_fly(n, hit, delta)
	if left == 0 or _called > _LONGEST_RETURN:
		queue_free()


func _stand() -> void:
	var share: float = minf(_age / _FALL_TIME, 1.0)
	# At the end of their time they sink into the floor.
	var sunk: float = clampf(_age - _LAST_TIME, 0.0, 1.0)
	for n in _now.size():
		_now[n] = _from[n].interpolate_with(_planted[n], share * share)
		_now[n].origin.y -= sunk * 1.4
		_cloud.set_sword(n, _now[n], _SIZE)
	if sunk >= 1.0:
		queue_free()


func _fly(n: int, hit: HitInfo, delta: float) -> void:
	var time: float = _called - n * _STAGGER
	var goal: Vector3 = player.global_position + Vector3.UP * _HEIGHT
	var place: Vector3 = _now[n].origin
	var way: Vector3 = goal - place
	if time < _PULL_TIME:
		# It works itself out of the floor and turns toward the player.
		if time > 0.0:
			_now[n].origin.y += 4.0 * delta
			_now[n].basis = _now[n].basis.slerp(Basis.looking_at(way), 0.3).orthonormalized()
		_cut_from[n] = place
		_cloud.set_sword(n, _now[n], _SIZE)
		return
	var step: float = _SPEED * delta
	if way.length() <= step + 0.8:
		_is_back[n] = true
		_cloud.set_sword(n, _now[n], 0.0)
		return
	place += way.normalized() * step
	_now[n] = Transform3D(Basis.looking_at(way), place)
	_cloud.set_sword(n, _now[n], _SIZE, _STREAK)
	# A third of the swords look for enemies on each tick.
	if (n + _tick) % _CUT_EVERY_TICKS == 0:
		_cuts.strip(self, _cut_from[n], place, _HALF_WIDTH, hit, way.slide(Vector3.UP).normalized())
		_cut_from[n] = place
