class_name BossCharge
extends RefCounted
## One straight charge by a boss: a warning line, then a rush that hurts
## the player on contact, tramples summons in its path and smashes into
## whatever wall it meets.
##
## Owned by a boss's AI script. The AI calls begin() once, then tick()
## every physics tick until it returns a result other than RUNNING.

enum Result { RUNNING, FINISHED, HIT_WALL, BROKE_WALL }

const _TRAMPLE_INTERVAL: float = 0.15

var speed: float = 22.0
## The longest the rush lasts, in seconds.
var duration: float = 0.9
var windup: float = 0.7
var damage: float = 28.0
## How wide the charge is, for the warning line and for hitting the player.
var width: float = 2.4
## How hard the charge hits walls. Breakable walls need at least their
## own `break_force`.
var wall_force: float = 20.0

var _enemy: BigEnemy
var _direction: Vector3 = Vector3.FORWARD
var _windup_left: float = 0.0
var _time_left: float = 0.0
var _has_hit_player: bool = false
var _trample_wait: float = 0.0


func _init(enemy: BigEnemy) -> void:
	_enemy = enemy


## Aims at `target` and shows the warning line.
func begin(target: Vector3) -> void:
	_direction = target - _enemy.global_position
	_direction.y = 0.0
	_direction = _direction.normalized()
	var wait: float = windup + _enemy.claim_delay()
	# The rush ends before a pit, and so does its mark.
	var length: float = _enemy.get_room(_direction, speed * duration)
	_windup_left = wait
	_time_left = length / speed
	_has_hit_player = false
	_enemy.face(_direction)
	Telegraph.line(Level.of(_enemy), _enemy.global_position, _direction, length, width, wait)


func tick(player: PlayerController, delta: float) -> Result:
	if _windup_left > 0.0:
		_windup_left -= delta
		_enemy.velocity = Vector3.ZERO
		_enemy.move(delta)
		return Result.RUNNING

	_time_left -= delta
	_enemy.velocity.x = _direction.x * speed * EnemyAttacks.tempo
	_enemy.velocity.z = _direction.z * speed * EnemyAttacks.tempo
	_enemy.move(delta)
	_try_hit(player)
	_trample(delta)

	if _enemy.is_on_wall():
		var impact: Vector3 = _enemy.global_position + _direction * (_enemy.radius + 1.0)
		var broken: int = Destruction.blast(_enemy.get_tree(), impact, 2.5, wall_force)
		GameEvents.camera_shake_requested.emit(0.7)
		Sfx.play(&"impact")
		if broken > 0:
			return Result.BROKE_WALL
		return Result.HIT_WALL
	if _time_left <= 0.0:
		return Result.FINISHED
	return Result.RUNNING


## Hurts the summons under the boss a few times a second.
func _trample(delta: float) -> void:
	_trample_wait -= delta
	if _trample_wait > 0.0:
		return
	_trample_wait = _TRAMPLE_INTERVAL
	var army: ArmySim = ArmySim.find(_enemy)
	if army != null:
		army.hurt_circle(_enemy.global_position, width * 0.5 + 0.5, damage * EnemyAttacks.damage_scale, Foe.from_boss(_enemy))


func _try_hit(player: PlayerController) -> void:
	if _has_hit_player:
		return
	if RiftCell.blocks(_enemy, _enemy.global_position, player.global_position):
		return
	if EnemyAttacks.is_in_circle(player.global_position, _enemy.global_position, width * 0.5 + 0.5):
		_has_hit_player = true
		EnemyAttacks.strike_player(_enemy, player, damage * EnemyAttacks.damage_scale)
