class_name BastionRing
extends Node3D
## The ring of light that a Bastion leaves. While the player stands in it each
## blow is answered against everyone inside. It protects nobody.
##
## Set the fields, add it to the level, then call open(). Set `left` higher to
## keep it open.
##
## With `stands_for` set it is the second of Two Rings: it lasts as long as that
## one and answers while the player stands in that one. If that one moves, this
## one follows the target of Misdirection.

const _MOST_ANSWERED: int = 30
const _MOST_TOWERS: int = 8
const _LOOK_TICKS: int = 6
const _SLOW: float = 0.55
const _FADE: float = 0.3
const _TOPPLE_LENGTH: float = 3.2
const _TOPPLE_WIDTH: float = 0.85
const _TOPPLE_TIME: float = 0.32
const _TOWER_SIZE: float = 2.4
const _FUNERAL_LINE: float = 0.5
const _FOLLOW_SPEED: float = 7.0

## The towers have come down. `count` is how many times that has happened.
signal toppled(count: int)

var player: PlayerController
var radius: float = 4.0
var left: float = 4.0
var follows: bool = false
var brands_line: bool = false
var slows: bool = false
var raises_towers: bool = false
## If the barrier breaks while the player stands inside, it turns grey and stays
## until they are solid. Marked normal enemies inside fade at half health.
var is_funeral: bool = false
var stands_for: BastionRing
## Makes the hit of one answer inside, and of one falling tower.
var make_answer: Callable
var make_topple: Callable

var _tick: int = 0
var _inside: Dictionary = {}
var _topple_count: int = 0
var _flare: float = 0.0
var _shown: float = 0.0
var _towers: Array[MeshInstance3D] = []
## Towers on their way down: [visual, way out, time].
var _falling: Array[Array] = []
var _ground: MeshInstance3D
var _look: ShaderMaterial
var _aegis: AegisRules
var _is_grey: bool = false


func open() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = AegisLook.ground()
	_ground = SoulLook.show(AegisLook.plane(), _look)
	add_child(_ground)
	_aegis = AegisRules.find(self)
	_aegis.answered.connect(_on_answered)
	for foe in LightningTargets.around(self, global_position, radius):
		_inside[foe.get_key()] = true
	if is_funeral:
		player.barrier.broke.connect(_on_broke)


func holds_player() -> bool:
	if stands_for != null:
		return is_instance_valid(stands_for) and stands_for.holds_player()
	return RiftSpots.flat_distance(player.global_position, global_position) <= radius


func is_grey() -> bool:
	return _is_grey


## From 0 to 1 as it opens, and back as it goes.
func get_shown() -> float:
	return _shown


func get_tower_count() -> int:
	return _towers.size()


func _physics_process(delta: float) -> void:
	left -= delta
	_tick += 1
	if stands_for != null:
		_stand_by(delta)
	if _is_grey:
		_mourn()
	if follows and is_instance_valid(player):
		global_position = RiftSpots.on_floor(HordeSim.find(self), player.global_position)
	_flare = move_toward(_flare, 0.0, delta * 4.0)
	_shown = move_toward(_shown, 1.0 if left > 0.0 else 0.0, delta / _FADE)
	_ground.scale = Vector3(radius, 1.0, radius)
	_ground.position.y = 0.06
	_look.set_shader_parameter("radius", radius)
	_look.set_shader_parameter("strength", _shown)
	_look.set_shader_parameter("flare", _flare)
	_stand_towers()
	_drop_towers(delta)
	if left <= 0.0:
		if not _towers.is_empty():
			topple()
		if _shown <= 0.0 and _falling.is_empty():
			queue_free()
	elif _tick % _LOOK_TICKS == 0 and (brands_line or slows):
		_look_inside()


func _stand_by(delta: float) -> void:
	left = stands_for.left if is_instance_valid(stands_for) else 0.0
	if left <= 0.0 or not stands_for.follows:
		return
	radius = stands_for.radius
	var rule: MisdirectionRule = MisdirectionRule.find(self)
	var target: Foe = rule.get_target() if rule != null else null
	if target != null:
		var place: Vector3 = global_position.move_toward(target.get_position(), _FOLLOW_SPEED * delta)
		global_position = RiftSpots.on_floor(HordeSim.find(self), place)


func _on_broke(_broken: BarrierBreak) -> void:
	if left <= 0.0 or not holds_player():
		return
	_is_grey = true
	_look.set_shader_parameter("deep", Color(0.42, 0.62, 0.55))
	_look.set_shader_parameter("pale", Color(0.86, 0.95, 0.91))
	SoulFx.ring(self, global_position, radius)


