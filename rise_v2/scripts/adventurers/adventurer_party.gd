class_name AdventurerParty
extends RefCounted
## A party of one to four adventurers on its way down.
##
## Far from the player it is only a point that moves along a path. When the
## player comes near, its members appear as BigEnemies, each with an
## AdventurerLife. When the player is far away again they are put away, and
## keep the health they had left.
##
## It goes from chest to chest and then to the way down. AdventurerParties
## owns it and calls step().

signal ended(party: AdventurerParty)

enum State { TRAVEL, OPENING, LEAVING, GONE }

const _SHOW_RANGE: float = 58.0
const _HIDE_RANGE: float = 82.0
const _PACE: float = 4.4
const _OPEN_SECONDS: float = 2.5
const _ARRIVED: float = 2.6
## Strength gained from each chest, and each minute from fighting unseen.
const _PER_CHEST: float = 0.15
const _PER_MINUTE: float = 0.05
const _MOST_CHESTS: int = 2
## A party without a way to its goal thinks again after this long.
const _THINK_EVERY: float = 3.0

var place: Vector3 = Vector3.ZERO
var strength: float = 1.0
var loot: int = 0
var has_key: bool = false
var state: State = State.TRAVEL
## Those that have a body right now. The first living one leads.
var lives: Array[AdventurerLife] = []

var _owner: Node
var _scenes: Array[PackedScene] = []
var _names: Array[String] = []
## The share of health each member has left. 0 is dead.
var _healths: Array[float] = []
var _has_run: Array[bool] = []
var _path: PackedVector3Array = PackedVector3Array()
var _path_at: int = 0
var _goal_chest: Chest
var _timer: float = 0.0
var _think_wait: float = 0.0


func _init(owner: Node, plan: PartyPlan, start: Vector3, names: Array[String]) -> void:
	_owner = owner
	place = start
	strength = plan.strength
	has_key = plan.has_key
	_scenes = plan.members.duplicate()
	_names = names
	for n in _scenes.size():
		_healths.append(1.0)
		_has_run.append(false)


func step(player: Vector3, delta: float) -> void:
	if state == State.GONE:
		return
	strength += _PER_MINUTE * delta / 60.0
	var gap: float = place.distance_to(player)
	if lives.is_empty() and gap < _SHOW_RANGE:
		_appear()
	elif not lives.is_empty() and gap > _HIDE_RANGE:
		_put_away()
	if not lives.is_empty():
		place = lives[0].enemy.global_position
	_travel(delta)


func has_bodies() -> bool:
	return not lives.is_empty()


func get_living_count() -> int:
	return _healths.filter(func(share: float) -> bool: return share > 0.0).size()


## Where the party is heading right now, for the leader.
func get_waypoint() -> Vector3:
	if _path_at >= _path.size():
		return place
	return _path[_path_at]


func is_waiting() -> bool:
	return state == State.OPENING or _path_at >= _path.size()


## Takes every body off the floor and ends the party.
func leave() -> void:
	for life in lives:
		BlastRing.spawn(Level.of(_owner), life.enemy.global_position, 3.0)
		life.enemy.queue_free()
	lives.clear()
	_end()


func _travel(delta: float) -> void:
	if state == State.OPENING:
		_timer -= delta
		if _timer <= 0.0:
			_take_chest()
		return
	if _path_at >= _path.size():
		_think_wait -= delta
		if _think_wait <= 0.0:
			_think_wait = _THINK_EVERY
			_choose_goal()
		return
	var target: Vector3 = _path[_path_at]
	if lives.is_empty():
		place = place.move_toward(target, _PACE * delta)
	if Vector2(place.x - target.x, place.z - target.z).length() < _ARRIVED:
		_path_at += 1
		if _path_at >= _path.size():
			_arrive()


func _choose_goal() -> void:
	_goal_chest = null
	if loot < _MOST_CHESTS:
		_goal_chest = _find_chest()
	var goal: Vector3 = (_owner as AdventurerParties).get_way_down()
	state = State.LEAVING
	if _goal_chest != null:
		goal = _goal_chest.global_position
		state = State.TRAVEL
	_path = WorldPaths.find(_owner).get_path_between(place, goal)
	_path_at = 0


## The nearest chest that nobody has opened and that can be walked to.
func _find_chest() -> Chest:
	var best: Chest = null
	for node in _owner.get_tree().get_nodes_in_group(Chest.GROUP):
		var chest: Chest = node as Chest
		if best != null and place.distance_to(chest.global_position) >= place.distance_to(best.global_position):
			continue
		var path: PackedVector3Array = WorldPaths.find(_owner).get_path_between(place, chest.global_position)
		if not path.is_empty() and path[-1].distance_to(chest.global_position) < _ARRIVED:
			best = chest
	return best


func _arrive() -> void:
	if state == State.LEAVING:
		if (_owner as AdventurerParties).may_go_down():
			(_owner as AdventurerParties).note_gone_down(self)
			leave()
		return
	if is_instance_valid(_goal_chest):
		state = State.OPENING
		_timer = _OPEN_SECONDS


func _take_chest() -> void:
	state = State.TRAVEL
	if not is_instance_valid(_goal_chest) or _goal_chest.global_position.distance_to(place) > _ARRIVED * 3.0:
		return
	_goal_chest.take_away()
	loot += 1
	strength += _PER_CHEST
	for life in lives:
		life.enemy.health.heal(life.enemy.health.max_health * 0.3)


func _appear() -> void:
	for n in _scenes.size():
		if _healths[n] <= 0.0:
			continue
		var angle: float = TAU * n / _scenes.size()
		var spot: Vector3 = place + Vector3(cos(angle), 0.0, sin(angle)) * 2.2 * minf(n, 1.0)
		if not HordeSim.find(_owner).nav.is_walkable_at(spot):
			spot = place
		spot.y = HordeSim.find(_owner).nav.height_at(spot)
		var life: AdventurerLife = AdventurerLife.spawn(_owner, self, _scenes[n], spot, _names[n])
		life.number = n
		life.has_run = _has_run[n]
		life.enemy.health.set_max_health(life.enemy.health.max_health * strength * Ascent.plan.boss_health)
		life.enemy.health.set_ratio(_healths[n])
		life.enemy.died.connect(_on_member_died.bind(life))
		lives.append(life)


func _put_away() -> void:
	for life in lives:
		_healths[life.number] = life.enemy.health.get_ratio()
		_has_run[life.number] = life.has_run
		life.enemy.queue_free()
	lives.clear()
	_path = PackedVector3Array()


func _on_member_died(enemy: BigEnemy, life: AdventurerLife) -> void:
	var was_leader: bool = lives[0] == life
	_healths[life.number] = 0.0
	lives.erase(life)
	if get_living_count() == 0:
		_drop_loot(enemy.global_position)
		_end()
	elif was_leader:
		for other in lives:
			other.lose_heart()


func _drop_loot(at: Vector3) -> void:
	var level: Node = Level.of(_owner)
	for n in loot + 1:
		Chest.spawn(level, _on_ground(at + Vector3(n * 2.6, 0.0, 0.0)))
	if has_key:
		KeyDrop.spawn(level, _on_ground(at + Vector3(0.0, 0.0, 2.4)))


func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, HordeSim.find(_owner).nav.height_at(at), at.z)


func _end() -> void:
	state = State.GONE
	ended.emit(self)
