class_name HollowShells
extends Node3D
## Hollow shells of ice that a limited number of enemies take for the player.
## Normal enemies near turn on the nearest shell and freeze to it. When time is
## up all shells shatter and hurt everyone who is stuck.
##
##   var shells: HollowShells = HollowShells.new()
##   shells.places = [place]
##   shells.hit = hit                what the shattering does
##   shells.stand(self)
##
## The rest is optional. Who is led away counts as lost (see LostEnemies), so at
## most 40 enemies are, and one that has found the player again is safe from it
## for three seconds. An enemy that cannot be Frozen yet ignores the shells. A
## heavy enemy or boss that touches one turns Brittle and goes on.

signal shattered(places: Array[Vector3])

const _TOUCH: float = 1.0
const _HEAVY_TOUCH: float = 1.5
## Lost enemies walk at half speed. These do not dawdle.
const _HURRY: float = 1.9
const _LOOK_GAP: int = 6
const _HOLD_AFTER: float = 0.25
const _BURST_RADIUS: float = 1.7
## A shell takes this long to set. Before that the player's hits do not break it.
const _SET_TIME: float = 1.0
const _RISE: float = 0.12
const _SPLINTERS: int = 8
const _SPLINTER_WORTH: float = 0.4
const _KING_RADIUS: float = 8.0
const _KING_SIZE: float = 2.0
const _KING_FREEZE: float = 2.5

var places: Array[Vector3] = []
var hit: HitInfo
## Seconds they stand.
var time_left: float = 3.0
## How many enemies they fool, and how near those must be to a shell.
var most: int = 20
var reach: float = 4.0
## True if a hit of the player on somebody who is stuck shatters them all.
var breaks_on_hit: bool = false
## Flying Splinters: a hit for the splinters. Null without.
var splinter_hit: HitInfo
## The Empty King: which place is his, and what he does. -1 without.
var king: int = -1
var king_hit: HitInfo

## Serials of those who are on their way, and of those who are stuck.
var lured: Dictionary = {}
var stuck: Dictionary = {}

var _age: float = 0.0
var _is_struck: bool = false
var _touched: Dictionary = {}
var _looks: Array[Node3D] = []
var _horde: HordeSim


func stand(source: Node) -> void:
	Level.of(source).add_child(self)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	if breaks_on_hit:
		_horde.status.marks.damage_listeners.append(_on_damage)
	var player: PlayerController = PlayerController.find(self)
	for n in places.size():
		var size: float = _KING_SIZE if n == king else 1.0
		var look: Node3D = HollowLook.shell(size, n == king)
		add_child(look)
		look.global_position = places[n]
		look.rotation.y = player.get_node("VisualRoot").global_rotation.y if n == 0 else randf() * TAU
		_looks.append(look)
		FrostFx.ring(self, places[n], 1.6 * size)
		FrostFx.mist(self, places[n], 1.2)
	Sfx.play(&"spell", -5.0)
	Sfx.play(&"breach", -14.0)


func _exit_tree() -> void:
	if is_instance_valid(_horde):
		_horde.status.marks.damage_listeners.erase(_on_damage)


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	if time_left <= 0.0 or (_is_struck and _age >= _SET_TIME):
		_shatter()
		return
	if Engine.get_physics_frames() % _LOOK_GAP == 0:
		_lure()
	_lead()
	_touch_tough_ones()


func _process(_delta: float) -> void:
	var share: float = smoothstep(0.0, _RISE, _age)
	for n in _looks.size():
		var size: float = _KING_SIZE if n == king else 1.0
		# A tremor just before the end.
		var shiver: float = 0.02 * sin(_age * 70.0) * smoothstep(0.5, 0.0, time_left)
		_looks[n].scale = Vector3(size, size * maxf(share, 0.05), size)
		_looks[n].global_position = places[n] + Vector3(shiver, 0.0, -shiver)


## Whoever is near and can be fooled, up to the limit.
func _lure() -> void:
	for place in places:
		for index in _horde.query_circle(place, reach):
			if lured.size() + stuck.size() >= most:
				return
			var serial: int = _horde.agents.serials[index]
			if lured.has(serial) or stuck.has(serial) or not _can_be_fooled(index):
				continue
			if not _horde.lost.lose(index, time_left):
				continue
			lured[serial] = true
			var aegis: AegisRules = AegisRules.find(self)
			if aegis != null:
				aegis.set_pace(index, _HURRY, time_left)


func _can_be_fooled(index: int) -> bool:
	var ice: IceRules = _horde.status.ice
	return not _horde.is_agent_heavy(index) and not ice.is_frozen(index) and ice.can_freeze(index)


