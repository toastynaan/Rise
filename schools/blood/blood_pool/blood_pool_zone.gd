class_name BloodPoolZone
extends Node3D
## A pool of blood that slows the enemies in it and wounds them on every beat.
##
## Made in code by blood_pool.gd. There are two kinds:
##   the one that `follows` the player and never ends. It is open while enemies are close
##   those that Deep Pool leaves behind. They stay in their place for `duration` seconds
##
## Forms with a job of their own are children: PoolHands, PoolGrave, PoolTides, PoolTwitch.

const _RISE_TIME: float = 0.35
## The pool drinks the blood this far beyond its edge.
const _DRINK_REACH: float = 2.0
const _DRINK_GAP: float = 0.2
const _DRINKS_PER_GAP: int = 4
## How much one cell of blood widens it, in meters, and how fast it shrinks again.
const _GROWTH_PER_CELL: float = 0.05
const _MOST_GROWTH: float = 0.6
const _SHRINK_PACE: float = 0.15
const _SINK_DEPTH: float = 0.42
## They sink deeper over the first half meter from the edge.
const _SHALLOWS: float = 0.5
const _FLASH_SHARE: float = 0.3
## It opens once an enemy is this close to its edge, and closes this long after the last.
const _NEAR: float = 1.5
const _LINGER: float = 1.2
const _OPEN_TIME: float = 0.3
const _CLOSE_TIME: float = 0.6
## From this share on it is open enough to hurt.
const _OPEN_SHARE: float = 0.6
## The first beat waits this long after that, until the pool has its whole size.
const _FIRST_BEAT: float = 0.14
## Feeding Pool: it heals for at most this many enemies a beat.
const _MOST_FED: int = 5
## Blood spouts up at the feet of this many it hits.
const _MOST_SPOUTS: int = 5

var player: PlayerController
var hit: HitInfo
## How wide it is now.
var radius: float = 2.6
## How wide it is when it is open, before it has drunk anything.
var full_radius: float = 2.6
var duration: float = 4.0
## Seconds between two beats.
var gap: float = 1.0
## What the walking speed in the pool is multiplied by.
var pace: float = 0.6
var follows: bool = false
## Called before each beat of the pool that follows, for its numbers of now.
var renew: Callable
var drinks: bool = false
var sinks: bool = false
## The share of full health it gives the player for each enemy it wounds.
var feeds: float = 0.0
## Red Hands. See PoolHands.
var has_hands: bool = false
## Twitching Pool. See PoolTwitch.
var twitches: bool = false
## Font of Blood: health it takes each second. See MartyrRule.
var font: float = 0.0
## Red Tide: seconds between two waves, and what they do. See PoolTides.
var tide_every: float = 0.0
var tide_hit: HitInfo
## Red Grave. See PoolGrave.
var on_drowned: Callable

var _age: float = 0.0
## How far it is open, from 0 to 1.
var _spread: float = 0.0
var _linger: float = 0.0
## How much wider it is from the blood it has drunk, in meters.
var _grown: float = 0.0
var _beat_wait: float = 0.0
var _drink_wait: float = 0.0
var _horde: HordeSim
## Serials of the enemies slowed in the last tick.
var _slowed: Dictionary = {}
var _look: PoolLook = PoolLook.new()
var _hands: PoolHands
var _grave: PoolGrave
var _tides: PoolTides
var _twitch: PoolTwitch


func _ready() -> void:
	_horde = HordeSim.find(self)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_look.is_deep = sinks
	_look.top_level = true
	add_child(_look)
	if follows:
		radius = 0.0
		global_position = _get_ground(player.global_position)
	else:
		full_radius = radius
		BloodFx.ring(self, global_position, radius)
		Sfx.play(&"well", -12.0)
	_look.global_position = global_position
	_look.show_pool(full_radius, 0.0, 0.0)
	update_forms()


## Adds what its forms need. Called again after every upgrade.
func update_forms() -> void:
	if has_hands and _hands == null:
		_look.grow_arms()
		_hands = PoolHands.new()
		add_child(_hands)
	if twitches and _twitch == null:
		_twitch = PoolTwitch.new()
		add_child(_twitch)
	if on_drowned.is_valid() and _grave == null:
		_grave = PoolGrave.new()
		_grave.on_drowned = on_drowned
		add_child(_grave)
	if tide_every > 0.0:
		if _tides == null:
			_tides = PoolTides.new()
			add_child(_tides)
		_tides.every = tide_every
		_tides.hit = tide_hit


func _exit_tree() -> void:
	_release({})


func is_open() -> bool:
	return _spread >= _OPEN_SHARE


func _physics_process(delta: float) -> void:
	_age += delta
	if follows:
		_follow(delta)
	else:
		_spread = 1.0
		if _age >= duration:
			queue_free()
			return
	if not is_open():
		_release({})
		_slowed = {}
		_beat_wait = maxf(_beat_wait - delta, _FIRST_BEAT)
		return
	if drinks:
		_drink(delta)
	_hold_down()
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat()
	if font > 0.0 and _is_player_inside():
		MartyrRule.drink(self, font)


