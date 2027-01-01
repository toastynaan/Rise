class_name SunderedSoul
extends Node3D
## An enemy that Sunder has torn in two. The body stands rigid, or a boss
## walks at half its speed. The soul stands beside it, and what hurts the soul
## hurts the body one tick later. So an attack that reaches both hurts twice.
## After some seconds the soul slams back in.
##
## The soul is a member of the swarm, so that every attack can find it. It
## has no body of its own to draw, does no harm, and nothing can use it up.
## This node draws it.
##
## Made by the ability, which sets the values.

const SOURCE: StringName = &"sunder"
const _OUT: float = 2.1
const _HEALTH: float = 1.0e9
const _BOSS_SLOW: float = 0.5
## One hit on the soul takes at most this share of the body's full health.
const _MOST_SHARE: float = 0.35
const _BOSS_MOST_SHARE: float = 0.03
## A bite takes a share of full health. A boss's soul has less to take from.
const _BOSS_BITE_HEALTH: float = 0.2
const _TEAR_TIME: float = 0.35
const _WOUNDS: int = 3
const _FREED_SOULS: int = 3
const _BOSS_TYPE: int = 1
const _ALL_LIMBS: int = (1 << MannequinSpec.PART_COUNT) - 1

var body: Foe
var player: PlayerController
var hit: HitInfo
var time_left: float = 5.0
var share: float = 0.7

var _horde: HordeSim
var _soul: Foe
var _place: Vector3
var _size: float = 1.0
var _most: float = 0.0
## What the soul suffered since the last tick.
var _suffered: float = 0.0
var _age: float = 0.0
var _look: ShaderMaterial
var _visual: MeshInstance3D


func get_key() -> int:
	return _soul.get_key()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_place = _find_place()
	if not _add_soul():
		queue_free()
		return
	_horde.status.marks.damage_listeners.append(_on_damage)
	_horde.status.marks.mark_foe(body)
	_horde.status.marks.mark_foe(_soul)
	if body.get_index() != -1:
		_horde.bodies.hold(body.get_index(), time_left)
	_visual = _make_visual()
	add_child(_visual)
	SoulFx.tear(self, body.get_position(), _get_yaw(), body.get_body())
	SoulFx.ring(self, body.get_position(), 2.0 * _size)
	BloodFx.burst(self, body.get_position() + Vector3.UP * _size, 1.6 * _size)
	Sfx.play(&"judgement", -6.0)


func _exit_tree() -> void:
	if is_instance_valid(_horde) and _horde.status != null:
		_horde.status.marks.damage_listeners.erase(_on_damage)
		if _soul != null and _soul.get_index() != -1:
			_horde.take_out(_soul.get_index())


func _physics_process(delta: float) -> void:
	time_left -= delta
	_age += delta
	_pass_on()
	if not body.is_alive():
		_go_free()
		return
	if time_left <= 0.0 or not _soul.is_alive():
		_slam_back()
		return
	_hold_both()
	var chest: Vector3 = Vector3.UP * 1.25 * _size
	SoulThreads.of(self).draw(get_instance_id() * 31, _place + chest, body.get_position() + chest, 0.16, true)


func _process(_delta: float) -> void:
	if _visual == null:
		return
	# It is dragged out of the body and shivers there.
	var out: float = smoothstep(0.0, _TEAR_TIME, _age)
	global_position = body.get_position().lerp(_place, out) + Vector3.UP * (0.12 + 0.05 * sin(_age * 3.0))
	rotation.y = _get_yaw() + 0.12 * sin(_age * 2.3)
	scale = Vector3.ONE * _size * (1.0 + 0.25 * sin(out * PI))
	_look.set_shader_parameter("single_walk", _age * 2.0)
	_look.set_shader_parameter("single_strength", minf(out + 0.3, 1.0))


# --- The two halves ---------------------------------------------------------

func _on_damage(index: int, dealt: HitInfo, amount: float) -> void:
	if dealt.source != SOURCE and _horde.agents.serials[index] == _soul.get_key():
		_suffered += minf(amount, _most)
		# The body's loss is the one that counts.
		DamageLog.find(self).record(dealt.source, -amount)


