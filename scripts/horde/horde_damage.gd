class_name HordeDamage
extends RefCounted
## Applies hits and pulls to swarm enemies and reports the deaths.
##
## Owned by HordeSim. Attacks do not call this directly. They call
## HordeSim.damage_agent() or Hits, which end up here.
##
## Rules applied here:
##   Shield    A blow on the front of a shield goes into it. See HordeShields.
##   Stagger   An enemy that is being knocked back takes extra cut damage.
##   Repeats   A cut may land a second time. See HitInfo.strikes_twice.
##   Armor     A cut on the open side of a heavy enemy hits harder.
##   Limbs     A cut that leaves an enemy alive can take a limb off it, and
##             a hit that `throws` sends it flying. See HordeBodies.
##   Execute   A hit with `execute_below` kills an enemy left at or under
##             that share of its health.
##   Cold      A cut can let the cold in, or kill a white enemy. See
##             ColdSteelRule.
##   Warrant   A cut beheads a Condemned enemy. See DeathWarrantRule.
##   Wounds    A Blood hit opens wounds on an enemy it leaves alive.
##             See Wounds.
##   Status    HordeStatus changes the damage (a Frozen or Corrupted enemy
##             takes more) and applies the status the hit carries.
## A killed enemy stays in the arrays, marked dead, until remove_dead().

## Share of a hit's force that pushes an enemy that survives it.
const _KNOCKBACK_SHARE: float = 0.7
## Knockback speed above which an enemy counts as staggered, in m/s.
const _STAGGER_SPEED: float = 2.0
const _STAGGER_CUT_BONUS: float = 1.5
## Overkill of a death that must come apart. Above DeathDirector's limit.
## How many of those that hard ice kills break apart. The others fall as they are.
const _ICE_BREAKS: float = 0.5
const _SHRED_OVERKILL: float = 5.0
## A pulled enemy this close to the centre of the pull stops, in meters.
const _PULL_REST_DISTANCE: float = 0.4
## Whether the hit that kills also leaves its mark and its sparks on the body. Off
## for now: only blood and the body itself show a death.
const MARKS_DEATHS: bool = false

var _sim: HordeSim
var _dead: PackedInt32Array = PackedInt32Array()
var _log: DamageLog
var _has_looked_for_log: bool = false


func _init(sim: HordeSim) -> void:
	_sim = sim


## Hits one enemy. `direction` is the flat direction the hit travels in.
func hit(index: int, hit_info: HitInfo, direction: Vector3) -> void:
	_strike(index, hit_info, direction)
	if hit_info.strikes_twice and _sim.agents.healths[index] > 0.0:
		SlashFlash.repeat(_sim, _sim.agents.positions[index], direction)
		_strike(index, hit_info, direction)
	if hit_info.strikes_back and _sim.agents.healths[index] > 0.0:
		SlashFlash.repeat(_sim, _sim.agents.positions[index], -direction)
		var was_secondary: bool = hit_info.is_secondary
		hit_info.is_secondary = true
		_strike(index, hit_info, -direction)
		hit_info.is_secondary = was_secondary


## Removes a living enemy with the dead of this tick. Nobody hears of it.
func take_out(index: int) -> void:
	if _sim.agents.healths[index] > 0.0:
		_sim.agents.healths[index] = 0.0
		_dead.append(index)


## Kills an enemy that HordeBodies kept on its feet. See stand().
func finish(index: int, hit_info: HitInfo, direction: Vector3) -> void:
	_dead.append(index)
	var type: EnemyType = _sim.enemy_types[_sim.agents.type_ids[index]]
	_sim.agent_killed.emit(_describe_death(index, type, hit_info, direction, 0.0))


