class_name FrostRing
extends Node3D
## A ring of cold that runs outward and strikes each enemy once as it
## passes: Frost Nova and Absolute Zero.
##
##   var ring: FrostRing = FrostRing.new()
##   ring.hit = make_hit(...)          a hit that freezes
##   ring.reach = 4.0
##   ring.release(self, player)        it starts where the player stands
##   ring.release(self, player, place) or somewhere else
##
## The extras below are all optional.

const _RETURN_SPEED: float = 16.0
const _SPIKE_GAP: float = 0.7
const _SPIKE_TIME: float = 0.34
## The ground breaks open under it, at most this far, and for so many seconds.
const _BROKEN_MOST: float = 6.0
const _BROKEN_TIME: float = 0.3
const _CATCH_BEAT: float = 0.2
const _CATCH_DISTANCE: float = 0.95
const _MAX_CATCHES_PER_BEAT: int = 6
const _KILL_BELOW: float = 0.5

var hit: HitInfo
var reach: float = 3.0
## How fast it runs outward, in m/s.
var speed: float = 20.0
## Seconds that whoever bumps into one the ring froze is Frozen. 0 is off.
var catch_time: float = 0.0
## Seconds after which the ring rushes back. 0 is off. It kills Frozen
## normal enemies below half health and breaks Brittle ice.
var return_after: float = 0.0
## True if Bleeding enemies it freezes grow spikes of red ice. See RedSpikes.
var grows_spikes: bool = false
## Seconds that frost stays on the floor. 0 is off.
var frost_time: float = 0.0

var _player: PlayerController
var _horde: HordeSim
var _radius: float = 0.4
var _age: float = 0.0
var _is_back: bool = false
var _spike_radius: float = 0.8
var _touched: CutOnce = CutOnce.new()
var _returned: Dictionary = {}
## Serials of the enemies the ring froze.
var _carriers: Array[int] = []
var _catch_wait: float = _CATCH_BEAT


func release(source: Node, player: PlayerController, place: Vector3 = Vector3.INF) -> void:
	_player = player
	position = place if place.is_finite() else player.global_position
	Level.of(source).add_child(self)


func _ready() -> void:
	_horde = HordeSim.find(self)
	FrostFx.glint(self, global_position, reach * 2.0)
	FrostFx.chips(self, global_position + Vector3.UP * 0.5)
	FrozenGround.crater(self, global_position, minf(reach, _BROKEN_MOST), _BROKEN_TIME, reach / speed)
	if frost_time > 0.0:
		var sheet: IceSheet = IceSheets.lay(self, global_position, reach, frost_time, hit.source)
		if sheet != null:
			sheet.chill_share = 0.35


func _physics_process(delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	_age += delta
	if _radius < reach and not _is_back:
		_radius = minf(_radius + speed * delta, reach)
		_touched.ring(self, global_position, 0.0, _radius, hit)
		_show_front()
		if _radius >= reach:
			_note_carriers()
	elif catch_time > 0.0 and not _carriers.is_empty():
		_spread(delta)
	if return_after > 0.0 and _age >= return_after:
		_rush_back(delta)
	elif _radius >= reach and return_after <= 0.0 and (catch_time <= 0.0 or _age > hit.status_time):
		queue_free()


func _show_front() -> void:
	while _spike_radius <= _radius:
		IceSpikes.ring(self, global_position, _spike_radius, lerpf(0.35, 1.5, _spike_radius / reach), _SPIKE_TIME)
		_throw_splinters()
		_spike_radius += _SPIKE_GAP


func _throw_splinters() -> void:
	var splinters: ShedBatch = WaterShed.of(self).splinters
	for n in 5:
		var out: Vector3 = WaterFx.around(randf() * TAU)
		splinters.add(global_position + out * _spike_radius + Vector3.UP * 0.5, out * randf_range(2.0, 6.0) + Vector3.UP * randf_range(2.5, 6.0), randf_range(0.1, 0.3), 0.0, global_position.y + 0.05)


func _note_carriers() -> void:
	for index in _horde.status.ice.find_frozen_near(global_position, reach):
		var serial: int = _horde.agents.serials[index]
		if _touched.was_cut(serial):
			_carriers.append(serial)
	if grows_spikes and RedSpikes.of(self) != null:
		RedSpikes.of(self).cover(_carriers)


## Whoever walks into a carrier freezes too. The newly Frozen carry nothing.
func _spread(delta: float) -> void:
	_catch_wait -= delta
	if _catch_wait > 0.0:
		return
	_catch_wait = _CATCH_BEAT
	var ice: IceRules = _horde.status.ice
	var caught: int = 0
	for n in range(_carriers.size() - 1, -1, -1):
		var index: int = _horde.agents.find(_carriers[n])
		if index == -1 or not ice.is_frozen(index):
			_carriers.remove_at(n)
			continue
		var place: Vector3 = _horde.agents.positions[index]
		for other in _horde.query_circle(place, _CATCH_DISTANCE):
			if caught >= _MAX_CATCHES_PER_BEAT:
				return
			if not ice.is_iced(other) and not _touched.was_cut(_horde.agents.serials[other]) and ice.can_freeze(other):
				if ice.freeze(other, catch_time):
					caught += 1
					FrostFx.chips(self, _horde.agents.positions[other] + Vector3.UP * 0.8)


## The ring runs back to wherever the player is now.
func _rush_back(delta: float) -> void:
	if not _is_back:
		_is_back = true
		_spike_radius = _radius
		Sfx.play(&"grasp", -4.0)
	global_position = _player.global_position
	_radius -= _RETURN_SPEED * delta
	if _radius < _spike_radius:
		IceSpikes.ring(self, global_position, maxf(_spike_radius, 0.5), 0.9, 0.05)
		_spike_radius -= _SPIKE_GAP
	var ice: IceRules = _horde.status.ice
	var outer: float = _radius + 1.6
	for index in _horde.query_circle(global_position, outer):
		# Something killed earlier in this loop may have moved the others.
		if index >= _horde.agents.count or not ice.is_iced(index) or _returned.has(_horde.agents.serials[index]):
			continue
		var offset: Vector3 = _horde.agents.positions[index] - global_position
		if Vector2(offset.x, offset.z).length() < _radius - 0.6:
			continue
		_returned[_horde.agents.serials[index]] = true
		if ice.is_brittle(index):
			ice.break_ice(index)
		elif _horde.agents.healths[index] < _horde.agents.max_healths[index] * _KILL_BELOW:
			var blow: HitInfo = FrostShards.weaken(hit, 1.0)
			blow.execute_below = _KILL_BELOW
			_horde.damage_agent(index, blow, -offset.normalized())
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= outer + enemy.radius:
			ice.break_boss_ice(enemy)
	if _radius <= 0.5:
		FrostFx.burst(self, global_position, 1.6)
		queue_free()
