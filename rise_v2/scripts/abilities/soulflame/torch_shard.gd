class_name TorchShard
extends SoulShard
## Torchbearers, Soul Shards with the Soulflame Fusion. A shard that goes
## through a Burning enemy catches its fire, turns toward one that does not
## burn, and sets that one and those beside it alight. It can do so
## `lights_left` times.

const _FIND_REACH: float = 9.0
const _LIGHT_REACH: float = 1.7
const _LEAST_POWER: float = 3.0
const _LEAST_TIME: float = 3.0

var lights_left: int = 3
var fire_hit: HitInfo

var _is_lit: bool = false


func _burst() -> void:
	var fire: float = _find_fire()
	super()
	if _is_lit:
		_light()
	elif fire > 0.0:
		_is_lit = true
		fire_hit.status_power = maxf(fire, _LEAST_POWER)
		BlueFire.of(self).rise(global_position + Vector3.DOWN * 0.8, 0.9, 1.8, 0.4)
	if _is_lit and lights_left > 0:
		_turn_to_fresh()


## How hard the hottest enemy it goes through burns. 0 for none.
func _find_fire() -> float:
	var hottest: float = 0.0
	for index in _horde.status.burn.find_near(global_position, maxf(burst_radius, _TOUCH_RADIUS)):
		hottest = maxf(hottest, _horde.agents.status_powers[index * Status.COUNT + Status.Kind.BURNING])
	for enemy in BurnRules.get_burning_bosses(self):
		if enemy.get_flat_distance_to(global_position) <= burst_radius + enemy.radius:
			hottest = maxf(hottest, enemy.status.get_power(Status.Kind.BURNING))
	return hottest


func _light() -> void:
	lights_left -= 1
	Hits.circle(self, global_position, _LIGHT_REACH, fire_hit)
	var floor_place: Vector3 = global_position + Vector3.DOWN
	for n in 5:
		BlueFire.of(self).rise(floor_place + Vector3(cos(n * TAU / 5.0), 0.0, sin(n * TAU / 5.0)) * _LIGHT_REACH * 0.6, 0.8, 1.6, 0.45)


func _turn_to_fresh() -> void:
	var burn: BurnRules = _horde.status.burn
	var best: int = -1
	var best_gap: float = INF
	for index in _horde.query_circle(global_position, _FIND_REACH):
		var gap: float = global_position.distance_squared_to(_horde.agents.positions[index])
		if gap < best_gap and gap > 1.0 and _horde.agents.healths[index] > 0.0 and not burn.is_burning(index):
			best_gap = gap
			best = index
	if best == -1:
		return
	bursts = maxi(bursts, 1) + 1
	var way: Vector3 = RiftSpots.flat(_horde.agents.positions[best] - global_position).normalized()
	rotate_y(_direction.signed_angle_to(way, Vector3.UP))
	_direction = way
	max_distance = maxf(max_distance, _travelled + _FIND_REACH + 2.0)


func _process(_delta: float) -> void:
	if not _is_lit:
		return
	var place: Vector3 = get_global_transform_interpolated().origin
	for n in 3:
		var share: float = 1.0 - n * 0.28
		BlueFire.of(self).add(place - _direction * n * 0.45 + Vector3.DOWN * 0.35, 0.75 * share, 1.15 * share, fmod(get_instance_id() * 0.13 + n * 0.3, 1.0), 1.2 * share)
