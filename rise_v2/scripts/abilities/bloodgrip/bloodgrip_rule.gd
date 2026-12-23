class_name BloodgripRule
extends TraitRule
## The rule of the Bloodgrip Fusion (Blood + Force). Runs while the player
## has the "bloodgrip" trait. See BloodRules.
##
## When Force hits a Bleeding enemy, that enemy is yanked into the nearest
## other Bleeding one. Both are hurt and fall down, and both then carry the
## wounds of the two together. A Bleeding enemy that Force has thrown is
## yanked when it lands.
##
## Bosses are not moved. The nearest light Bleeding enemy is yanked into
## them instead.
##
## HordeDamage and BigEnemy report the hits through `horde.wounds.grip`. The
## hit only books a yank, which starts in the next tick, so a hit on a whole
## crowd costs little.

const SOURCE: StringName = &"bloodgrip"
const DAMAGE: float = 9.0
## Seconds before the same enemy can be yanked again.
const _REST: float = 2.0
const _REACH: float = 12.0
const _SPEED: float = 26.0
const _SHORTEST: float = 0.14
const _LONGEST: float = 0.42
const _YANKS_PER_TICK: int = 5
const _MOST_YANKS: int = 40
const _MOST_BOOKED: int = 80
## A booked yank waits this long for an enemy that something holds.
const _PATIENCE: float = 0.5
## Bosses pull at most one enemy into themselves in this time.
const _BOSS_REST: float = 0.35
const _STRING_WIDTH: float = 0.05
const _CHEST: float = 1.1
const _BUSY: int = HordeBodies.Flag.HANGING | HordeBodies.Flag.STANDING


## One enemy on its way into another.
class Yank:
	var serial: int
	var partner: Prey
	var time_left: float


## Yanks that have arrived, since the level began.
var joined_count: int = 0

var _time: float = 0.0
## Seconds left to start each booked yank, by the enemy's serial.
var _booked: Dictionary = {}
## Bosses that Force has just hit.
var _booked_bosses: Array[BigEnemy] = []
var _yanks: Array[Yank] = []
## The time each enemy may be yanked again, by serial, or by a boss's
## instance id made negative.
var _rests: Dictionary = {}
## Whether an ability belongs to Force, by its id.
var _is_force: Dictionary = {}


## Notes a Force hit on a Bleeding enemy.
func note_hit(index: int) -> void:
	var serial: int = horde.agents.serials[index]
	if _booked.size() < _MOST_BOOKED and not _is_resting(serial):
		_booked[serial] = _PATIENCE


## The same for a boss.
func note_boss_hit(enemy: BigEnemy) -> void:
	if enemy not in _booked_bosses and not _is_resting(-enemy.get_instance_id()):
		_booked_bosses.append(enemy)


func _on_horde_ready() -> void:
	horde.wounds.grip = self
	horde.bodies.landed.connect(_on_landed)


func _end() -> void:
	horde.wounds.grip = null
	horde.bodies.landed.disconnect(_on_landed)


func _step(delta: float) -> void:
	_time += delta
	_step_yanks(delta)
	if not _booked.is_empty() or not _booked_bosses.is_empty():
		_start_yanks(delta)
	if _rests.size() > 400:
		_forget_rested()


func _on_landed(index: int, _place: Vector3, _speed: float, at_wall: bool) -> void:
	var agents: HordeAgents = horde.agents
	if at_wall or agents.wounds[index] == 0 or agents.healths[index] <= 0.0:
		return
	if _belongs_to_force(agents.impact_sources[index]):
		note_hit(index)


func _start_yanks(delta: float) -> void:
	var bleeding: PackedInt32Array = _find_bleeding()
	var started: int = 0
	for enemy: BigEnemy in _booked_bosses:
		if is_instance_valid(enemy) and enemy.is_alive() and _yank_into_boss(enemy, bleeding):
			started += 1
	_booked_bosses.clear()
	for serial: int in _booked.keys():
		if started >= _YANKS_PER_TICK or _yanks.size() >= _MOST_YANKS:
			return
		var index: int = horde.agents.find(serial)
		_booked[serial] -= delta
		if index == -1 or horde.agents.wounds[index] == 0 or _booked[serial] <= 0.0:
			_booked.erase(serial)
			continue
		if not _is_free(index):
			continue
		_booked.erase(serial)
		var partner: Prey = _find_partner(index, bleeding)
		if partner != null:
			started += 1
			_yank(index, partner)


func _find_bleeding() -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var agents: HordeAgents = horde.agents
	for index in agents.count:
		if agents.wounds[index] > 0 and agents.healths[index] > 0.0:
			found.append(index)
	return found


