extends Node
## The brain of the Mage, an adventurer mini-boss.
##
## Add as a child of a BigEnemy, named "AI".
##
## The Mage stays at range and marks circles on the ground that explode
## after a delay: one on the player, one where the player is heading, the
## rest nearby. Its spells pass through walls. Once per fight, when hurt
## or cornered, it blinks to the far side of the room.

enum State { MOVE, CAST }

@export var move_speed: float = 4.6
## The Mage walks closer when the player is further away than this.
@export var max_range: float = 22.0
@export_group("Spell")
@export var circles: int = 3
@export var circle_radius: float = 3.2
@export var circle_delay: float = 1.3
@export var circle_damage: float = 20.0
@export var cast_time: float = 0.5
@export var cast_cooldown: float = 3.0
## How far ahead of a moving player the second circle lands, in seconds.
@export var lead_time: float = 0.9
@export_group("Blink")
## The Mage blinks when its health falls to this share, or when the
## player comes within `blink_range`.
@export_range(0.0, 1.0) var blink_health: float = 0.5
@export var blink_range: float = 4.5

var _state: State = State.MOVE
var _timer: float = 0.0
var _cast_wait: float = 2.5
var _has_blinked: bool = false
var _player: PlayerController

@onready var _enemy: BigEnemy = get_parent() as BigEnemy


func _ready() -> void:
	_player = PlayerController.find(self)


func _physics_process(delta: float) -> void:
	if _player == null or not _enemy.is_alive():
		return
	delta *= EnemyAttacks.tempo
	_cast_wait -= delta
	var distance: float = _enemy.get_flat_distance_to(_player.global_position)
	if not _has_blinked and (distance <= blink_range or _enemy.health.get_ratio() <= blink_health):
		_blink()
		return
	match _state:
		State.MOVE:
			if _cast_wait <= 0.0 and distance <= max_range:
				_state = State.CAST
				_timer = cast_time + _enemy.claim_delay()
			elif distance > max_range:
				_enemy.walk_toward(_player.global_position, move_speed, delta)
			else:
				_face_player()
				_enemy.hold(delta)
		State.CAST:
			_face_player()
			_enemy.hold(delta)
			_timer -= delta
			if _timer <= 0.0:
				_cast()


## Stops the spell it is preparing. See BigEnemy.interrupt().
func interrupt() -> bool:
	if _state != State.CAST:
		return false
	_cast_wait = cast_cooldown
	_state = State.MOVE
	return true


func _cast() -> void:
	var level: Node = Level.of(self)
	var target: Vector3 = _player.global_position
	var heading: Vector3 = _player.velocity
	heading.y = 0.0
	for n in circles:
		var center: Vector3 = target
		if n == 1:
			center += heading * lead_time
		elif n > 1:
			var angle: float = randf() * TAU
			center += Vector3(cos(angle), 0.0, sin(angle)) * randf_range(3.5, 6.5)
		center.y = _get_ground_height(center)
		HazardCircle.spawn(level, RiftCell.stop(self, _enemy.global_position, center), circle_radius, circle_delay, circle_damage).striker = _enemy
	Sfx.play(&"spell", -4.0)
	_cast_wait = cast_cooldown
	_state = State.MOVE


## Jumps to open ground far from the player.
func _blink() -> void:
	_has_blinked = true
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var spot: Vector3 = horde.find_spot()
	if not spot.is_finite():
		return
	BlastRing.spawn(Level.of(self), _enemy.global_position, 2.5)
	_enemy.global_position = spot
	_enemy.reset_physics_interpolation()
	BlastRing.spawn(Level.of(self), spot, 2.5)
	Sfx.play(&"spell", -2.0)
	_cast_wait = 1.0


func _face_player() -> void:
	var direction: Vector3 = _player.global_position - _enemy.global_position
	direction.y = 0.0
	_enemy.face(direction)


func _get_ground_height(position: Vector3) -> float:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return position.y
	return horde.nav.height_at(position)
