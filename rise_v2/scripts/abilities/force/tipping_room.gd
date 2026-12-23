extends Node3D
## Which Way Is Down, the Telekinetic's Mythic step. Every 30 seconds the
## room tips toward where the camera looks. Light enemies fall that way
## until they meet a wall. Heavy ones slide half as far. Bosses stand firm
## and are hit by what falls on them.
##
## Made by ForceTraits while the player has the trait.

const _EVERY: float = 30.0
const _WARNING: float = 1.0
const _TIP_TIME: float = 2.0
const _REACH: float = 20.0
const _TOP_SPEED: float = 17.0
const _HOVER: float = 0.9
const _WALL_DAMAGE: float = 45.0
const _BOSS_DAMAGE: float = 20.0
const _BOSS_HIT_GAP: float = 0.2
## The most falling bodies counted against a boss in one hit.
const _MAX_ON_BOSS: int = 8
const _ARROWS: int = 3

enum State { WAITING, WARNING, TIPPING }

var _state: State = State.WAITING
var _time_left: float = _EVERY
var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 0.0
var _boss_wait: float = 0.0
## Serials of the enemies that still fall, and those that met a wall.
var _falling: Dictionary = {}
var _stopped: Dictionary = {}
var _arrow: Node3D

@onready var _player: PlayerController = PlayerController.find(self)


## Skips the wait. For the tests.
func tip_now() -> void:
	_state = State.WAITING
	_time_left = 0.0


func _physics_process(delta: float) -> void:
	_time_left -= delta
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	match _state:
		State.WAITING:
			if _time_left <= 0.0:
				_state = State.WARNING
				_time_left = _WARNING
				_show_arrow()
				Sfx.play(&"well")
		State.WARNING:
			# The player can still turn the view to aim.
			_direction = SkillAim.get_flat_direction(_player)
			_aim_arrow()
			if _time_left <= 0.0:
				_start()
		State.TIPPING:
			_tip(horde, delta)
			if _time_left <= 0.0:
				_state = State.WAITING
				_time_left = _EVERY - _WARNING - _TIP_TIME


func _start() -> void:
	_state = State.TIPPING
	_time_left = _TIP_TIME
	_speed = 4.0
	_falling.clear()
	_stopped.clear()
	if _arrow != null:
		_arrow.queue_free()
		_arrow = null
	GameEvents.camera_shake_requested.emit(0.8)
	Sfx.play(&"blast")


func _tip(horde: HordeSim, delta: float) -> void:
	var agents: HordeAgents = horde.agents
	_speed = minf(_speed + 20.0 * delta, _TOP_SPEED)
	var damage: float = _player.offense.make_hit(HitInfo.Kind.BLUNT, _WALL_DAMAGE, 0.0, Schools.School.FORCE).damage
	for index in horde.query_circle(_player.global_position, _REACH):
		var serial: int = agents.serials[index]
		if _stopped.has(serial) or agents.throw_marks[index] & (ForceThrows.Mark.CARRIED | ForceThrows.Mark.WAITING):
			continue
		if horde.is_agent_heavy(index):
			agents.knock_x[index] = _direction.x * _speed * 0.5
			agents.knock_z[index] = _direction.z * _speed * 0.5
			continue
		if not _falling.has(serial):
			_falling[serial] = true
			horde.bodies.hang(index, _HOVER * randf_range(0.6, 1.8), _time_left + 0.05, damage, &"which_way_is_down")
			agents.impact_radii[index] = 0.0
		elif _speed > 9.0 and agents.knock_x[index] * _direction.x + agents.knock_z[index] * _direction.z < _speed * 0.3:
			# The wall took its speed. It falls no further.
			_stopped[serial] = true
			if not horde.bodies.force.is_pinned(serial):
				agents.hold_times[index] = minf(agents.hold_times[index], 0.05)
			continue
		if horde.bodies.has(index, HordeBodies.Flag.HANGING):
			agents.knock_x[index] = _direction.x * _speed
			agents.knock_z[index] = _direction.z * _speed
	_boss_wait -= delta
	if _boss_wait <= 0.0:
		_boss_wait = _BOSS_HIT_GAP
		_hit_bosses(horde)


func _hit_bosses(horde: HordeSim) -> void:
	for enemy in Hits.get_big_enemies(self):
		var bodies: int = 0
		for index in horde.query_circle(enemy.global_position, enemy.radius + 1.0):
			if horde.bodies.has(index, HordeBodies.Flag.HANGING):
				bodies += 1
		if bodies > 0:
			var hit: HitInfo = _player.offense.make_hit(HitInfo.Kind.BLUNT, _BOSS_DAMAGE * mini(bodies, _MAX_ON_BOSS), 0.0, Schools.School.FORCE)
			hit.source = &"which_way_is_down"
			enemy.take_hit(hit, _direction)


## Three arrowheads above the crowd that point the way the room will tip.
func _show_arrow() -> void:
	_arrow = Node3D.new()
	add_child(_arrow)
	var head: PrismMesh = PrismMesh.new()
	head.size = Vector3(4.0, 2.4, 0.05)
	for n in _ARROWS:
		var visual: MeshInstance3D = ForceLook.make_visual(head, ForceLook.glow(0.25 + 0.2 * n))
		visual.rotation.x = -PI * 0.5
		visual.position = Vector3(0.0, 2.7, -3.0 - n * 2.6)
		_arrow.add_child(visual)
	_aim_arrow()


func _aim_arrow() -> void:
	if _arrow != null:
		_arrow.global_position = _player.global_position
		_arrow.rotation.y = atan2(-_direction.x, -_direction.z)
