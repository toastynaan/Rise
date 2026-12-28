class_name BossBrain
extends Node
## What the six bosses share: sleeping, waking, walking, choosing the next move
## and the second half of the fight. A boss's own script extends this and says
## what its moves are.
##
## Add as "AI" under a BigEnemy whose Body is a BossRig.
##
## A move is a function that waits in between:
##
##   func _slam() -> void:
##       rig.pose(&"raise", 0.9)
##       await attacks.circle(ahead(4.0), 3.5, 30.0, windup(1.0))
##       rig.strike(&"slam", 0.12)
##       await wait(0.7)
##
## The rules every move keeps:
##   It is always announced: by a pose, and by a mark in the danger colour.
##   After it the boss needs a moment. That is when to hit it.
##   What is low can be jumped over. What is wide can be walked out of.
## Time stands still for wait() while the boss is dead, and goes slower when
## EnemyAttacks.tempo says so.

signal _ticked

@export var move_speed: float = 3.4
@export var wake_range: float = 20.0
## Seconds of walking between two moves, at least and at most.
@export var gap_least: float = 0.7
@export var gap_most: float = 1.6
## The second half begins at this share of its health.
@export var second_at: float = 0.5
## Faster in the second half: its walk, and the waits between moves.
@export var second_pace: float = 1.25
@export var wakes_with: StringName = &"boss_roar"

var enemy: BigEnemy
var rig: BossRig
var player: PlayerController
var attacks: BossAttacks
var is_second: bool = false
## Moves the boss during a move, in m/s. For steps and lunges.
var drive: Vector3 = Vector3.ZERO
## How fast it still turns to the player during a move. 1 is its full speed.
var tracks: float = 0.0
## True while a charge or a leap moves the body by itself.
var moves_itself: bool = false

var _is_awake: bool = false
var _walks: bool = false
var _delta: float = 0.0
var _moves: Array[BossMove] = []
var _last: BossMove
## Only this move, for tests and the training arena.
var _choose_only: BossMove


## Overridden: calls add_move() for each of its moves.
func _set_up() -> void:
	pass


## Overridden: what happens as the second half begins.
func _change() -> void:
	pass


func _ready() -> void:
	enemy = get_parent() as BigEnemy
	rig = enemy.get_node("Body") as BossRig
	player = PlayerController.find(self)
	attacks = BossAttacks.new(self)
	# The parent's own variables are not set yet while its children start.
	(enemy.get_node("Health") as HealthComponent).damaged.connect(func(_amount: float) -> void: wake())
	_set_up()
	if rig.look.poses.has(&"asleep"):
		rig.pose.call_deferred(&"asleep", 0.0)


func _physics_process(delta: float) -> void:
	if player == null or not enemy.is_alive():
		return
	_delta = delta * EnemyAttacks.tempo
	if not _is_awake:
		enemy.hold(_delta)
		if enemy.get_flat_distance_to(player.global_position) <= wake_range:
			wake()
		return
	if _walks:
		enemy.walk_toward(player.global_position, move_speed * get_pace(), _delta)
	elif not moves_itself:
		enemy.velocity.x = drive.x * EnemyAttacks.tempo
		enemy.velocity.z = drive.z * EnemyAttacks.tempo
		enemy.move(_delta)
		if tracks > 0.0:
			enemy.turn(player.global_position - enemy.global_position, _delta, tracks)
	_ticked.emit()


func wake() -> void:
	if _is_awake or not enemy.is_alive():
		return
	_is_awake = true
	GameEvents.boss_awakened.emit(enemy)
	Sfx.play(wakes_with)
	_fight()


# ------------------------------------------------------------- For the moves


## Waits in the boss's own time. Every wait of a move goes through here.
func wait(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		await _ticked
		left -= _delta


## One tick, for moves that do something in each. Returns its length.
func tick() -> float:
	await _ticked
	return _delta


## How long the first warning of a move is. Some powers of the player make it
## longer.
func windup(seconds: float) -> float:
	return seconds + enemy.claim_delay()


func facing() -> Vector3:
	var yaw: float = enemy.get_yaw()
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## A place in front of the boss, or `side` meters to its right.
func ahead(meters: float, side: float = 0.0) -> Vector3:
	var way: Vector3 = facing()
	return enemy.global_position + way * meters + way.cross(Vector3.UP) * side


func to_player() -> Vector3:
	return (player.global_position - enemy.global_position).slide(Vector3.UP).normalized()


func get_gap() -> float:
	return enemy.get_flat_distance_to(player.global_position)


func get_pace() -> float:
	return by_half(1.0, second_pace)


## One number for the first half of the fight, another for the second.
func by_half(first: float, second: float) -> float:
	if is_second:
		return second
	return first


## `half`: 0 for the whole fight, 1 or 2 for one half of it.
func add_move(action: Callable, nearest: float, furthest: float, weight: float = 1.0, half: int = 0) -> void:
	var move: BossMove = BossMove.new()
	move.action = action
	move.nearest = nearest
	move.furthest = furthest
	move.weight = weight
	move.half = half
	_moves.append(move)


# --------------------------------------------------------------- The fight


func _fight() -> void:
	tracks = 1.0
	if rig.look.poses.has(&"roar"):
		rig.pose(&"roar", 0.7)
		GameEvents.camera_shake_requested.emit(0.6)
		await wait(1.3)
	rig.pose(&"idle", 0.5)
	tracks = 0.0
	while true:
		await _stalk()
		if not is_second and enemy.health.get_ratio() <= second_at:
			is_second = true
			rig.set_glow(rig.look.second_glow, 1.5)
			tracks = 0.8
			await _change()
			_settle()
			continue
		_last = _choose()
		if _last == null:
			continue
		await _last.action.call()
		_settle()


## Walks at the player until it is time and some move would reach.
func _stalk() -> void:
	_walks = true
	var left: float = randf_range(gap_least, gap_most) / get_pace()
	var patience: float = 5.0
	while left > 0.0 or (_choose() == null and patience > 0.0):
		await _ticked
		left -= _delta
		patience -= _delta
		if enemy.health.get_ratio() <= second_at and not is_second:
			break
	_walks = false


## A move that fits the distance, but not the one it just did.
func _choose() -> BossMove:
	if _choose_only != null:
		return _choose_only
	var gap: float = get_gap()
	var fitting: Array[BossMove] = _moves.filter(func(move: BossMove) -> bool:
		return move != _last and gap >= move.nearest and gap <= move.furthest and (move.half == 0 or (move.half == 2) == is_second))
	var total: float = 0.0
	for move in fitting:
		total += move.weight
	var pick: float = randf() * total
	for move in fitting:
		pick -= move.weight
		if pick <= 0.0:
			return move
	return null


## Whatever a move left behind is put back.
func _settle() -> void:
	drive = Vector3.ZERO
	tracks = 0.0
	moves_itself = false
	rig.pose(rig.stance, 0.4)


class BossMove:
	extends RefCounted
	var action: Callable
	var nearest: float
	var furthest: float
	var weight: float
	var half: int