## It goes where the player goes, and is open while somebody is close.
func _follow(delta: float) -> void:
	global_position = _get_ground(player.global_position)
	_linger -= delta
	if Targeting.found(Targeting.nearest_touching(self, global_position, full_radius + _NEAR)):
		if _spread <= 0.0:
			Sfx.play(&"well", -8.0)
		_linger = _LINGER
	if _linger > 0.0:
		_spread = minf(_spread + delta / _OPEN_TIME, 1.0)
	else:
		_spread = maxf(_spread - delta / _CLOSE_TIME, 0.0)
	_grown = maxf(_grown - _SHRINK_PACE * delta, 0.0)
	radius = (full_radius + _grown) * smoothstep(0.0, 1.0, _spread)


func _get_ground(place: Vector3) -> Vector3:
	return Vector3(place.x, _horde.nav.height_at(place), place.z)


func _process(delta: float) -> void:
	if follows:
		_look.show_at(_get_ground(player.get_global_transform_interpolated().origin), delta)
		_look.show_pool(full_radius + _grown, smoothstep(0.0, 1.0, _spread), delta)
	else:
		_look.show_pool(radius, smoothstep(0.0, _RISE_TIME, _age) * smoothstep(0.0, _RISE_TIME, duration - _age), delta)


## It wounds everyone who stands in it.
func _beat() -> void:
	if renew.is_valid():
		renew.call()
	_beat_wait = gap
	var inside: PackedInt32Array = _horde.query_circle(global_position, radius)
	var count: int = inside.size()
	for n in mini(inside.size(), _MOST_SPOUTS):
		_spout(_horde.get_agent_position(inside[n]))
	for boss in Hits.get_big_enemies(self):
		count += int(boss.get_flat_distance_to(global_position) <= radius + boss.radius)
	Hits.circle(self, global_position, radius, hit)
	_soften_flashes()
	if feeds > 0.0 and count > 0:
		player.blood.heal_share(feeds * mini(count, _MOST_FED))


func _spout(feet: Vector3) -> void:
	var shed: BloodShed = BloodShed.of(self)
	for n in 2:
		shed.strings.add(feet + Vector3.UP * 0.1, Vector3(randf_range(-1.2, 1.2), randf_range(3.0, 5.0), randf_range(-1.2, 1.2)), randf_range(0.04, 0.07), 0.0, feet.y + 0.04)


## The whole pool is hurt at once. At full strength that many hit flashes
## would light up the screen.
func _soften_flashes() -> void:
	var flashes: PackedFloat32Array = _horde.agents.flash_times
	for index in _horde.query_circle(global_position, radius):
		flashes[index] = minf(flashes[index], MannequinSpec.FLASH_TIME * _FLASH_SHARE)
	_horde.agents.flash_times = flashes


## Slows what is inside, and lets go of what has left.
func _hold_down() -> void:
	var agents: HordeAgents = _horde.agents
	var inside: Dictionary = {}
	for index in _horde.query_circle(global_position, radius):
		inside[agents.serials[index]] = true
		agents.slows[index] = minf(agents.slows[index], pace)
		if sinks and agents.body_flags[index] & HordeBodies.Flag.HELPLESS == 0:
			_sink(agents, index)
	_release(inside)
	_slowed = inside


## The body stands knee deep. Both places are lowered, or it would shake.
func _sink(agents: HordeAgents, index: int) -> void:
	var place: Vector3 = agents.positions[index]
	var inward: float = radius - (place - global_position).slide(Vector3.UP).length()
	var depth: float = _SINK_DEPTH * smoothstep(0.0, 0.8, _age) * smoothstep(0.0, _SHALLOWS, inward)
	place.y = _horde.nav.height_at(place) - depth
	agents.positions[index] = place
	agents.previous_positions[index].y = place.y


func _release(inside: Dictionary) -> void:
	if not is_instance_valid(_horde):
		return
	for serial: int in _slowed:
		if inside.has(serial):
			continue
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.status.refresh_slow(index)


func _drink(delta: float) -> void:
	_drink_wait -= delta
	if _drink_wait > 0.0 or _grown >= full_radius * _MOST_GROWTH:
		return
	_drink_wait = _DRINK_GAP
	var blood: SpilledBlood = SpilledBlood.of(self)
	var places: PackedVector3Array = blood.get_places(global_position, radius + _DRINK_REACH)
	if places.is_empty():
		return
	if places[0].distance_to(global_position) > radius * 0.7:
		BloodFx.tendril(self, global_position + Vector3.UP * 0.15, places[0] + Vector3.UP * 0.1, 0.12)
	_grown += blood.drink(global_position, radius + _DRINK_REACH, _DRINKS_PER_GAP) * _GROWTH_PER_CELL


func _is_player_inside() -> bool:
	var gap: Vector3 = player.global_position - global_position
	return Vector2(gap.x, gap.z).length() <= radius and absf(gap.y) < 1.0
