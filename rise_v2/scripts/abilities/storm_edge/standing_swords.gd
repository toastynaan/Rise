class_name StandingSwords
extends Node3D
## Swords of lightning that fell from the sky and stand in the floor. When
## the player runs past one it flies at the closest enemy behind them.
##
##   StandingSwords.of(self).drop(place, hit, 4.0)
##
## `hit` is what it deals when it flies. At most MOST stand at once: a new
## one takes the place of the oldest. Swordfall and Heaven's Verdict use it.

const MOST: int = 8
const _GROUP: String = "standing_swords"
const _SIZE: float = 1.7
const _FALL_TIME: float = 0.1
const _FALL_FROM: float = 7.0
## Two swords never stand closer than this.
const _GAP: float = 0.7
const _PASS_REACH: float = 2.6
const _SEEN_REACH: float = 5.0
const _HUNT_REACH: float = 16.0
const _SPEED: float = 32.0
const _MOST_FLIGHT: float = 1.2
const _FADE_TIME: float = 0.3
const _HEIGHT: float = 1.15


class Sword:
	var place: Vector3
	var hit: HitInfo
	var time_left: float
	var age: float = 0.0
	var lean: Vector3
	## The player has seen it ahead of them.
	var was_ahead: bool = false
	## Set once it flies.
	var target: Foe
	var way: Vector3 = Vector3.DOWN


## Swords that have flown since the level began.
var flown_count: int = 0

var _swords: Array[Sword] = []
var _batch: MultiMesh


static func of(source: Node) -> StandingSwords:
	var swords: StandingSwords = source.get_tree().get_first_node_in_group(_GROUP) as StandingSwords
	if swords == null:
		swords = StandingSwords.new()
		Level.of(source).add_child(swords)
	return swords


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_batch = StormSteel.make_batch(self, MOST * 2)


func count_standing() -> int:
	var count: int = 0
	for sword in _swords:
		count += int(sword.target == null)
	return count


func drop(place: Vector3, hit: HitInfo, seconds: float) -> void:
	for sword in _swords:
		if sword.target == null and sword.place.distance_to(place) < _GAP:
			sword.time_left = maxf(sword.time_left, seconds)
			sword.hit = hit
			return
	if count_standing() >= MOST:
		for n in _swords.size():
			if _swords[n].target == null:
				_swords.remove_at(n)
				break
	var made: Sword = Sword.new()
	made.place = place
	made.hit = hit
	made.time_left = seconds
	made.lean = Vector3(randf_range(-0.22, 0.22), -1.0, randf_range(-0.22, 0.22)).normalized()
	_swords.append(made)


func _physics_process(delta: float) -> void:
	if _swords.is_empty():
		return
	var player: PlayerController = PlayerController.find(self)
	for n in range(_swords.size() - 1, -1, -1):
		var sword: Sword = _swords[n]
		sword.age += delta
		sword.time_left -= delta
		if sword.target != null:
			if _fly(sword, delta):
				_swords.remove_at(n)
		elif sword.time_left <= 0.0:
			_swords.remove_at(n)
		elif player != null:
			_watch(sword, player)


## Lets it go once the player has run past it.
func _watch(sword: Sword, player: PlayerController) -> void:
	if not PassedEnemies.is_running(player):
		return
	var heading: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	var offset: Vector3 = sword.place - player.global_position
	offset.y = 0.0
	if offset.dot(heading) > 0.0:
		sword.was_ahead = sword.was_ahead or offset.length() < _SEEN_REACH
		return
	if not sword.was_ahead or offset.length() > _PASS_REACH:
		return
	var target: Foe = LightningTargets.nearest(self, player.global_position, _HUNT_REACH, {}, false, -heading)
	if target == null:
		return
	sword.target = target
	sword.time_left = _MOST_FLIGHT
	sword.place += Vector3.UP * _HEIGHT
	flown_count += 1
	LightningFx.sparks(self, sword.place)
	Sfx.play(&"dash", -12.0)


## True when it has struck or lost its target.
func _fly(sword: Sword, delta: float) -> bool:
	if sword.time_left <= 0.0 or not sword.target.is_alive():
		LightningFx.sparks(self, sword.place)
		return true
	var goal: Vector3 = sword.target.get_position() + Vector3.UP * _HEIGHT
	var gap: Vector3 = goal - sword.place
	var from: Vector3 = sword.place
	if gap.length() > 0.01:
		sword.way = gap.normalized()
	if gap.length() > _SPEED * delta:
		sword.place += sword.way * _SPEED * delta
		LightningBolts.draw(self, from - sword.way * 1.2, sword.place, 0.16, 0.16, 0.0)
		return false
	var flat: Vector3 = Vector3(sword.way.x, 0.0, sword.way.z).normalized()
	sword.target.strike(sword.hit, flat)
	SearingEdgeRule.leave(self, goal - flat * 1.5, goal + flat * 1.5, sword.hit)
	SlashFlash.along(Level.of(self), goal, flat, 3.0, 0.08, Schools.School.LIGHTNING)
	LightningFx.sparks(self, goal)
	Sfx.play(&"slash", -8.0)
	return true


func _process(_delta: float) -> void:
	var shown: int = 0
	for sword in _swords:
		var at: Vector3 = sword.place
		var way: Vector3 = sword.way
		var size: float = _SIZE
		if sword.target == null:
			# It comes down with the bolt, and shrinks away at the end.
			var above: float = maxf(1.0 - sword.age / _FALL_TIME, 0.0) * _FALL_FROM
			way = sword.lean
			size *= clampf(sword.time_left / _FADE_TIME, 0.05, 1.0)
			at += Vector3.UP * above - way * size * 0.72
		_batch.set_instance_transform(shown, StormSteel.aim(way, at, size))
		shown += 1
	_batch.visible_instance_count = shown