func _find_partner(index: int, bleeding: PackedInt32Array) -> Prey:
	var agents: HordeAgents = horde.agents
	var place: Vector3 = agents.positions[index]
	var best: int = -1
	var best_gap: float = _REACH * _REACH
	for other in bleeding:
		var gap: float = place.distance_squared_to(agents.positions[other])
		if gap < best_gap and other != index and agents.body_flags[other] & HordeSteering.IN_AIR == 0:
			best_gap = gap
			best = other
	for enemy in Hits.get_big_enemies(self):
		var distance: float = maxf(enemy.get_flat_distance_to(place) - enemy.radius, 0.0)
		if enemy.status.wounds > 0 and distance * distance < best_gap:
			return Prey.of_boss(self, enemy)
	if best == -1:
		return null
	return Prey.of_index(horde, best)


func _yank_into_boss(enemy: BigEnemy, bleeding: PackedInt32Array) -> bool:
	var agents: HordeAgents = horde.agents
	var best: int = -1
	var best_distance: float = _REACH
	for index in bleeding:
		var distance: float = enemy.get_flat_distance_to(agents.positions[index]) - enemy.radius
		if distance < best_distance and not horde.is_agent_heavy(index) and _is_free(index) and not _is_resting(agents.serials[index]):
			best_distance = distance
			best = index
	if best == -1:
		return false
	_rests[-enemy.get_instance_id()] = _time + _BOSS_REST
	_yank(best, Prey.of_boss(self, enemy))
	return true


func _yank(index: int, partner: Prey) -> void:
	var agents: HordeAgents = horde.agents
	var place: Vector3 = agents.positions[index]
	var target: Vector3 = partner.get_place()
	var gap: Vector3 = (target - place).slide(Vector3.UP)
	# It stops where the two bodies meet, not inside the other one.
	target -= gap.limit_length(0.5 * partner.get_size())
	var yank: Yank = Yank.new()
	yank.serial = agents.serials[index]
	yank.partner = partner
	yank.time_left = clampf(gap.length() / _SPEED, _SHORTEST, _LONGEST)
	_yanks.append(yank)
	_rests[yank.serial] = _time + _REST
	horde.bodies.force.lob(index, target, 0.0, 0.0, SOURCE, yank.time_left)
	if partner.get_index() != -1:
		horde.bodies.hold(partner.get_index(), yank.time_left, 0.0)
	Sfx.play(&"grasp", -12.0)


func _step_yanks(delta: float) -> void:
	var strings: RedStrings = null
	for n in range(_yanks.size() - 1, -1, -1):
		var yank: Yank = _yanks[n]
		yank.time_left -= delta
		var index: int = horde.agents.find(yank.serial)
		if index == -1 or not yank.partner.is_alive():
			_yanks.remove_at(n)
		elif yank.time_left <= 0.0:
			_yanks.remove_at(n)
			_join(index, yank.partner)
		else:
			if strings == null:
				strings = RedStrings.of(self)
			strings.draw(horde.get_agent_position(index) + Vector3.UP * _CHEST, yank.partner.get_place() + Vector3.UP * _CHEST * yank.partner.get_size(), _STRING_WIDTH)


## The two have met.
func _join(index: int, partner: Prey) -> void:
	joined_count += 1
	var place: Vector3 = horde.get_agent_position(index)
	partner.join(index)
	horde.bodies.put_down(index)
	if partner.get_index() != -1:
		horde.bodies.put_down(partner.get_index())
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, DAMAGE, 3.0, Schools.School.FORCE)
	hit.is_secondary = true
	hit.source = SOURCE
	var way: Vector3 = (partner.get_place() - place).slide(Vector3.UP).normalized()
	partner.strike(hit, way)
	horde.damage_agent(index, hit, -way)
	SpilledBlood.of(self).spill(place, 0.7)
	BloodFx.ring(self, place, 1.1)
	BloodFx.spray(self, place + Vector3.UP * _CHEST, Vector3.UP, 0.8)
	Sfx.play(&"impact", -9.0)


func _is_free(index: int) -> bool:
	return horde.agents.body_flags[index] & _BUSY == 0 and horde.agents.throw_marks[index] & (ForceThrows.Mark.CARRIED | ForceThrows.Mark.WAITING) == 0


func _is_resting(key: int) -> bool:
	return _rests.get(key, 0.0) > _time


func _forget_rested() -> void:
	for key: int in _rests.keys():
		if _rests[key] <= _time:
			_rests.erase(key)


func _belongs_to_force(source: StringName) -> bool:
	if not _is_force.has(source):
		var definition: AbilityDefinition = player.ability_pool.find(source) if source != &"" else null
		_is_force[source] = definition != null and definition.school == Schools.School.FORCE
	return _is_force[source]