func _strike(index: int, hit_info: HitInfo, direction: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	var health: float = agents.healths[index]
	if health <= 0.0:
		return
	var type: EnemyType = _sim.enemy_types[agents.type_ids[index]]
	if agents.shields[index] > 0.0 and _sim.shields.stop(index, hit_info, direction):
		return
	_sim.status.rift.hit_way = direction
	var damage: float = hit_info.damage * _sim.status.react(index, hit_info)
	damage *= _sim.hit_bonus.get_scale(agents.positions[index], health / agents.max_healths[index])
	if hit_info.kind == HitInfo.Kind.CUT and _is_staggered(agents, index):
		damage *= _STAGGER_CUT_BONUS
	if hit_info.kind == HitInfo.Kind.CUT and type.is_heavy:
		damage *= _sim.bodies.get_opening_scale(index, hit_info, direction)
	_sim.status.ice.note_damage(index, hit_info, damage)
	_sim.status.marks.note_damage(index, hit_info, damage)
	var health_before: float = health
	health -= damage
	# Fire or snow on a body only flickers, or the whole crowd looks white.
	var is_lick: bool = (hit_info.school == Schools.School.FIRE or hit_info.school == Schools.School.FROST) and hit_info.force <= 0.0
	# Lightning strikes too often for a full flash each time. So does Gravity Area.
	is_lick = is_lick or hit_info.school == Schools.School.LIGHTNING or hit_info.source == &"gravity_area"
	agents.flash_times[index] = maxf(agents.flash_times[index], MannequinSpec.FLASH_TIME * (0.3 if is_lick else 1.0))
	agents.flash_schools[index] = hit_info.school + 1

	var steel: ColdSteelRule = _sim.status.ice.steel
	if steel != null and hit_info.kind == HitInfo.Kind.CUT and steel.note_cut(index, hit_info, direction, damage):
		health = minf(health, 0.0)
	var warrant: DeathWarrantRule = _sim.status.marks.warrant
	if warrant != null and hit_info.kind == HitInfo.Kind.CUT and warrant.note_cut(index, hit_info, direction):
		health = minf(health, 0.0)
	if health > 0.0 and hit_info.execute_below > 0.0 and not type.is_heavy:
		if health <= agents.max_healths[index] * hit_info.execute_below:
			health = 0.0
	if hit_info.kills_felled and agents.body_flags[index] & HordeBodies.Flag.FELLED:
		health = 0.0
		if _sim.bodies.stand(index, hit_info, direction):
			_record(hit_info.source, health_before)
			return
	_record(hit_info.source, health_before - maxf(health, 0.0))
	if health > 0.0 or MARKS_DEATHS:
		_mark(index, hit_info, direction, health <= 0.0, is_lick)
	if health > 0.0:
		if not is_lick:
			_sim.voices.yelp(index)
		var push: float = hit_info.force * _KNOCKBACK_SHARE * type.knockback_scale
		agents.healths[index] = health
		agents.knock_x[index] += direction.x * push
		agents.knock_z[index] += direction.z * push
		if hit_info.kind == HitInfo.Kind.CUT:
			_sim.bodies.cut(index, hit_info, direction)
		if hit_info.school == Schools.School.FORCE and not hit_info.is_secondary and _sim.wounds.grip != null and agents.wounds[index] > 0:
			_sim.wounds.grip.note_hit(index)
		if hit_info.wounds > 0:
			_sim.wounds.open(index, hit_info.wounds, hit_info.get_wound_damage())
		if hit_info.bursts_wounds and _sim.wounds.burst(index) > 0 and agents.healths[index] <= 0.0:
			return
		if hit_info.throws:
			var throw: Vector3 = (direction + Vector3.UP * hit_info.lift) * hit_info.force
			if hit_info.school == Schools.School.FORCE:
				_sim.bodies.force.throw(index, throw, hit_info.impact_damage, hit_info.source)
			else:
				_sim.bodies.throw(index, throw, hit_info.impact_damage, hit_info.source)
		elif hit_info.school != Schools.School.FORCE or hit_info.force <= 0.0 or hit_info.is_secondary:
			return
		elif _sim.bodies.force.souls != null and _sim.bodies.force.souls.take(index, direction):
			return
		elif _sim.bodies.force.slides != null:
			_sim.bodies.force.slides.take(index, direction * hit_info.force, hit_info.source)
		return

	agents.healths[index] = 0.0
	_dead.append(index)
	_sim.agent_killed.emit(_describe_death(index, type, hit_info, direction, -health / maxf(agents.max_healths[index], 1.0)))


## Hits each enemy on the list, pushing it away from `center`. Returns how
## many were hit.
func hit_circle(targets: PackedInt32Array, center: Vector3, hit_info: HitInfo) -> int:
	var positions: PackedVector3Array = _sim.agents.positions
	for index in targets:
		var away: Vector3 = positions[index] - center
		away.y = 0.0
		if away.length_squared() < 0.0001:
			away = Vector3.FORWARD
		hit(index, hit_info, away.normalized())
	return targets.size()


## Drags each enemy on the list toward `center` at up to `speed` m/s. An
## enemy that resists knockback resists the pull as much.
func pull(targets: PackedInt32Array, center: Vector3, speed: float) -> void:
	var agents: HordeAgents = _sim.agents
	for index in targets:
		var inward: Vector3 = center - agents.positions[index]
		inward.y = 0.0
		var distance: float = inward.length()
		if distance < _PULL_REST_DISTANCE:
			agents.knock_x[index] = 0.0
			agents.knock_z[index] = 0.0
			continue
		var pace: float = speed * _sim.enemy_types[agents.type_ids[index]].knockback_scale
		agents.knock_x[index] = inward.x / distance * pace
		agents.knock_z[index] = inward.z / distance * pace


## Counts the health an enemy actually lost, for the damage breakdown.
## What the hit leaves on the body: a mark in the shape of its school, and sparks
## where steel bites.
func _mark(index: int, hit_info: HitInfo, direction: Vector3, is_kill: bool, is_lick: bool) -> void:
	var chest: float = _sim.enemy_types[_sim.agents.type_ids[index]].body_scale
	var place: Vector3 = _sim.agents.positions[index]
	if hit_info.kind == HitInfo.Kind.CUT and hit_info.school == Schools.School.BLADE and not hit_info.is_secondary:
		SteelSparks.fire(_sim, place + Vector3.UP * chest, direction)
	if not is_lick or is_kill:
		ImpactFx.show_hit(_sim, place + Vector3.UP * chest * 1.05, direction, hit_info, is_kill)


func _record(source: StringName, amount: float) -> void:
	if not _has_looked_for_log:
		_has_looked_for_log = true
		_log = DamageLog.find(_sim)
	if _log != null:
		_log.record(source, amount)


## Removes the enemies killed since the last call. Highest index first, so
## moving the last enemy into a gap never moves one that is still listed.
func remove_dead() -> void:
	if _dead.is_empty():
		return
	_dead.sort()
	for n in range(_dead.size() - 1, -1, -1):
		_sim.agents.remove(_dead[n])
	_dead.clear()


func _is_staggered(agents: HordeAgents, index: int) -> bool:
	if agents.body_flags[index] & HordeBodies.Flag.HELPLESS:
		return true
	return absf(agents.knock_x[index]) + absf(agents.knock_z[index]) > _STAGGER_SPEED


func _describe_death(index: int, type: EnemyType, hit_info: HitInfo, direction: Vector3, overkill: float) -> DeathInfo:
	var death: DeathInfo = DeathInfo.new()
	death.position = _sim.agents.positions[index]
	death.yaw = _sim.agents.yaws[index]
	death.body_scale = type.body_scale
	death.tint = type.tint
	death.velocity = (direction + Vector3.UP * hit_info.lift) * hit_info.force
	death.kind = hit_info.kind
	# Heavy enemies keep their open armor sides in the higher bits.
	death.missing = _sim.agents.missing[index] & ((1 << MannequinSpec.PART_COUNT) - 1)
	death.overkill = overkill
	if hit_info.shreds and not type.is_heavy:
		death.overkill = maxf(overkill, _SHRED_OVERKILL)
	if hit_info.keeps_whole:
		death.overkill = 0.0
	death.shatters = hit_info.is_ice and randf() < _ICE_BREAKS
	death.bore = hit_info.bore
	death.cut_height = hit_info.cut_height
	death.cut_diagonal = hit_info.cut_diagonal
	if _sim.status.marks.warrant != null and _sim.status.marks.warrant.beheaded_index == index:
		death.cut_height = SliceRules.CUT_AT_NECK
		death.cut_diagonal = false
	death.is_secondary = hit_info.is_secondary
	death.source = hit_info.source
	death.school = hit_info.school
	death.feeds = hit_info.feeds
	death.thrown = hit_info.thrown
	death.pins = hit_info.pins
	death.is_heavy_blow = hit_info.is_heavy_blow
	if hit_info.vanishes:
		death.vanishes = true
		death.position.y = _sim.nav.height_at(death.position)
	death.xp_value = type.xp_value
	death.type = type
	_sim.status.on_death(index, death)
	if hit_info.wounds > 0 or _sim.agents.wounds[index] > 0:
		_sim.wounds.on_death(index)
	return death
