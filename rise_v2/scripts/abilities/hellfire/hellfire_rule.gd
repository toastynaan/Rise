class_name HellfireRule
extends TraitRule
## The rule of the Hellfire Fusion (Fire + Blood). Runs while the player has
## the "hellfire" trait. See FireRules.
##
## Spilled blood is a fuse. Fire that touches it races along it from cell to
## cell. Every Bleeding enemy it reaches has all its wounds burst at once,
## and everyone it reaches burns. Each stretch of blood burns once: lighting
## a cell takes it out of SpilledBlood. Bleeding enemies also drip more, so
## a crowd on the move leaves an unbroken trail.
##
## What lights blood:
##   fire hits       Hits.circle() and FireRing call touch()
##   burning floor   every FirePatch that lies on it
##   a body that dies Burning
## An enemy that burns and walks does not, or no trail would ever get long.
##
## Other Hellfire pieces call:
##   HellfireRule.touch(self, place, radius)   lights the blood there
##   HellfireRule.pour(self, place, radius)    spills blood already burning
## Both do nothing without the Fusion.
##
## With the "sovereign_flame" trait the fire leaps from each enemy it
## detonates to the next Bleeding one. BloodFireView draws the fire.

const SOURCE: StringName = &"hellfire"
## How fast fire runs along blood, in m/s.
const SPEED: float = 13.0
## Fire crosses gaps in the blood up to this wide.
const _JUMP: float = 1.5
const _CELL: float = SpilledBlood.CELL
const _MOST_FIRES: int = 380
const _LIT_PER_TICK: int = 26
const _LIFE: float = 1.1
const _POUR_LIFE: float = 2.4
## Extra damage for each wound it bursts, before the player's bonus.
const _PER_WOUND: float = 4.0
const _BURN_TIME: float = 3.0
const _BURN_POWER: float = 3.0
const _BURSTS_PER_TICK: int = 9
const _BALLS_PER_TICK: int = 2
## Every enemy is looked at once in this many ticks, every patch in that many.
const _LOOK_TICKS: int = 3
const _PATCH_TICKS: int = 6
const _BOSS_REST: float = 1.5
const _DEATH_REACH: float = 0.8
const _LEAP_REACH: float = 8.0
const _LEAPS_PER_TICK: int = 3
const _LEAP_TIME: float = 0.3
const _NEAR: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]


## One burning cell of blood.
class Fire:
	var place: Vector3
	## Below 0 the fire has not reached it yet.
	var age: float = 0.0
	var life: float = 1.0
	var look_seed: float = randf()


## Every fire that burns or still glows, oldest first.
var fires: Array[Fire] = []
## Enemies detonated and cells lit, since the level began.
var burst_count: int = 0
var lit_count: int = 0

var _due: Array[Fire] = []
## The tick each floor cell burns until, and the same for the cells around
## it, where the fire can be felt.
var _lit: Dictionary = {}
var _heat: Dictionary = {}
var _tick: int = 0
var _bursts: int = 0
var _balls: int = 0
var _leaps: int = 0
## Seconds until each boss can be detonated again, by instance id.
var _boss_rests: Dictionary = {}
## How much has gone off lately. Shakes the camera.
var _rumble: float = 0.0


## The rule, or null without the Fusion.
static func find(source: Node) -> HellfireRule:
	var burn: BurnRules = BurnRules.find(source)
	return null if burn == null else burn.hellfire


static func touch(source: Node, place: Vector3, radius: float) -> void:
	var rule: HellfireRule = find(source)
	if rule != null:
		rule._light_near(place, radius)


static func pour(source: Node, place: Vector3, radius: float) -> void:
	var rule: HellfireRule = find(source)
	if rule != null:
		rule._pour(place, radius)


func _on_horde_ready() -> void:
	horde.status.burn.hellfire = self
	horde.wounds.rules.drips_freely = true
	horde.agent_killed.connect(_on_killed)
	var view: BloodFireView = BloodFireView.new()
	view.rule = self
	add_child(view)


func _end() -> void:
	horde.status.burn.hellfire = null
	horde.wounds.rules.drips_freely = false
	horde.agent_killed.disconnect(_on_killed)


func is_hot(place: Vector3) -> bool:
	return _heat.get(_cell_at(place), 0) > _tick


func _step(delta: float) -> void:
	_tick += 1
	_bursts = 0
	_balls = 0
	_leaps = 0
	_rumble = maxf(_rumble - delta * 12.0, 0.0)
	_age_fires(delta)
	_light_from_patches()
	_run(delta)
	if not _heat.is_empty():
		_reach_swarm()
		_reach_bosses(delta)
	if _tick % 240 == 0:
		_forget_cold()


func _age_fires(delta: float) -> void:
	for fire in fires:
		fire.age += delta
	while not fires.is_empty() and fires[0].age > fires[0].life + BloodFireView.SOOT_TIME:
		fires.pop_front()


## Lights the cells the fire has got to by now.
func _run(delta: float) -> void:
	var lit: int = 0
	var waiting: Array[Fire] = []
	var arriving: Array[Fire] = _due
	_due = []
	for fire in arriving:
		fire.age += delta
		if fire.age < 0.0 or lit >= _LIT_PER_TICK:
			waiting.append(fire)
			continue
		lit += 1
		_ignite(fire)
	_due.append_array(waiting)
	if lit > 0:
		Sfx.play(&"dash", -16.0)


