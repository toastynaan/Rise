class_name BlizzardStorm
extends Node3D
## A storm of ice and snow. It trails behind the player as if on a rope:
## it only moves when the rope is tight, so it swings when they circle.
##
## Made by the Blizzard ability, which sets the values and may change them
## while it blows.

const _BEAT: float = 0.5
const _DRIFT_GAP: float = 1.6
## The crowd may push a player who stands still.
const _STILL_SPEED: float = 7.0
const _STILL_AFTER: float = 0.35
const _CATCH_UP_SPEED: float = 11.0
const _BLOCK_BEAT: float = 0.8
const _BLOCK_WIDTH: float = 1.2
const _BLOCK_BURST: float = 1.9
const _FREEZE_AFTER: float = 2.0
## Whole Winter hurts a fifth of the crowd on each of its small beats.
const _SLICES: int = 5
const _WIDE_BEAT: float = 0.2
const _COLDEST: int = 10

var player: PlayerController
var time_left: float = 6.0
var is_endless: bool = false
var radius: float = 3.5
var rope: float = 7.0
## Dealt on every beat. It carries the Chill.
var hit: HitInfo
## Seconds that an enemy is Frozen after two seconds in the storm. 0 is off.
var freeze_time: float = 0.0
## Above 0: blocks of ice that fall at the toughest, and their hit.
var blocks: int = 0
var block_hit: HitInfo
## Seconds that deep snow stays where the storm has been. 0 is off.
var drift_time: float = 0.0
## Seconds that smooth ice stays where the storm has been. 0 is off. See
## IceSlides.RINK.
var rink_time: float = 0.0
## Summons inside cannot be hit. See IcePlates.shelter().
var hides_army: bool = false
## Red snow: spikes of red ice inside do not melt, and new ones grow. See
## RedSpikes.
var is_red: bool = false
## It closes around a player who stands still.
var finds_the_still: bool = false
## Above 0: snow falls on everything this close to the player.
var winter_radius: float = 0.0
var winter_hit: HitInfo

var _horde: HordeSim
var _beat_wait: float = 0.0
var _block_wait: float = 0.3
var _wide_wait: float = 0.0
var _slice: int = 0
var _winter_wait: float = 1.0
var _still_for: float = 0.0
var _is_closed: bool = false
var _drift_from: Vector3 = Vector3.INF
var _drift_age: float = 0.0
var _rink_from: Vector3 = Vector3.INF
var _rink_age: float = 0.0
## Seconds in the storm, by serial.
var _exposure: Dictionary = {}
var _look: BlizzardLook
var _floor: IceSheet


func release(source: Node, place: Vector3) -> void:
	Level.of(source).add_child(self)
	global_position = place
	reset_physics_interpolation()


func _ready() -> void:
	_horde = HordeSim.find(self)
	_look = BlizzardLook.new()
	_look.is_red = is_red
	add_child(_look)


## True while it is around the player.
func is_closed() -> bool:
	return _is_closed


func _physics_process(delta: float) -> void:
	time_left -= delta
	if _horde == null or (time_left <= 0.0 and not is_endless):
		_look.leave_behind()
		if _floor != null:
			_floor.time_left = minf(_floor.time_left, 0.6)
		queue_free()
		return
	_follow(delta)
	if is_red and RedSpikes.of(self) != null:
		RedSpikes.of(self).snow_on(global_position, radius, delta)
	if hides_army and IcePlates.of(self) != null:
		IcePlates.of(self).shelter(global_position, radius)
	_look.set_storm(radius, _is_closed, winter_radius, player.global_position)
	_keep_floor()
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat_wait = _BEAT
		_beat()
	if blocks > 0:
		_block_wait -= delta
		if _block_wait <= 0.0:
			_block_wait = _BLOCK_BEAT
			_drop_blocks()
	if winter_radius > 0.0:
		_run_winter(delta)


