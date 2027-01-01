class_name SeveringSweep
extends Node3D
## One sweep of Severing Slash, from the moment the blade starts until it has
## come round. It stays with the swordsman, and cuts each enemy as the blade
## passes it, so a crowd falls one after another and not all at once.
##
## Made by severing_slash.gd: set the values below, add it to the player, call
## start(). `ended` tells how many it killed.

signal ended(kills: int)

const _SWEEP_TIME: float = 0.1
## Whoever is pressed against the swordsman is cut wherever they stand.
const _CORE: float = 1.0
const _FULL_TURN: float = 6.1

var radius: float = 3.2
## How far to each side of the middle it cuts, in radians.
var half_angle: float = 2.1
## 1 goes round to the right, -1 to the left.
var turn: float = 1.0
## How broad it is drawn. 1 is normal.
var weight: float = 1.0
var school: int = Schools.School.BLADE
## It leans by this much, in radians.
var lean: float = 0.0

var _way: Vector3 = Vector3.FORWARD
var _hit: HitInfo
var _age: float = 0.0
var _done: CutOnce = CutOnce.new()
var _kills: int = 0


func start(way: Vector3, height: float, hit: HitInfo) -> void:
	_way = way
	_hit = hit
	position = Vector3.UP * height
	global_basis = Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, lean)
	# A full turn is drawn a little short, so that its point does not run into
	# its tail.
	var look: SweepLook = SweepLook.make(radius, minf(half_angle * 2.0 + 0.7, _FULL_TURN), turn, school, weight)
	add_child(look)
	look.tree_exited.connect(queue_free)
	look.play(_SWEEP_TIME)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _age >= _SWEEP_TIME:
		return
	_age += delta
	_cut_until(clampf(_age / _SWEEP_TIME, 0.0, 1.0))
	if _age >= _SWEEP_TIME:
		ended.emit(_kills)


## Cuts everyone the blade has reached by now.
func _cut_until(share: float) -> void:
	var center: Vector3 = global_position
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.query_circle(center, radius):
			var out: Vector3 = (horde.get_agent_position(index) - center).slide(Vector3.UP)
			var key: int = horde.agents.serials[index]
			if _has_reached(out, 0.0, share) and not _done.was_cut(key):
				_done.spare(key)
				horde.damage_agent(index, _hit, out.normalized())
				if horde.get_agent_health(index) <= 0.0:
					_kills += 1
	for boss in Hits.get_big_enemies(self):
		var out: Vector3 = (boss.global_position - center).slide(Vector3.UP)
		var key: int = -boss.get_instance_id()
		if out.length() <= radius + boss.radius and _has_reached(out, boss.radius, share) and not _done.was_cut(key):
			_done.spare(key)
			boss.take_hit(_hit, out.normalized())


func _has_reached(out: Vector3, size: float, share: float) -> bool:
	if out.length() < _CORE + size:
		return true
	# Positive is further round the way the blade goes.
	var angle: float = -_way.signed_angle_to(out, Vector3.UP) * turn
	return absf(angle) <= half_angle and angle <= lerpf(-half_angle, half_angle, share)
