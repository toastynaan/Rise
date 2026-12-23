extends Node
## The brain of the Seal Warden, the floor guardian.
##
## Add as a child of a BigEnemy, named "AI". The BigEnemy must be in the
## group "guardian".
##
## The Warden sleeps until the player comes close or hurts it. Awake, it
## walks at the player and works through `_PATTERN`:
##   Slam    A ring of force spreads across the floor. Jump over it.
##   Charge  A straight rush with a warning line. Running into a wall or
##           a pillar stuns the Warden, which is the time to hurt it.
##   Call    Summons a pack of Crawlers.
## At half health it is enraged: slams send two rings and it charges twice.

enum State { ASLEEP, CHASE, SLAM, CHARGE, CALL, STUNNED }

## The slam reaches this far up. A jump clears it.
const _SLAM_HEIGHT_REACH: float = 1.0
const _PATTERN: Array[State] = [State.SLAM, State.CHARGE, State.SLAM, State.CALL, State.CHARGE]

@export var move_speed: float = 3.4
@export var wake_range: float = 20.0
## Seconds of walking between attacks.
@export var attack_gap: float = 2.2
@export_group("Slam")
@export var slam_windup: float = 1.0
@export var slam_radius: float = 5.0
@export var slam_damage: float = 30.0
@export var ring_damage: float = 20.0
@export var ring_speed: float = 13.0
@export var ring_reach: float = 28.0
@export_group("Charge")
@export var charge_damage: float = 34.0
@export var wall_stun: float = 1.2
@export var pillar_stun: float = 2.0
@export_group("Call")
@export var call_count: int = 30
@export var call_windup: float = 0.8

var _state: State = State.ASLEEP
var _timer: float = 0.0
var _pattern_index: int = 0
var _charges_left: int = 0
var _charge: BossCharge
var _player: PlayerController

@onready var _enemy: BigEnemy = get_parent() as BigEnemy


func _ready() -> void:
	_charge = BossCharge.new(_enemy)
	_charge.speed = 26.0
	_charge.duration = 1.2
	_charge.windup = 1.1
	_charge.width = 3.6
	_charge.damage = charge_damage
	_charge.wall_force = 30.0
	_player = PlayerController.find(self)
	# The parent's own variables are not set yet while its children start.
	(_enemy.get_node("Health") as HealthComponent).damaged.connect(_on_damaged)


func _physics_process(delta: float) -> void:
	if _player == null or not _enemy.is_alive():
		return
	delta *= EnemyAttacks.tempo
	_timer -= delta
	match _state:
		State.ASLEEP:
			_enemy.hold(delta)
			if _enemy.get_flat_distance_to(_player.global_position) <= wake_range:
				_wake()
		State.CHASE:
			_enemy.walk_toward(_player.global_position, move_speed, delta)
			if _timer <= 0.0:
				_start_next_attack()
		State.SLAM:
			_enemy.hold(delta)
			if _timer <= 0.0:
				_land_slam()
		State.CHARGE:
			_tick_charge(delta)
		State.CALL:
			_enemy.hold(delta)
			if _timer <= 0.0:
				_call_pack()
				_chase()
		State.STUNNED:
			_enemy.hold(delta)
			if _timer <= 0.0:
				_chase()


func _is_enraged() -> bool:
	return _enemy.health.get_ratio() <= 0.5


func _wake() -> void:
	if _state != State.ASLEEP:
		return
	GameEvents.boss_awakened.emit(_enemy)
	Sfx.play(&"boss_roar")
	_chase()


func _chase() -> void:
	_state = State.CHASE
	_timer = attack_gap


func _start_next_attack() -> void:
	var attack: State = _PATTERN[_pattern_index]
	_pattern_index = (_pattern_index + 1) % _PATTERN.size()
	_state = attack
	match attack:
		State.SLAM:
			_timer = slam_windup + _enemy.claim_delay()
			Telegraph.circle(Level.of(self), _enemy.global_position, slam_radius, _timer)
		State.CHARGE:
			_charges_left = 1
			if _is_enraged():
				_charges_left = 2
			_charge.begin(_player.global_position)
		State.CALL:
			_timer = call_windup
			Sfx.play(&"boss_roar")


func _land_slam() -> void:
	var origin: Vector3 = _enemy.global_position
	var level: Node = Level.of(self)
	# A jump clears the slam, so its reach upward is short.
	EnemyAttacks.hit_circle(self, origin, slam_radius, slam_damage, _SLAM_HEIGHT_REACH)
	ShockwaveRing.spawn(level, origin, ring_reach, ring_speed, ring_damage, _enemy)
	if _is_enraged():
		ShockwaveRing.spawn(level, origin, ring_reach, ring_speed * 0.6, ring_damage, _enemy)
	GameEvents.camera_shake_requested.emit(0.8)
	Sfx.play(&"blast")
	_chase()


func _tick_charge(delta: float) -> void:
	match _charge.tick(_player, delta):
		BossCharge.Result.BROKE_WALL:
			_stun(pillar_stun)
		BossCharge.Result.HIT_WALL:
			_stun(wall_stun)
		BossCharge.Result.FINISHED:
			_charges_left -= 1
			if _charges_left > 0:
				_charge.begin(_player.global_position)
			else:
				_chase()


func _stun(seconds: float) -> void:
	_state = State.STUNNED
	_timer = seconds


## Spawns Crawlers on open ground around the Warden.
func _call_pack() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	for n in call_count:
		var angle: float = randf() * TAU
		var spot: Vector3 = _enemy.global_position + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(4.0, 9.0)
		if horde.nav.is_walkable_at(spot):
			spot.y = horde.nav.height_at(spot)
			horde.spawn(0, spot)


func _on_damaged(_amount: float) -> void:
	_wake()