## Points the lost ones at the nearest shell, and freezes those who reach it.
func _lead() -> void:
	var agents: HordeAgents = _horde.agents
	for serial: int in lured.keys():
		var index: int = agents.find(serial)
		if index == -1 or not _horde.lost.is_lost(index):
			lured.erase(serial)
			continue
		var place: Vector3 = agents.positions[index]
		var goal: Vector3 = _get_nearest(place)
		var way: Vector3 = RiftSpots.flat(goal - place)
		if way.length() > _get_touch(goal):
			agents.wander_yaws[index] = atan2(-way.x, -way.z)
			continue
		lured.erase(serial)
		if _horde.status.ice.freeze(index, time_left + _HOLD_AFTER):
			stuck[serial] = true
			FrostFx.chips(self, place.lerp(goal, 0.5) + Vector3.UP * 1.1)


func _get_touch(place: Vector3) -> float:
	return _TOUCH * (1.5 if king != -1 and place == places[king] else 1.0)


func _get_nearest(from: Vector3) -> Vector3:
	var best: Vector3 = places[0]
	for place in places:
		if RiftSpots.flat_distance(from, place) < RiftSpots.flat_distance(from, best):
			best = place
	return best


func _touch_tough_ones() -> void:
	var ice: IceRules = _horde.status.ice
	for place in places:
		for index in _horde.query_circle(place, _HEAVY_TOUCH):
			var serial: int = _horde.agents.serials[index]
			if _horde.is_agent_heavy(index) and not _touched.has(serial):
				_touched[serial] = true
				ice.make_brittle(index, IceRules.MAX_FREEZE)
		for enemy in Hits.get_big_enemies(self):
			var key: int = -enemy.get_instance_id()
			if not _touched.has(key) and enemy.get_flat_distance_to(place) <= enemy.radius + _TOUCH:
				_touched[key] = true
				ice.make_boss_brittle(enemy, IceRules.MAX_FREEZE)


## In the middle of a hit, so this only takes a note.
func _on_damage(index: int, blow: HitInfo, _amount: float) -> void:
	if not blow.is_secondary and stuck.has(_horde.agents.serials[index]):
		_is_struck = true


func _shatter() -> void:
	var ice: IceRules = _horde.status.ice
	for serial: int in stuck:
		var index: int = _horde.agents.find(serial)
		if index == -1:
			continue
		var place: Vector3 = _horde.agents.positions[index]
		_horde.damage_agent(index, hit, RiftSpots.flat(place - _get_nearest(place)).normalized())
		if _horde.agents.healths[index] > 0.0:
			ice.thaw(index)
	for serial: int in lured:
		var index: int = _horde.agents.find(serial)
		if index != -1 and _horde.agents.lost_times[index] > 0.0:
			_horde.agents.lost_times[index] = 0.01
	for n in places.size():
		_burst(n)
	Sfx.play(&"breach", -3.0)
	GameEvents.camera_shake_requested.emit(0.3)
	shattered.emit(places)
	queue_free()


func _burst(n: int) -> void:
	var place: Vector3 = places[n]
	var size: float = _KING_SIZE if n == king else 1.0
	for m in 3:
		IceShatter.throw(self, place + Vector3.UP * (0.5 + 0.55 * m) * size, 4, Vector3.UP * 3.0, 0.5 * size)
	FrostFx.burst(self, place, _BURST_RADIUS * size)
	if splinter_hit != null:
		_throw_splinters(place)
	if n == king and king_hit != null:
		Hits.circle(self, place, _KING_RADIUS, king_hit)
		for index in _horde.query_circle(place, _KING_RADIUS):
			_horde.status.ice.freeze(index, _KING_FREEZE)
		FrostFx.ring(self, place, _KING_RADIUS)
		IceSpikes.ring(self, place, _KING_RADIUS * 0.55, 1.1, 0.35)
		IceSpikes.ring(self, place, _KING_RADIUS * 0.95, 0.9, 0.35)
		Sfx.play(&"blast", -4.0)


func _throw_splinters(place: Vector3) -> void:
	var shards: FrostShards = FrostShards.find(self)
	var turn: float = randf() * TAU
	for n in _SPLINTERS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / _SPLINTERS)
		var shard: FrostShard = shards.fly(place + Vector3.UP * 1.1 + way * 0.4, way, splinter_hit)
		if shard != null:
			shard.pierce = 12
			shard.size = 2.2
			shard.speed = 22.0
			shard.range_left = 8.0


## Sets what the class steps of the Frostguard add to any shell.
func add_class_steps(player: PlayerController) -> void:
	if not player.traits.has(&"flying_splinters"):
		return
	splinter_hit = player.offense.make_hit(HitInfo.Kind.BLUNT, hit.damage * _SPLINTER_WORTH / player.stats.get_damage_multiplier(Schools.School.FROST), 2.0, Schools.School.FROST)
	splinter_hit.source = &"flying_splinters"
	splinter_hit.is_secondary = true
	player.offense.add_status(splinter_hit, Status.Kind.CHILLED, 3.0, 0.4)
