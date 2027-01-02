extends Ability
## Piercing Thrust (Blade). A fast, slim stab at the nearest enemy. In base it pierces
## that one enemy and ends there. The quickest move of the school, and the narrowest.
##
##   piercing_thrust.tres   its numbers, upgrades and forms
##   look/                  what it looks like
##
## Values read from the data file: damage, cooldown, length, width (half the width
## of its line), pierce (enemies it goes through), stabs (how many follow one
## another).
## Switches the tiers set:
##   point      Sharp Point: how much harder the far end of the line hits
##   pins       Pinned: seconds a normal enemy is held in place
##   far_every  Vanishing Point: every so many stabs one goes through everyone in
##              sight
##   far_length, far_damage   how long that one is, and how much harder it hits

const _CUT_FORCE: float = 5.0
## Seconds between two stabs of one volley, and how far each goes aside.
const _GAP: float = 0.085
const _ASIDE: float = 0.14
## The far end of the line, for Sharp Point.
const _POINT_FROM: float = 0.6
const _FAR_WIDTH: float = 2.0
const _FAR_PIERCE: int = 1000
## The stab ends this far behind the last enemy it pierces, in meters.
const _PAST: float = 0.9

var _stab_count: int = 0
var _owed: int = 0
var _next_stab: float = 0.0
## Every second stab comes from the other hand.
var _side: float = 1.0


## Extra projectiles are further stabs.
func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _owed <= 0:
		return
	_next_stab -= delta
	if _next_stab <= 0.0:
		_next_stab = _GAP
		_owed -= 1
		_stab(_count_stabs() - _owed - 1)


func _activate() -> bool:
	if not _stab(0):
		return false
	_owed = _count_stabs() - 1
	_next_stab = _GAP
	return true


func _count_stabs() -> int:
	return int(value("stabs", 1.0)) + get_extra_count()


## Stab `n` of the volley. False when nobody is in reach.
func _stab(n: int) -> bool:
	var length: float = scaled_area(value("length", 5.5))
	var target: Vector3 = Targeting.nearest_touching(self, global_position, length)
	if not Targeting.found(target):
		return false
	_stab_count += 1
	_side = -_side
	set_share(n, int(value("stabs", 1.0)))
	var way: Vector3 = (target - global_position).slide(Vector3.UP)
	if way.length_squared() < 0.01:
		way = player.get_facing_direction()
	way = way.normalized()
	if n > 0:
		way = way.rotated(Vector3.UP, _side * randf_range(0.4, 1.0) * _ASIDE)
	_strike(way, length)
	shot_share = 1.0
	player.offense.report_cut(way, self)
	return true


func _strike(way: Vector3, length: float) -> void:
	var half_width: float = scaled_area(value("width", 0.55))
	var damage: float = value("damage")
	var pierce: int = maxi(int(value("pierce", 1.0)), 1)
	var is_far: bool = value("far_every") > 0.0 and _stab_count % int(value("far_every")) == 0
	if is_far:
		length = scaled_area(value("far_length"))
		half_width *= _FAR_WIDTH
		damage *= value("far_damage", 1.0)
		pierce = _FAR_PIERCE
	var from: Vector3 = global_position
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, damage, _CUT_FORCE)
	var foes: Array[Foe] = BladeTargets.in_line(self, from, from + way * length, half_width, pierce)
	var point_from: float = length * _POINT_FROM
	if foes.size() == pierce:
		length = minf((foes[-1].get_position() - from).dot(way) + _PAST, length)
	for foe in foes:
		if value("point") > 0.0 and (foe.get_position() - from).dot(way) >= point_from:
			foe.strike(make_hit(HitInfo.Kind.CUT, damage * value("point"), 0.0), way)
		if value("pins") > 0.0:
			_pin(foe)
		foe.strike(hit, way)
	SearingEdgeRule.leave(self, from + Vector3.UP, from + way * length + Vector3.UP, hit)
	ThrustLook.play(Level.of(self), from, way, length, half_width, _side, BladePaint.of(self))
	if is_far:
		GameEvents.camera_shake_requested.emit(0.1)
		Sfx.play(&"judgement", -7.0)
	Sfx.play(&"blade_thrust", -6.0)


## Pinned. A boss cannot be held.
func _pin(foe: Foe) -> void:
	var index: int = foe.get_index()
	if index != -1:
		HordeSim.find(self).bodies.hold(index, value("pins") * get_hold_scale())
