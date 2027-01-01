class_name GuardSword
extends Node3D
## One sword of Flying Sword. It hangs in the air beside the swordsman, flies at
## whoever it is sent to, swings right through them, and comes home.
##
## Made by flying_sword.gd, which calls hang() on every tick and fly() to send it.
## Its whole flight is worked out from one number, so its blade always sweeps the
## same clean arc, and its ribbon is round at any frame rate.

## It has ended its flight. `has_killed` is true if one it was sent at died.
signal landed(has_killed: bool)

const _CHEST: float = 1.0
## How far past its target it flies, and how far to the side it bows out.
const _PAST: float = 1.5
const _BOW: float = 0.55
## The blade swings from this far to one side to as far on the other, in radians.
const _SWING: float = 2.1
const _SHORTEST_FLIGHT: float = 0.13
## Places of the ribbon for each tick.
const _RIBBON_STEPS: int = 4
const _GLIDE: float = 11.0

## Meters per second.
var speed: float = 26.0
## The length of its blade, and how far to each side it cuts.
var length: float = 1.55
var half_width: float = 0.9
var school: int = Schools.School.BLADE
var make_hit: Callable

var _sword: SpiritSword
var _ribbon: SwordRibbon
## Whom it still has to fly at, the next one first.
var _targets: Array[Foe] = []
var _cuts: CutOnce = CutOnce.new()
var _has_killed: bool = false
## Where it is on this flight, from 0 to 1, and how long the flight takes. Below 0
## it hangs in the air.
var _share: float = -1.0
var _seconds: float = 0.2
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _side: float = 1.0
var _tilt: float = 0.0
var _clock: float = randf() * 9.0


func _ready() -> void:
	top_level = true
	_sword = SpiritSword.make(SwordForge.Shape.LEAF, length, school)
	add_child(_sword)
	_ribbon = SwordRibbon.make(school)
	add_child(_ribbon)


func appear() -> void:
	_sword.appear(0.3)


func is_hanging() -> bool:
	return _share < 0.0


## Glides to its place beside the swordsman. Called on every tick.
func hang(place: Vector3, forward: Vector3, delta: float) -> void:
	_clock += delta
	if not is_hanging():
		return
	var goal: Vector3 = place + Vector3.UP * 0.09 * sin(_clock * 2.6)
	# It stands on its point of balance, a little tipped ahead, and turns slowly.
	var up: Vector3 = (Vector3.UP + forward * 0.32).normalized()
	var aim: Basis = Basis.looking_at(up, forward.rotated(Vector3.UP, 0.5 * sin(_clock * 1.3)))
	global_transform = global_transform.interpolate_with(Transform3D(aim, goal), 1.0 - exp(-_GLIDE * delta))


func fly(targets: Array[Foe]) -> void:
	_targets = targets
	_has_killed = false
	_sword.flash(0.2)
	_next_flight()


func _next_flight() -> void:
	var foe: Foe = _targets[0]
	_side = -_side
	_tilt = randf_range(-0.55, 0.55)
	_from = global_position
	_aim(foe)
	_seconds = maxf(_from.distance_to(_to) / speed, _SHORTEST_FLIGHT)
	_share = 0.0
	_cuts.forget()
	_ribbon.begin()
	Sfx.play(&"blade_flight", -9.0)


func _aim(foe: Foe) -> void:
	var goal: Vector3 = foe.get_position() + Vector3.UP * _CHEST * foe.get_body_scale()
	var way: Vector3 = (goal - _from).slide(Vector3.UP)
	if way.length_squared() < 0.04:
		way = -global_basis.z.slide(Vector3.UP) + Vector3(0.01, 0.0, 0.0)
	_to = goal + way.normalized() * _PAST


func _physics_process(delta: float) -> void:
	if is_hanging():
		return
	# It follows a target that runs, until it is upon them.
	if _share < 0.45 and _targets[0].is_alive():
		_aim(_targets[0])
	var before: float = _share
	_share = minf(_share + delta / _seconds, 1.0)
	for n in _RIBBON_STEPS:
		var step: float = float(n + 1) / _RIBBON_STEPS
		var pose: Transform3D = _get_pose(lerpf(before, _share, step))
		var along: Vector3 = -pose.basis.z * length
		_ribbon.add(pose.origin + along, pose.origin + along * 0.3, delta * (1.0 - step))
	var old_place: Vector3 = global_position
	global_transform = _get_pose(_share)
	_cut(old_place)
	if _share >= 1.0:
		_end_flight()


## Where the sword is at `share` of its flight, and how it is held.
func _get_pose(share: float) -> Transform3D:
	var way: Vector3 = (_to - _from).slide(Vector3.UP).normalized()
	var aside: Vector3 = way.cross(Vector3.UP) * _side
	# It starts fast and is slowest in the middle of the swing, when it cuts.
	var place: Vector3 = _from.lerp(_to, share) + aside * sin(share * PI) * _BOW
	var swing: float = lerpf(-_SWING, _SWING, smoothstep(0.12, 1.0, share)) * _side
	var up: Vector3 = Vector3.UP.rotated(way, _tilt)
	return Transform3D(Basis.looking_at(way.rotated(up, swing), up), place)


func _cut(old_place: Vector3) -> void:
	var hit: HitInfo = make_hit.call()
	var way: Vector3 = (_to - _from).slide(Vector3.UP).normalized()
	if _cuts.strip(self, old_place, global_position, half_width, hit, way) > 0 and _targets[0].get_health_share() <= 0.0:
		_has_killed = true


func _end_flight() -> void:
	SearingEdgeRule.leave(self, _from, _to, make_hit.call())
	_targets.remove_at(0)
	while not _targets.is_empty() and not _targets[0].is_alive():
		_targets.remove_at(0)
	if not _targets.is_empty():
		_next_flight()
		return
	_share = -1.0
	landed.emit(_has_killed)
