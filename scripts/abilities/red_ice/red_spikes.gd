class_name RedSpikes
extends Node3D
## Every patch of red ice in the level: frozen blood that wounds whoever
## walks over it, and never the player. Made by RedIceRule.
##
##   var spikes: RedSpikes = RedSpikes.of(self)     null without the Fusion
##   spikes.grow(place)               one patch, for six seconds
##   spikes.grow(place, 1.0)          the same, shooting up out of the floor
##   left = spikes.grow_along(from, to, left)      a row of them, step by step
##   spikes.cover(serials)            spikes on the backs of enemies
##   spikes.snow_on(place, 4.0, delta, 2.0)   every tick: patches here last that long
##   spikes.find_near(place, 5.0)
##
## At most 60 patches stand at once. A new one then takes the place of the
## oldest. Red ice wounds one enemy once a second at most. Whoever dripped
## the blood of a patch is not hurt by it.

const SOURCE: StringName = &"red_ice"
const CAPACITY: int = 60
const RADIUS: float = 0.75
const _SECONDS: float = 6.0
const _MOST_BACKS: int = 30
const _BACK_WOUNDS: int = 3
const _BACK_REACH: float = 0.95
const _DAMAGE: float = 7.0
## A patch this close to an older one only makes that one last.
const _SAME_PLACE: float = 0.55
## How far apart the patches of a row are.
const _ROW_GAP: float = 0.85
const _REST_TICKS: int = 60
## Every patch and every back looks around once in this many ticks.
const _BEAT: int = 6
const _GROW_TIME: float = 0.15
const _MELT_TIME: float = 0.7
const _SPIKES: int = 5
const _BACK_SPIKES: int = 4
const _HEIGHT: float = 0.62
const _BURST_HEIGHT: float = 1.5
const _BURST_TIME: float = 0.55
const _SNOW_GAP: float = 0.7


class Patch:
	var place: Vector3
	var time_left: float
	var age: float = 0.0
	## The enemy whose blood it is, or -1.
	var maker: int = -1
	## How far it shoots up at first, from 0 to 1.
	var burst: float = 0.0
	var look_seed: float = randf()


var player: PlayerController
var all: Array[Patch] = []
## Wounds opened by red ice since the level began.
var wound_count: int = 0

var _horde: HordeSim
var _batch: MultiMesh
var _tick: int = 0
## The tick until which each enemy is left alone, by serial, or by a boss's
## instance id made negative.
var _rests: Dictionary = {}
## Serials of the enemies with spikes on their backs.
var _backs: Array[int] = []
var _snow_wait: float = 0.0


static func of(node: Node) -> RedSpikes:
	var horde: HordeSim = HordeSim.find(node)
	return horde.wounds.red_spikes if horde != null and horde.wounds != null else null


func _ready() -> void:
	_horde = HordeSim.find(self)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, FrostLook.get_spike(), FrostLook.ice(), CAPACITY * _SPIKES + _MOST_BACKS * _BACK_SPIKES, true)


func grow(place: Vector3, burst: float = 0.0, seconds: float = _SECONDS, maker: int = -1) -> Patch:
	if not _horde.nav.is_walkable_at(place):
		return null
	seconds *= player.stats.get_duration_multiplier()
	for patch in all:
		if Vector2(patch.place.x - place.x, patch.place.z - place.z).length() < _SAME_PLACE:
			patch.time_left = maxf(patch.time_left, seconds)
			if patch.maker != maker:
				patch.maker = -1
			if burst > 0.0:
				patch.burst = burst
				patch.age = 0.0
			return patch
	if all.size() >= CAPACITY:
		all.pop_front()
	var patch: Patch = Patch.new()
	patch.place = Vector3(place.x, _horde.nav.height_at(place), place.z)
	patch.time_left = seconds
	patch.maker = maker
	patch.burst = burst
	all.append(patch)
	return patch


## `left` is how far it is to the next patch of this row. Returns how far it is then.
func grow_along(from: Vector3, to: Vector3, left: float) -> float:
	var length: float = from.distance_to(to)
	while left <= length:
		grow(from.lerp(to, left / maxf(length, 0.001)), 0.5)
		left += _ROW_GAP
	return left - length


func find_near(place: Vector3, radius: float) -> Array[Patch]:
	var found: Array[Patch] = []
	for patch in all:
		if patch.place.distance_to(place) <= radius:
			found.append(patch)
	return found


## Called by Wounds when a Bleeding enemy drips.
func note_drip(index: int) -> void:
	var ice: IceRules = _horde.status.ice
	if ice.is_chilled(index) or ice.is_iced(index):
		grow(_horde.agents.positions[index], 0.0, _SECONDS, _horde.agents.serials[index])


func note_boss_drip(enemy: BigEnemy) -> void:
	if enemy.status.has(Status.Kind.CHILLED) or _horde.status.ice.get_boss_ice(enemy) != null:
		grow(enemy.global_position, 0.0, _SECONDS, -enemy.get_instance_id())


## Lets spikes grow on the backs of those that are Frozen and Bleeding.
func cover(serials: Array[int]) -> void:
	for serial in serials:
		var index: int = _horde.agents.find(serial)
		if index == -1 or _horde.agents.wounds[index] == 0 or serial in _backs or _backs.size() >= _MOST_BACKS:
			continue
		_backs.append(serial)
		BloodFx.ring(self, _horde.agents.positions[index], 0.9)


func has_back(serial: int) -> bool:
	return serial in _backs


func count_backs() -> int:
	return _backs.size()


