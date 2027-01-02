class_name BlizzardStorm
extends Node3D
## A storm of ice and snow that blows over the ground from side to side. Nothing in
## it falls: snow, splinters and blocks of ice all fly with the wind. Enemies in it
## are hurt on every beat, and the light ones are pushed along.
##
##   BlizzardStorm
##   ├── BlizzardLook
##   └── BlizzardWinter     only with Whole Winter
##
## Where it goes is in BlizzardPath. Made by the Blizzard ability, which sets the
## values and may change them while it blows.

const _BEAT: float = 0.5
## How fast the wind pushes, in m/s. Heavy enemies and bosses stand in it.
const _PUSH: float = 2.2
const _STILL_AFTER: float = 0.35
## The crowd may push a player who stands still.
const _STILL_SPEED: float = 7.0
const _BLOCK_BEAT: float = 0.8
const _BLOCK_WIDTH: float = 1.2
const _BLOCK_BURST: float = 1.9
## Seconds in the storm after which an enemy is Frozen. Outside it forgets slowly.
const _FREEZE_AFTER: float = 1.5
const _FORGETS: float = 0.1
## Seconds that spikes of red ice last without the wind. It is back before that.
const _SPIKES_LAST: float = 3.8

var player: PlayerController
var time_left: float = 6.0
var is_endless: bool = false
var radius: float = 3.5
## How far off it looks for enemies.
var reach: float = 16.0
## Dealt on every beat. It carries the Chill.
var hit: HitInfo
## Seconds that an enemy is Frozen after _FREEZE_AFTER. 0 is off.
var freeze_time: float = 0.0
## Above 0: blocks of ice that fly at the toughest, and their hit.
var blocks: int = 0
var block_hit: HitInfo
## It closes around a player who stands still.
var finds_the_still: bool = false
## Summons inside cannot be hit. See IcePlates.shelter().
var hides_army: bool = false
## Red snow: spikes of red ice inside do not melt, and new ones grow. See
## RedSpikes.
var is_red: bool = false
## Above 0: the wind blows over everything this close to the player.
var winter_radius: float = 0.0
var winter_hit: HitInfo

var path: BlizzardPath = BlizzardPath.new()
var trail: BlizzardTrail = BlizzardTrail.new()

var _horde: HordeSim
var _beat_wait: float = 0.0
var _block_wait: float = 0.3
var _still_for: float = 0.0
## Seconds in the storm, by serial. Bosses are instance ids made negative.
var _exposure: Dictionary = {}
var _look: BlizzardLook
var _winter: BlizzardWinter


## It begins at one end of its line.
func release(source: Node, from_left: bool = true) -> void:
	path.start(player, reach, from_left)
	Level.of(source).add_child(self)
	_follow_path()
	reset_physics_interpolation()


func _ready() -> void:
	_horde = HordeSim.find(self)
	_look = BlizzardLook.new()
	_look.is_red = is_red
	add_child(_look)


## True while it turns around the player.
func is_closed() -> bool:
	return path.is_closed


func _physics_process(delta: float) -> void:
	time_left -= delta
	if _horde == null or (time_left <= 0.0 and not is_endless):
		_look.leave_behind()
		if _winter != null:
			_winter.leave_behind()
		queue_free()
		return
	var is_still: bool = player.get_move_direction().length() < 0.1 and player.get_horizontal_speed() < _STILL_SPEED
	_still_for = _still_for + delta if is_still else 0.0
	path.step(delta, finds_the_still and _still_for > _STILL_AFTER)
	_follow_path()
	_look.blow(radius, path.way, path.strength, path.is_closed)
	trail.step(self)
	_touch_fusions(delta)
	_push()
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat_wait = _BEAT
		_beat()
	_block_wait -= delta
	if blocks > 0 and _block_wait <= 0.0:
		_block_wait = _BLOCK_BEAT
		_hurl_blocks()
	_keep_winter()


func _follow_path() -> void:
	global_position = path.place
	if _horde != null:
		global_position.y = _horde.nav.height_at(path.place)


## Where the wind blows at a place. Around the player it runs in a circle.
func _get_wind(at: Vector3) -> Vector3:
	if not path.is_closed:
		return path.way
	var wind: Vector3 = (at - global_position).slide(Vector3.UP).cross(Vector3.UP).normalized()
	return wind if wind != Vector3.ZERO else path.way


func _push() -> void:
	if path.strength < 0.3:
		return
	for index in _horde.query_circle(global_position, radius):
		if not _horde.is_agent_heavy(index):
			WaterCurrent.push(_horde, index, _get_wind(_horde.agents.positions[index]), _PUSH)


func _touch_fusions(delta: float) -> void:
	if is_red and RedSpikes.of(self) != null:
		RedSpikes.of(self).snow_on(global_position, radius, delta, _SPIKES_LAST)
	if hides_army and IcePlates.of(self) != null:
		IcePlates.of(self).shelter(global_position, radius)


func _beat() -> void:
	Hits.circle(self, global_position, radius, FrostShards.weaken(hit, 2.0) if path.is_closed else hit)
	if freeze_time > 0.0:
		_forget()
		_chill_through(_BEAT * (2.0 if path.is_closed else 1.0))


func _forget() -> void:
	for key: int in _exposure.keys():
		_exposure[key] -= _FORGETS
		if _exposure[key] <= 0.0:
			_exposure.erase(key)


func _chill_through(seconds: float) -> void:
	var ice: IceRules = _horde.status.ice
	for index in _horde.query_circle(global_position, radius):
		if not ice.is_iced(index) and _count_up(_horde.agents.serials[index], seconds):
			ice.freeze(index, freeze_time)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= radius + enemy.radius and _count_up(-enemy.get_instance_id(), seconds):
			ice.freeze_boss(enemy, freeze_time)


## True when it has been in the storm for long enough. Then it starts again.
func _count_up(key: int, seconds: float) -> bool:
	_exposure[key] = _exposure.get(key, 0.0) + seconds + _FORGETS
	if _exposure[key] < _FREEZE_AFTER:
		return false
	_exposure.erase(key)
	return true


func _hurl_blocks() -> void:
	var count: int = blocks * (2 if path.is_closed else 1)
	for foe in Foe.toughest(self, global_position, radius + 1.0, count, 1.2):
		FrostShards.find(self).hurl(foe.get_position(), _get_wind(foe.get_position()), block_hit, _BLOCK_WIDTH, _BLOCK_BURST)


func _keep_winter() -> void:
	if winter_radius <= 0.0:
		return
	if _winter == null:
		_winter = BlizzardWinter.new()
		_winter.player = player
		_winter.way = path.way
		_winter.is_red = is_red
		add_child(_winter)
	_winter.radius = winter_radius
	_winter.hit = winter_hit
	_winter.freeze_time = maxf(freeze_time, 2.0)
