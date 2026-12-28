class_name SilentCut
extends Node3D
## The cut of The Long Silence. It touches everyone in its half circle at
## once, and a second later they feel it, the nearest first.
##
## Made in code by the_long_silence.gd: set the values, then add it to the
## level. It frees itself.

const _SILENCE: float = 1.0
## Deaths of one tick at most. The rest fall in the next.
const _PER_TICK: int = 25
const _HEIGHT: float = 1.0
const _ARC_STEPS: int = 11
const _MAX_HEIGHT_GAP: float = 4.0

var player: PlayerController
var center: Vector3
var way: Vector3
var radius: float = 14.0
var is_full: bool = false
## Seconds before the cut is made.
var delay: float = 0.0
var below: float = 0.6
var whitens: bool = false
var kill_hit: HitInfo
var freeze_hit: HitInfo
var tough_hit: HitInfo

var _touched: Array[Foe] = []
var _wait: float = _SILENCE
var _has_cut: bool = false


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	if not _has_cut:
		_has_cut = true
		_touch()
		_show_cut()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _wait > -delta:
		Sfx.play(&"judgement", -1.0)
		GameEvents.camera_shake_requested.emit(0.3)
	for n in mini(_PER_TICK, _touched.size()):
		_feel(_touched.pop_front() as Foe)
	if _touched.is_empty():
		queue_free()


func _touch() -> void:
	# The second cut starts from where the player stands by then.
	if is_instance_valid(player):
		center = player.global_position
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.query_circle(center, radius):
		if _is_inside(horde.get_agent_position(index), 0.0):
			_touched.append(Foe.from_swarm(horde, index))
	for boss in Hits.get_big_enemies(self):
		if boss.get_flat_distance_to(center) <= radius + boss.radius and _is_inside(boss.global_position, boss.radius):
			_touched.append(Foe.from_boss(boss))
	_touched.sort_custom(func(a: Foe, b: Foe) -> bool: return a.get_position().distance_squared_to(center) < b.get_position().distance_squared_to(center))


func _is_inside(place: Vector3, margin: float) -> bool:
	var offset: Vector3 = place - center
	return absf(offset.y) <= _MAX_HEIGHT_GAP and (is_full or offset.dot(way) >= -margin)


func _feel(foe: Foe) -> void:
	if not foe.is_alive():
		return
	var push: Vector3 = foe.get_position() - center
	push.y = 0.0
	push = push.normalized() if push.length() > 0.01 else way
	var horde: HordeSim = HordeSim.find(self)
	var index: int = foe.get_index()
	if index == -1 or horde.is_agent_heavy(index):
		foe.strike(tough_hit, push)
		return
	if foe.get_health_share() < below:
		kill_hit.execute_below = 1.0
		foe.strike(kill_hit, push)
		return
	foe.strike(freeze_hit, push)
	var ice: IceRules = horde.status.ice
	if whitens and ice.steel != null and foe.is_alive() and ice.is_frozen(foe.get_index()):
		ice.steel.whiten(foe.get_index())


## A hair of light that runs round at the height of the hips.
func _show_cut() -> void:
	var level: Node = Level.of(self)
	var middle: Vector3 = center + Vector3.UP * _HEIGHT
	var sweep: float = TAU if is_full else PI
	var start: float = atan2(way.z, way.x) - sweep * 0.5
	for reach: float in [radius * 0.55, radius]:
		for n in _ARC_STEPS:
			var angle: float = start + sweep * (n + 0.5) / _ARC_STEPS
			var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			SlashFlash.along(level, middle + out * reach, out.cross(Vector3.UP), sweep * reach / _ARC_STEPS * 1.2, 0.035, Schools.School.FROST)
	BladeArc.spawn(level, middle, way, way.cross(Vector3.UP), 4.0, sweep * 0.95, Schools.School.FROST)
	SearingEdgeRule.leave_arc(self, middle, radius * 0.55, start, sweep, freeze_hit)
	if is_instance_valid(player):
		player.offense.report_cut(way)
	Sfx.play(&"slash", -4.0)
