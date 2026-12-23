class_name ArmoryVolley
extends Node3D
## One volley of The Open Armory. Each sword slides out of its tear, flies at
## its target, stays in it for a moment and is pulled back to the player in a
## straight line, cutting whoever stands between.
##
## Made by open_armory.gd, which sets the values and adds it to the level. It
## frees itself.

enum Step { SLIDING, FLYING, STUCK, RETURNING, DONE }

const _SLIDE_TIME: float = 0.42
## Between two swords that leave.
const _GAP: float = 0.035
const _SPEED: float = 38.0
const _BACK_SPEED: float = 34.0
const _MOST_FLIGHT: float = 1.2
const _BACK_HALF_WIDTH: float = 0.75
const _SIZE: float = 1.35
## The arch behind the player: its half width, its height and how far back.
const _ARCH_WIDTH: float = 3.0
const _ARCH_HEIGHT: float = 2.3
const _ARCH_FOOT: float = 0.9
const _ARCH_BACK: float = 0.9
const _TEAR_SIZE: float = 1.0
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)


class Sword:
	var step: Step = Step.SLIDING
	var wait: float = 0.0
	var at: Vector3
	var way: Vector3
	var target: Foe
	var stuck_at: Vector3
	var cuts: CutOnce = CutOnce.new()


var player: PlayerController
## One for each sword that flies.
var targets: Array[Foe] = []
var swords: int = 12
var pin_time: float = 1.0
var cutter: Ability
## func(is_way_back: bool) -> HitInfo
var make_cut: Callable

var _swords: Array[Sword] = []
var _batch: MultiMesh
var _ahead: Vector3
var _age: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var steel: MeshInstance3D = SwordMesh.make_steel()
	_batch = PooledBatch.add_to(self, steel.mesh, steel.material_override, swords, false)
	steel.free()
	_ahead = SkillAim.get_flat_direction(player)
	for n in swords:
		var sword: Sword = Sword.new()
		sword.at = _get_tear(n)
		sword.way = _ahead
		sword.wait = _SLIDE_TIME + n * _GAP
		if n < targets.size():
			sword.target = targets[n]
		_swords.append(sword)
		SpaceTear.open(self, sword.at, _ahead, _TEAR_SIZE, sword.wait)
	player.offense.report_cut(_ahead, cutter)
	Sfx.play(&"spell", -5.0)


## Place `n` on the arch behind the player. It frames them for the camera,
## which looks from behind.
func _get_tear(n: int) -> Vector3:
	var angle: float = PI * (n + 0.5) / swords
	var side: Vector3 = _ahead.cross(Vector3.UP)
	return player.global_position - _ahead * _ARCH_BACK + side * cos(angle) * _ARCH_WIDTH + Vector3.UP * (_ARCH_FOOT + sin(angle) * _ARCH_HEIGHT)


func _physics_process(delta: float) -> void:
	_age += delta
	var is_done: bool = true
	for n in _swords.size():
		var sword: Sword = _swords[n]
		match sword.step:
			Step.SLIDING:
				_slide(sword, n, delta)
			Step.FLYING:
				_fly(sword, delta)
			Step.STUCK:
				_stay(sword, delta)
			Step.RETURNING:
				_return(sword, delta)
		is_done = is_done and sword.step == Step.DONE
	if is_done or not is_instance_valid(cutter):
		queue_free()


func _slide(sword: Sword, n: int, delta: float) -> void:
	sword.wait -= delta
	sword.at = _get_tear(n)
	if sword.target != null and sword.target.is_alive():
		sword.way = (sword.target.get_position() + _CHEST - sword.at).normalized()
	if sword.wait > 0.0:
		return
	if sword.target == null:
		sword.step = Step.DONE
		return
	sword.step = Step.FLYING
	sword.wait = _MOST_FLIGHT
	Sfx.play(&"dash", -14.0)


func _fly(sword: Sword, delta: float) -> void:
	sword.wait -= delta
	var gap: Vector3 = sword.target.get_position() + _CHEST - sword.at
	if gap.length() > 0.05:
		sword.way = gap.normalized()
	if sword.wait > 0.0 and gap.length() > _SPEED * delta:
		sword.at += sword.way * _SPEED * delta
		return
	sword.step = Step.STUCK
	sword.wait = pin_time
	sword.stuck_at = sword.at + gap.limit_length(_SPEED * delta)
	sword.at = sword.stuck_at
	# It stands steeply in whom it has pinned.
	var flat: Vector3 = RiftSpots.flat(sword.way).normalized()
	sword.way = (flat + Vector3.DOWN * 1.3).normalized()
	if not sword.target.is_alive():
		return
	sword.target.strike(make_cut.call(false), flat)
	SlashFlash.along(Level.of(self), sword.at, flat, 1.8, 0.06)
	Sfx.play(&"slash", -12.0)
	_pin(sword.target)


## A normal enemy lies on the floor until the sword leaves it.
func _pin(foe: Foe) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var index: int = foe.get_index()
	if index == -1 or horde.is_agent_heavy(index):
		return
	horde.agents.knock_x[index] = 0.0
	horde.agents.knock_z[index] = 0.0
	horde.bodies.put_down(index, pin_time)
	horde.bodies.hold(index, pin_time)


func _stay(sword: Sword, delta: float) -> void:
	sword.wait -= delta
	if sword.target.is_alive():
		sword.at = sword.target.get_position() + Vector3.UP * 0.75
		sword.stuck_at = sword.at
	else:
		sword.at.y = move_toward(sword.at.y, HordeSim.find(self).nav.height_at(sword.at) + 0.75, 6.0 * delta)
		sword.stuck_at = sword.at
	if sword.wait <= 0.0:
		sword.step = Step.RETURNING


func _return(sword: Sword, delta: float) -> void:
	var goal: Vector3 = player.global_position + _CHEST
	var gap: Vector3 = goal - sword.at
	var from: Vector3 = sword.at
	sword.at += gap.limit_length(_BACK_SPEED * delta)
	if gap.length() > 0.05:
		sword.way = -gap.normalized()
	var hit: HitInfo = make_cut.call(true)
	sword.cuts.strip(self, from, sword.at, _BACK_HALF_WIDTH, hit, RiftSpots.flat(gap).normalized())
	if gap.length() <= _BACK_SPEED * delta + 0.3:
		sword.step = Step.DONE
		SearingEdgeRule.leave(self, sword.stuck_at, goal, hit)
		SteelSparks.glint(self, goal, 0.6, 3.0)


func _process(_delta: float) -> void:
	var shown: int = 0
	for n in _swords.size():
		var sword: Sword = _swords[n]
		if sword.step == Step.DONE:
			continue
		var at: Vector3 = sword.at
		var size: float = _SIZE
		if sword.step == Step.SLIDING:
			# The blade grows out of the dark of its tear.
			var out: float = clampf(_age / _SLIDE_TIME, 0.0, 1.0)
			size *= ease(out, 0.5)
			at += sword.way * 0.75 * out
		_batch.set_instance_transform(shown, StormSteel.aim(sword.way, at, maxf(size, 0.01)))
		shown += 1
	_batch.visible_instance_count = shown