func _ignite(fire: Fire) -> void:
	fire.age = 0.0
	lit_count += 1
	if fires.size() >= _MOST_FIRES:
		fires.pop_front()
	fires.append(fire)
	var cell: Vector2i = _cell_at(fire.place)
	var until: int = _tick + int(fire.life * Engine.physics_ticks_per_second)
	_lit[cell] = until
	for offset in _NEAR:
		_heat[cell + offset] = maxi(_heat.get(cell + offset, 0), until)
	_light_near(fire.place, _JUMP)


## Claims the wet cells near a flame. Each burns when the fire gets there.
func _light_near(place: Vector3, radius: float) -> void:
	var blood: SpilledBlood = SpilledBlood.of(self)
	for spot in blood.get_places(place, radius):
		if _due.size() >= _MOST_FIRES:
			return
		# Fresh blood on a fire that still burns is left for the next one.
		if _lit.get(_cell_at(spot), 0) > _tick:
			continue
		blood.drink(spot, 0.0, 1)
		_book(spot, minf(place.distance_to(spot), _JUMP) / SPEED, _LIFE)


func _pour(place: Vector3, radius: float) -> void:
	var reach: int = ceili(radius / _CELL)
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var offset: Vector3 = Vector3(x, 0.0, z) * _CELL
			var spot: Vector3 = place + offset
			if offset.length() > radius or not horde.nav.is_walkable_at(spot) or _due.size() >= _MOST_FIRES:
				continue
			spot.y = horde.nav.height_at(spot) + 0.06
			_book(spot, offset.length() / (SPEED * 0.6), _POUR_LIFE)


func _book(place: Vector3, wait: float, life: float) -> void:
	var fire: Fire = Fire.new()
	fire.place = place
	fire.age = -wait
	fire.life = life * randf_range(0.8, 1.2)
	_due.append(fire)


func _light_from_patches() -> void:
	var patches: Array[FirePatch] = FirePatches.find(self).all
	for n in range(_tick % _PATCH_TICKS, patches.size(), _PATCH_TICKS):
		if patches[n].is_burning():
			_light_near(patches[n].position, patches[n].radius)


func _on_killed(death: DeathInfo) -> void:
	if death.statuses & Status.flag(Status.Kind.BURNING):
		_light_near(death.position, _DEATH_REACH)


func _reach_swarm() -> void:
	var agents: HordeAgents = horde.agents
	for index in range(_tick % _LOOK_TICKS, agents.count, _LOOK_TICKS):
		if _heat.get(_cell_at(agents.positions[index]), 0) <= _tick or agents.healths[index] <= 0.0:
			continue
		if agents.body_flags[index] & HordeBodies.Flag.FLYING:
			continue
		if not horde.status.burn.is_burning(index):
			horde.status.burn.ignite(index, _BURN_TIME, _BURN_POWER * _get_strength(), SOURCE)
		if agents.wounds[index] > 0 and _bursts < _BURSTS_PER_TICK:
			_detonate(index)


func _detonate(index: int) -> void:
	_bursts += 1
	burst_count += 1
	var place: Vector3 = horde.get_agent_position(index)
	horde.wounds.burst(index, _PER_WOUND * _get_strength(), 0.0, SOURCE)
	_show_burst(place)
	if player.traits.has(&"sovereign_flame"):
		_leap(place)


func _reach_bosses(delta: float) -> void:
	for enemy in Hits.get_big_enemies(self):
		var key: int = enemy.get_instance_id()
		_boss_rests[key] = _boss_rests.get(key, 0.0) - delta
		if enemy.status.wounds == 0 or _boss_rests[key] > 0.0 or not _is_boss_hot(enemy):
			continue
		_boss_rests[key] = _BOSS_REST
		burst_count += 1
		horde.wounds.burst_boss(enemy, _PER_WOUND * _get_strength(), 0.0, SOURCE)
		_show_burst(enemy.global_position)


func _is_boss_hot(enemy: BigEnemy) -> bool:
	if is_hot(enemy.global_position):
		return true
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		if is_hot(enemy.global_position + way * enemy.radius):
			return true
	return false


func _show_burst(place: Vector3) -> void:
	_balls += 1
	if _balls <= _BALLS_PER_TICK:
		FireFx.burst(self, place + Vector3.UP * 0.9, 1.05)
		Sfx.play(&"blast", -11.0)
	_rumble += 1.0
	if _rumble >= 8.0:
		_rumble = 0.0
		GameEvents.camera_shake_requested.emit(0.22)


## Sovereign of the Burning Blood. A gout of fire flies to the nearest
## Bleeding enemy that the fire has not reached.
func _leap(from: Vector3) -> void:
	if _leaps >= _LEAPS_PER_TICK:
		return
	var agents: HordeAgents = horde.agents
	var best: int = -1
	var best_gap: float = INF
	for index in horde.query_circle(from, _LEAP_REACH):
		var gap: float = from.distance_squared_to(agents.positions[index])
		if agents.wounds[index] > 0 and gap < best_gap and not is_hot(agents.positions[index]):
			best_gap = gap
			best = index
	if best == -1:
		return
	_leaps += 1
	BloodRain.of(self).toss(from + Vector3.UP, agents.positions[best], _LEAP_TIME, null, 0.8, 0.3)


func _get_strength() -> float:
	return player.stats.get_damage_multiplier(Schools.School.FIRE)


func _forget_cold() -> void:
	for cells: Dictionary in [_heat, _lit]:
		for cell: Vector2i in cells.keys():
			if cells[cell] <= _tick:
				cells.erase(cell)


func _cell_at(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / _CELL), floori(place.z / _CELL))
