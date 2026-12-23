class_name ThermalShockRule
extends TraitRule
## The rule of the Thermal Shock Fusion (Fire + Frost). Runs while the player
## has the "thermal_shock" trait. See FireRules.
##
## Fire on ice, or ice on fire, ends both in a burst that hurts everything
## near and leaves a cloud of steam. See SteamClouds for what steam does.
##
## Fire and ice meet
##   on an enemy: HordeStatus and BigEnemy ask react() and react_boss() about
##                every hit, and _meet_on_bodies() finds the rest
##   on the floor: a FirePatch that lies on an IceSheet
## Brittle ice is not ended. A freeze still takes hold of a heavy enemy or a
## boss after the burst.
##
## Fire that has no HitInfo to show for it calls
##   ThermalShockRule.touch(self, place, radius)
## and boiling ice asks is_lit(). touch() does nothing without the Fusion.

const SOURCE: StringName = &"thermal_shock"
## The ice of Inferno's Frostfire. It does not end its own fire.
const FROSTFIRE: StringName = &"frostfire"
const _RADIUS: float = 2.6
const _FORCE: float = 7.0
## A burst deals this many times the damage of the hit that set it off.
const _SCALE: float = 1.4
## Damage of the hit when there was none: ice and fire on the floor.
const _PLAIN_DAMAGE: float = 5.0
## Two bursts in one tick this close together count as one.
const _MERGE: float = 1.95
const _CLOUD_RADIUS: float = 2.2
const _MOST_SHOWN: int = 5
const _BOSS_REST: float = 0.6
const _FLOOR_REST: float = 0.35
## A tenth of all burning floor is looked at in each tick.
const _FLOOR_TICKS: int = 10
## How long a flame that has passed can still set ice off.
const _FLAME_TICKS: int = 8
const _BURNING: int = 1 << Status.Kind.BURNING
const _ICED: int = 1 << Status.Kind.CHILLED | 1 << Status.Kind.FROZEN

## Bursts since the level began. For tests.
var burst_count: int = 0

## Booked bursts: [place, damage].
var _bursts: Array[Array] = []
## Where fire has touched lately: [place, radius, tick].
var _flames: Array[Array] = []
var _boss_rests: Dictionary = {}
var _floor_rest: float = 0.0
var _tick: int = 0


## The rule, or null without the Fusion.
static func find(source: Node) -> ThermalShockRule:
	var horde: HordeSim = HordeSim.find(source)
	if horde == null or horde.status == null:
		return null
	return horde.status.thermal


static func touch(source: Node, place: Vector3, radius: float) -> void:
	var rule: ThermalShockRule = find(source)
	if rule != null:
		rule._flames.append([place, radius, rule._tick])


func _on_horde_ready() -> void:
	horde.status.thermal = self


func _end() -> void:
	horde.status.thermal = null


## Asked about every hit on the swarm. True if the hit met its opposite. Its
## own state then does not take hold.
func react(index: int, hit: HitInfo) -> bool:
	var flags: int = horde.agents.status_flags[index]
	var fire_on_ice: bool = Status.is_fire(hit.status) and flags & _ICED != 0
	var ice_on_fire: bool = Status.is_frost(hit.status) and flags & _BURNING != 0
	if not fire_on_ice and not ice_on_fire:
		return false
	_shock(index, hit.damage)
	return hit.status != Status.Kind.FROZEN or not horde.is_agent_heavy(index)


func react_boss(enemy: BigEnemy, hit: HitInfo) -> bool:
	var status: BossStatus = enemy.status
	var fire_on_ice: bool = Status.is_fire(hit.status) and status.has(Status.Kind.CHILLED)
	var ice_on_fire: bool = Status.is_frost(hit.status) and status.has(Status.Kind.BURNING)
	if hit.is_secondary or (not fire_on_ice and not ice_on_fire) or _boss_rests.has(enemy.get_instance_id()):
		return false
	_boss_rests[enemy.get_instance_id()] = _BOSS_REST
	status.clear(Status.Kind.BURNING)
	status.clear(Status.Kind.CHILLED)
	book(enemy.global_position, hit.damage * _SCALE)
	return hit.status != Status.Kind.FROZEN