func _follow(delta: float) -> void:
	_still_for = _still_for + delta if player.get_move_direction().length() < 0.1 and player.get_horizontal_speed() < _STILL_SPEED else 0.0
	var offset: Vector3 = global_position - player.global_position
	offset.y = 0.0
	var is_called: bool = finds_the_still and _still_for > _STILL_AFTER
	if is_called:
		offset = offset.move_toward(Vector3.ZERO, _CATCH_UP_SPEED * delta)
	else:
		offset = offset.limit_length(rope)
	_is_closed = is_called and offset.length() < 0.5
	global_position = player.global_position + offset
	global_position.y = _horde.nav.height_at(global_position)
	_drift_age += delta
	if drift_time > 0.0 and (_drift_age > drift_time * 0.6 or _drift_from.distance_to(global_position) > _DRIFT_GAP):
		_drift_from = global_position
		_drift_age = 0.0
		var snow: IceSheet = IceSheets.lay(self, global_position, radius * 0.95, drift_time, hit.source, IceSheet.Look.SNOW)
		if snow != null:
			snow.chill_share = 0.5
	_rink_age += delta
	if rink_time > 0.0 and (_rink_age > rink_time * 0.6 or _rink_from.distance_to(global_position) > _DRIFT_GAP):
		_rink_from = global_position
		_rink_age = 0.0
		IceSheets.lay(self, global_position, radius * 0.95, rink_time, IceSlides.RINK, IceSheet.Look.ICE)


## Rime lies under the storm and moves with it.
func _keep_floor() -> void:
	if drift_time > 0.0:
		return
	if _floor == null or not _floor.is_solid():
		_floor = IceSheets.lay(self, global_position, radius, 1.0, hit.source)
	if _floor != null:
		_floor.position = global_position
		_floor.radius = radius
		_floor.time_left = maxf(_floor.time_left, 0.7)
		_floor.chill_share = hit.status_power


func _beat() -> void:
	var blow: HitInfo = hit
	if _is_closed:
		blow = FrostShards.weaken(hit, 2.0)
	Hits.circle(self, global_position, radius, blow)
	if freeze_time <= 0.0:
		return
	var seen: Dictionary = {}
	var ice: IceRules = _horde.status.ice
	for index in _horde.query_circle(global_position, radius):
		if ice.is_iced(index):
			continue
		var serial: int = _horde.agents.serials[index]
		var seconds: float = _exposure.get(serial, 0.0) + _BEAT * (2.0 if _is_closed else 1.0)
		if seconds >= _FREEZE_AFTER:
			ice.freeze(index, freeze_time)
			seconds = 0.0
		seen[serial] = seconds
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= radius + enemy.radius:
			var seconds: float = _exposure.get(-enemy.get_instance_id(), 0.0) + _BEAT
			if seconds >= _FREEZE_AFTER:
				ice.freeze_boss(enemy, freeze_time)
				seconds = 0.0
			seen[-enemy.get_instance_id()] = seconds
	_exposure = seen


func _drop_blocks() -> void:
	var count: int = blocks * (2 if _is_closed else 1)
	for foe in Foe.toughest(self, global_position, radius + 1.0, count, 1.2):
		FrostShards.find(self).drop(foe.get_position(), block_hit, _BLOCK_WIDTH, _BLOCK_BURST)


func _run_winter(delta: float) -> void:
	_wide_wait -= delta
	if _wide_wait <= 0.0:
		_wide_wait = _WIDE_BEAT
		_slice = (_slice + 1) % _SLICES
		for index in _horde.query_circle(player.global_position, winter_radius):
			if _horde.agents.serials[index] % _SLICES == _slice:
				_horde.damage_agent(index, winter_hit, Vector3.ZERO)
		if _slice == 0:
			for enemy in Hits.get_big_enemies(self):
				if enemy.get_flat_distance_to(player.global_position) <= winter_radius:
					enemy.take_hit(winter_hit, Vector3.ZERO)
	_winter_wait -= delta
	if _winter_wait <= 0.0:
		_winter_wait = 1.0
		_freeze_the_coldest()


func _freeze_the_coldest() -> void:
	var ice: IceRules = _horde.status.ice
	var ages: PackedFloat32Array = _horde.agents.chill_ages
	var ready: Array[int] = []
	for index in ice.find_chilled_near(player.global_position, winter_radius):
		if not ice.is_iced(index) and ice.can_freeze(index):
			ready.append(index)
	ready.sort_custom(func(a: int, b: int) -> bool: return ages[a] > ages[b])
	for index in ready.slice(0, _COLDEST):
		ice.freeze(index, maxf(freeze_time, 2.0))
		FrostFx.chips(self, _horde.agents.positions[index] + Vector3.UP)