func _pass_on() -> void:
	var amount: float = minf(_suffered, _most) * share
	_suffered = 0.0
	if amount <= 0.0 or not body.is_alive():
		return
	var side: HitInfo = HitInfo.new()
	side.damage = amount
	side.school = Schools.School.SOUL
	side.source = SOURCE
	side.is_secondary = true
	body.strike(side, Vector3.ZERO)
	if Engine.get_physics_frames() % 6 == 0:
		BloodFx.spray(self, body.get_position() + Vector3.UP * 1.2 * _size, RiftSpots.flat(body.get_position() - _place).normalized(), 0.8)


func _hold_both() -> void:
	var agents: HordeAgents = _horde.agents
	var index: int = _soul.get_index()
	agents.healths[index] = _HEALTH
	agents.positions[index] = _place
	agents.knock_x[index] = 0.0
	agents.knock_z[index] = 0.0
	agents.missing[index] |= _ALL_LIMBS
	if body.get_boss() != null and body.get_boss().status.get_time(Status.Kind.CHILLED) < 0.2:
		body.get_boss().status.put(Status.Kind.CHILLED, 0.3, _BOSS_SLOW)


## The body died first. Its soul is free, and goes to the player.
func _go_free() -> void:
	player.souls.add(_FREED_SOULS)
	for n in _FREED_SOULS:
		SoulFlights.of(self).bring(_place)
	SoulFx.ring(self, _place, 2.0 * _size)
	queue_free()


func _slam_back() -> void:
	var place: Vector3 = body.get_position()
	SoulThreads.of(self).flash(_place + Vector3.UP, place + Vector3.UP, 0.4, 0.2)
	SoulFx.implode(self, place, 2.4 * _size)
	SoulFx.flash(self, place, 7.0)
	BloodFx.burst(self, place + Vector3.UP, 1.8 * _size)
	hit.wounds = _WOUNDS
	body.strike(hit, RiftSpots.flat(place - _place).normalized())
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"impact", -5.0)
	queue_free()


# --- Making it --------------------------------------------------------------

## Beside the body, on the side of the player, a little to the right.
func _find_place() -> Vector3:
	var from: Vector3 = body.get_position()
	var way: Vector3 = RiftSpots.flat(player.global_position - from).normalized()
	if way == Vector3.ZERO:
		way = Vector3.FORWARD
	for turn: float in [0.9, -0.9, 1.9, -1.9, 0.0, PI]:
		var place: Vector3 = from + way.rotated(Vector3.UP, turn) * _OUT * _get_size()
		if _horde.nav.is_walkable_at(place) and _horde.nav.has_clear_line(from, place):
			place.y = _horde.nav.height_at(place)
			return place
	return from


func _add_soul() -> bool:
	_size = _get_size()
	var agents: HordeAgents = _horde.agents
	var index: int = body.get_index()
	var type: int = _BOSS_TYPE
	var full: float = 0.0
	if index != -1:
		type = agents.type_ids[index]
		full = agents.max_healths[index]
		_most = full * _MOST_SHARE
	else:
		full = body.get_boss().health.max_health * _BOSS_BITE_HEALTH
		_most = body.get_boss().health.max_health * _BOSS_MOST_SHARE
	if not _horde.spawn(type, _place):
		return false
	var soul: int = agents.count - 1
	agents.max_healths[soul] = full
	agents.healths[soul] = _HEALTH
	agents.speeds[soul] = 0.0
	agents.damages[soul] = 0.0
	agents.missing[soul] |= _ALL_LIMBS
	_soul = Foe.from_swarm(_horde, soul)
	return true


func _get_size() -> float:
	if body.get_boss() != null:
		return body.get_boss().body_scale
	return _horde.enemy_types[_horde.agents.type_ids[body.get_index()]].body_scale if body.get_index() != -1 else _size


func _get_yaw() -> float:
	if body.get_index() != -1:
		return _horde.agents.yaws[body.get_index()]
	return body.get_boss().get_yaw() if body.is_alive() else rotation.y


func _make_visual() -> MeshInstance3D:
	_look = SoulLook.ghost_material(true)
	_look.set_shader_parameter("body", 0.34)
	_look.set_shader_parameter("outline", 1.0)
	_look.set_shader_parameter("fray", Vector2(-0.2, 0.45))
	_look.set_shader_parameter("arm_swing", 0.25)
	return SoulLook.show(MannequinMesh.build(MannequinSpec.ALL_PARTS, Vector3.ZERO, body.get_body()), _look)