## A burst of `damage` in the next tick. Those close together count as one,
## so a nova over thirty burning enemies does not hit each of them thirty
## times.
func book(place: Vector3, damage: float) -> void:
	for burst in _bursts:
		if (burst[0] as Vector3).distance_to(place) < _MERGE:
			burst[1] = maxf(burst[1], damage)
			return
	_bursts.append([place, damage])


## True if fire touches this spot: a flame, burning floor or a burning body.
func is_lit(place: Vector3, margin: float) -> bool:
	for flame in _flames:
		if (flame[0] as Vector3).distance_to(place) <= float(flame[1]) + margin:
			return true
	if not FirePatches.find(self).find_near(place, margin).is_empty():
		return true
	for index in horde.query_circle(place, margin):
		if horde.status.has(index, Status.Kind.BURNING):
			return true
	return false


func _step(delta: float) -> void:
	_tick += 1
	while not _flames.is_empty() and _tick - int(_flames[0][2]) > _FLAME_TICKS:
		_flames.pop_front()
	for key: int in _boss_rests.keys():
		_boss_rests[key] -= delta
		if _boss_rests[key] <= 0.0:
			_boss_rests.erase(key)
	_meet_on_bodies()
	_meet_on_floor(delta)
	_run_bursts()


## Ends both states of one enemy and books the burst.
func _shock(index: int, damage: float) -> void:
	for kind: int in [Status.Kind.BURNING, Status.Kind.CHILLED, Status.Kind.FROZEN]:
		if horde.status.has(index, kind):
			horde.status.clear(index, kind)
	book(horde.agents.positions[index], damage * _SCALE)


## A burning enemy that walked onto ice, or was chilled without a hit.
func _meet_on_bodies() -> void:
	var flags: PackedInt32Array = horde.agents.status_flags
	for index in horde.status.burn.burning:
		if index < horde.agents.count and horde.agents.healths[index] > 0.0 and flags[index] & _BURNING != 0 and flags[index] & _ICED != 0:
			_shock(index, _get_plain_damage())


func _meet_on_floor(delta: float) -> void:
	_floor_rest -= delta
	if _floor_rest > 0.0:
		return
	var patches: Array[FirePatch] = FirePatches.find(self).all
	var sheets: Array[IceSheet] = IceSheets.find(self).all
	if sheets.is_empty():
		return
	for n in range(_tick % _FLOOR_TICKS, patches.size(), _FLOOR_TICKS):
		var patch: FirePatch = patches[n]
		if patch.is_carried or not patch.is_burning():
			continue
		for sheet in sheets:
			if sheet.source == FROSTFIRE or not sheet.is_solid() or not sheet.covers(patch.position, patch.radius * 0.5):
				continue
			# Inside a cloud they would only be wasted.
			if SteamClouds.find(self).is_in(patch.position):
				continue
			patch.die_down()
			sheet.melt()
			_floor_rest = _FLOOR_REST
			book(patch.position, _get_plain_damage() * _SCALE)
			return


func _run_bursts() -> void:
	var due: Array[Array] = _bursts
	_bursts = []
	for n in due.size():
		var place: Vector3 = due[n][0]
		var hit: HitInfo = HitInfo.new()
		hit.damage = due[n][1]
		hit.school = Schools.School.FIRE
		hit.force = _FORCE
		hit.lift = 0.5
		hit.is_secondary = true
		hit.source = SOURCE
		horde.damage_circle(place, _RADIUS, hit)
		for enemy in Hits.get_big_enemies(self):
			if enemy.get_flat_distance_to(place) <= _RADIUS + enemy.radius:
				enemy.take_hit(hit, Vector3.ZERO)
		SteamClouds.lay(self, place, _CLOUD_RADIUS)
		burst_count += 1
		if n < _MOST_SHOWN:
			_show(place)


func _show(place: Vector3) -> void:
	SteamPuffs.burst(self, place, _RADIUS)
	FrostFx.ring(self, place, _RADIUS)
	FrostFx.chips(self, place + Vector3.UP)
	FireFx.embers(self, place + Vector3.UP * 0.6)
	Sfx.play(&"impact", -9.0)


func _get_plain_damage() -> float:
	return _PLAIN_DAMAGE * player.stats.get_damage_multiplier(Schools.School.FIRE)