func _mourn() -> void:
	if not player.barrier.is_broken():
		_is_grey = false
		_look.set_shader_parameter("deep", AegisLook.DEEP)
		_look.set_shader_parameter("pale", AegisLook.PALE)
		return
	left = maxf(left, 0.3)
	if _tick % _LOOK_TICKS != 0:
		return
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.query_circle(global_position, radius):
		if horde.status.marks.is_marked(index) and not horde.is_agent_heavy(index):
			horde.status.marks.raise_line(index, _FUNERAL_LINE, 0.25)


func _look_inside() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var now_inside: Dictionary = {}
	for foe in LightningTargets.around(self, global_position, radius):
		now_inside[foe.get_key()] = true
		if brands_line and not _inside.has(foe.get_key()):
			AegisBrand.put(horde, foe)
		if slows and foe.get_index() != -1:
			_aegis.set_pace(foe.get_index(), _SLOW, 0.25)
	_inside = now_inside


func _on_answered(blow: AegisBlow, _foes: Dictionary) -> void:
	if left <= 0.0 or not make_answer.is_valid() or not holds_player():
		return
	_flare = 1.0
	var skip: int = blow.striker.get_key() if blow.striker != null else 0
	var hit: HitInfo = make_answer.call()
	var struck: int = 0
	for foe in LightningTargets.around(self, global_position, radius):
		if struck >= _MOST_ANSWERED:
			break
		if blow.striker != null and foe.get_key() == skip:
			continue
		# Where two rings meet, the first one answers.
		if stands_for != null and RiftSpots.flat_distance(foe.get_position(), stands_for.global_position) <= stands_for.radius:
			continue
		struck += 1
		foe.strike(hit, RiftSpots.flat(foe.get_position() - player.global_position).normalized())
	if raises_towers and _towers.size() < _MOST_TOWERS:
		_raise_tower()


func _raise_tower() -> void:
	var tower: MeshInstance3D = SoulLook.show(AegisLook.tower(), AegisLook.light())
	add_child(tower)
	tower.set_meta(&"age", 0.0)
	_towers.append(tower)
	Sfx.play(&"raise", -12.0)


func _get_way(n: int) -> Vector3:
	# Each new one stands opposite the last, so the ring fills evenly.
	var order: Array[int] = [0, 4, 2, 6, 1, 5, 3, 7]
	return Vector3.FORWARD.rotated(Vector3.UP, TAU * order[n] / _MOST_TOWERS)


func _stand_towers() -> void:
	for n in _towers.size():
		var age: float = float(_towers[n].get_meta(&"age")) + 1.0 / Engine.physics_ticks_per_second
		_towers[n].set_meta(&"age", age)
		var up: float = clampf(age / 0.2, 0.0, 1.0)
		var way: Vector3 = _get_way(n)
		_towers[n].global_transform = SoulLook.aim(global_position + way * radius + Vector3.UP * _TOWER_SIZE * (up - 0.5), way, Vector3.ONE * _TOWER_SIZE)


## The towers fall outward and crush what they fall on.
func topple() -> void:
	for n in _towers.size():
		_falling.append([_towers[n], _get_way(n), 0.0])
	_towers.clear()
	_topple_count += 1
	toppled.emit(_topple_count)


func _drop_towers(delta: float) -> void:
	for n in range(_falling.size() - 1, -1, -1):
		var fall: Array = _falling[n]
		var before: float = fall[2]
		fall[2] = before + delta
		var way: Vector3 = fall[1]
		var foot: Vector3 = global_position + way * radius
		var angle: float = minf(fall[2] / _TOPPLE_TIME, 1.0)
		angle = angle * angle * PI * 0.5
		var up: Vector3 = Vector3.UP * cos(angle) + way * sin(angle)
		var side: Vector3 = way.cross(Vector3.UP)
		var tower: MeshInstance3D = fall[0]
		tower.global_transform = Transform3D(Basis(side, up, side.cross(up)) * Basis.from_scale(Vector3(1.0, _TOPPLE_LENGTH / _TOWER_SIZE, 1.0) * _TOWER_SIZE), foot + up * _TOPPLE_LENGTH * 0.5 + Vector3.UP * 0.1)
		if before < _TOPPLE_TIME and fall[2] >= _TOPPLE_TIME and make_topple.is_valid():
			Hits.strip(self, foot, foot + way * _TOPPLE_LENGTH, _TOPPLE_WIDTH, make_topple.call(), way)
			DustClouds.puff(self, foot + way * _TOPPLE_LENGTH * 0.6, 0.8)
			GameEvents.camera_shake_requested.emit(0.2)
			Sfx.play(&"impact", -7.0)
		tower.set_instance_shader_parameter("strength", clampf(1.0 - (fall[2] - _TOPPLE_TIME - 0.15) / 0.3, 0.0, 1.0))
		if fall[2] > _TOPPLE_TIME + 0.45:
			tower.queue_free()
			_falling.remove_at(n)
