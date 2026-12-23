extends Node3D
## Unstoppable Force, the Kineticist's Mythic step. After three seconds at
## full run the crowd cannot block the player, and light enemies in the way
## are thrown aside. A stop or a hit from a heavy enemy ends it.
##
## Made by ForceTraits while the player has the trait.

const _RUN_UP: float = 3.0
const _RUN_SPEED: float = 5.0
## Shorter than this does not count as a stop: a sharp turn, for example.
const _STOP_TIME: float = 0.25
const _REACH: float = 1.9
const _DAMAGE: float = 30.0
const _FORCE: float = 17.0
const _HEAVY_REACH: float = 2.4

var _run_time: float = 0.0
var _stop_time: float = 0.0
var _shell: MeshInstance3D

@onready var _player: PlayerController = PlayerController.find(self)
@onready var _crowd: PlayerCrowdPush = _player.get_node("CrowdPush")


func _ready() -> void:
	var dome: SphereMesh = SphereMesh.new()
	dome.radius = 1.3
	dome.height = 2.2
	_shell = ForceLook.make_visual(dome, ForceLook.air(0.05, 0.9))
	_shell.visible = false
	add_child(_shell)
	_player.health.damaged.connect(_on_player_hurt)


func _exit_tree() -> void:
	_crowd.is_ignored = false


func is_active() -> bool:
	return _run_time >= _RUN_UP


func _physics_process(delta: float) -> void:
	if _player.get_horizontal_speed() >= _RUN_SPEED:
		_stop_time = 0.0
		var was_active: bool = is_active()
		_run_time += delta
		if is_active() and not was_active:
			ForceFx.burst(self, _player.global_position, 4.0)
			GameEvents.camera_shake_requested.emit(0.3)
			Sfx.play(&"blast", -4.0)
	else:
		_stop_time += delta
		if _stop_time > _STOP_TIME:
			_run_time = 0.0
	_crowd.is_ignored = is_active()
	_shell.visible = is_active()
	if is_active():
		_run_through()


func _run_through() -> void:
	var run: Vector3 = Vector3(_player.velocity.x, 0.0, _player.velocity.z).normalized()
	_shell.global_position = _player.global_position + run * 0.8 + Vector3.UP
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or run == Vector3.ZERO:
		return
	var hit: HitInfo = null
	for index in horde.query_circle(_player.global_position + run * 0.8, _REACH):
		if horde.is_agent_heavy(index) or horde.bodies.has(index, HordeBodies.Flag.FLYING):
			continue
		if hit == null:
			hit = _player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, _FORCE, Schools.School.FORCE)
			hit.throws = true
			hit.lift = 0.45
			hit.impact_damage = hit.damage
			hit.source = &"unstoppable_force"
		var side: Vector3 = horde.get_agent_position(index) - _player.global_position
		side.y = 0.0
		side = (side - run * side.dot(run)).normalized()
		horde.damage_agent(index, hit, (run * 0.6 + side).normalized())
		Sfx.play(&"impact", -8.0)


func _on_player_hurt(_amount: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(_player.global_position) <= _HEAVY_REACH + enemy.radius:
			_run_time = 0.0
	for index in horde.query_circle(_player.global_position, _HEAVY_REACH):
		if horde.is_agent_heavy(index):
			_run_time = 0.0