## Red snow blows over a circle. Patches in it last for `lasts` seconds more, and now
## and then a new one freezes.
func snow_on(center: Vector3, radius: float, delta: float, lasts: float) -> void:
	for patch in all:
		if patch.place.distance_to(center) <= radius + RADIUS:
			patch.time_left = maxf(patch.time_left, lasts)
	_snow_wait -= delta
	if _snow_wait <= 0.0:
		_snow_wait = _SNOW_GAP
		var spot: Vector3 = center + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * radius
		grow(spot, 0.4)
		SpilledBlood.of(self).spill(spot, 0.0)


func _physics_process(delta: float) -> void:
	_tick += 1
	for n in range(all.size() - 1, -1, -1):
		all[n].age += delta
		all[n].time_left -= delta
		if all[n].time_left <= 0.0:
			all.remove_at(n)
	for n in range(_tick % _BEAT, all.size(), _BEAT):
		_prick(all[n])
	for n in range(_backs.size() - 1, -1, -1):
		var index: int = _horde.agents.find(_backs[n])
		if index == -1 or not _horde.status.ice.is_frozen(index):
			_backs.remove_at(n)
		elif (n + _tick) % _BEAT == 0 and _prick_from_back(index):
			_backs.remove_at(n)
	if _tick % 120 == 0:
		for key: int in _rests.keys():
			if _rests[key] < _tick:
				_rests.erase(key)


func _prick(patch: Patch) -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(patch.place, RADIUS):
		var serial: int = agents.serials[index]
		if serial == patch.maker or agents.positions[index].y > patch.place.y + 0.6 or not _may_wound(serial):
			continue
		_horde.damage_agent(index, _make_hit(1), Vector3.ZERO)
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if key != patch.maker and enemy.get_flat_distance_to(patch.place) <= RADIUS + enemy.radius and _may_wound(key):
			enemy.take_hit(_make_hit(1), Vector3.ZERO)


## True if somebody ran into the spikes on this back.
func _prick_from_back(carrier: int) -> bool:
	var agents: HordeAgents = _horde.agents
	var place: Vector3 = agents.positions[carrier]
	var foe: Foe = null
	for index in _horde.query_circle(place, _BACK_REACH):
		if index != carrier and agents.healths[index] > 0.0 and not _horde.status.ice.is_frozen(index):
			foe = Foe.from_swarm(_horde, index)
			break
	if foe == null:
		for enemy in Hits.get_big_enemies(self):
			if enemy.get_flat_distance_to(place) <= _BACK_REACH + enemy.radius:
				foe = Foe.from_boss(enemy)
	if foe == null:
		return false
	wound_count += _BACK_WOUNDS
	foe.strike(_make_hit(_BACK_WOUNDS), (foe.get_position() - place).slide(Vector3.UP).normalized())
	FrostFx.chips(self, place + Vector3.UP * 1.2)
	BloodFx.spray(self, foe.get_position() + Vector3.UP, Vector3.UP, 0.7)
	Sfx.play(&"impact", -12.0)
	return true


func _may_wound(key: int) -> bool:
	if _rests.get(key, 0) > _tick:
		return false
	_rests[key] = _tick + _REST_TICKS
	wound_count += 1
	return true


func _make_hit(wounds: int) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE * wounds, 0.0, Schools.School.BLOOD)
	hit.wounds = wounds
	hit.is_secondary = true
	hit.source = SOURCE
	return hit


func _process(_delta: float) -> void:
	var shown: int = 0
	for patch in all:
		var tall: float = smoothstep(0.0, _GROW_TIME, patch.age) * clampf(patch.time_left / _MELT_TIME, 0.0, 1.0)
		var leap: float = patch.burst * (1.0 - smoothstep(_BURST_TIME * 0.4, _BURST_TIME, patch.age))
		var height: float = lerpf(_HEIGHT, _BURST_HEIGHT, leap) * tall
		for n in _SPIKES:
			var angle: float = TAU * (n / (_SPIKES - 1.0) + patch.look_seed)
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, angle)
			var spread: float = 0.0 if n == _SPIKES - 1 else 0.36
			var part: float = 1.0 if n == _SPIKES - 1 else 0.55 + 0.3 * fmod(patch.look_seed * 7.0 + n * 0.37, 1.0)
			_write(shown, patch.place + out * spread, out * spread * 1.3, Vector2(0.3, height * part), patch.look_seed + n, 0.12 + leap * 0.5)
			shown += 1
	shown = _draw_backs(shown)
	_batch.visible_instance_count = shown


## Long spikes that stand out of the shoulders and the back.
func _draw_backs(shown: int) -> int:
	var agents: HordeAgents = _horde.agents
	for serial in _backs:
		var index: int = agents.find(serial)
		if index == -1:
			continue
		var turn: Basis = Basis(Vector3.UP, agents.yaws[index])
		var place: Vector3 = agents.positions[index]
		for n in _BACK_SPIKES:
			var side: float = (n - (_BACK_SPIKES - 1) * 0.5) * 0.17
			var lean: Vector3 = turn * Vector3(side * 5.0, 0.0, 1.7)
			_write(shown, place + turn * Vector3(side, 1.05 + 0.13 * (n % 2), 0.1), lean, Vector2(0.17, 0.85), n * 0.3, 0.3)
			shown += 1
	return shown


func _write(slot: int, place: Vector3, lean: Vector3, size: Vector2, look_seed: float, glow: float) -> void:
	var up: Vector3 = (Vector3.UP + lean).normalized()
	var turn: Basis = Basis(Quaternion(Vector3.UP, up)).scaled_local(Vector3(size.x, maxf(size.y, 0.01), size.x))
	_batch.set_instance_transform(slot, Transform3D(turn, place + Vector3.DOWN * 0.04))
	_batch.set_instance_color(slot, FrostLook.RED_TINT)
	_batch.set_instance_custom_data(slot, Color(look_seed, glow, 0.0, 0.0))
