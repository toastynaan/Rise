class_name ArmyCombat
extends RefCounted
## Makes summons attack, and lets the swarm hurt them.
##
## Owned by ArmySim. ArmyBrain has already chosen what each summon wants
## to hit (ArmySim.aims). This script strikes when the target is in range
## and the summon's cooldown is over.
##
## Summon damage grows with the player's Spirit, the ability's upgrades and
## an active Command.
##
## Traits handled here:
##   army_blades   warriors cut, so their kills slice

## Seconds between checks for enemies touching a summon.
const _HURT_INTERVAL: float = 0.6
## How far past its own radius an enemy can hurt a summon, in meters.
const _HURT_REACH: float = 0.55
## How hard a slam hits walls. Breakable walls need their `break_force`.
const _SLAM_WALL_FORCE: float = 18.0

## The ability each kind of summon's damage is counted under.
const _SOURCES: Array[StringName] = [&"raise_dead", &"shadow_archer", &"bone_colossus"]

var _army: ArmySim
var _dead: Array[int] = []


func _init(army: ArmySim) -> void:
	_army = army


func step(delta: float) -> void:
	var agents: HordeAgents = _army.agents
	for index in agents.count:
		agents.flash_times[index] = maxf(agents.flash_times[index] - delta, 0.0)
		var unit: int = agents.type_ids[index]
		agents.attack_cooldowns[index] -= delta * _army.rate_scales[unit]
		if agents.attack_cooldowns[index] <= 0.0 and _army.aims[index].is_finite():
			_try_attack(index, _army.get_type(unit))
		_army.hurt_timers[index] -= delta
		if _army.hurt_timers[index] <= 0.0:
			_army.hurt_timers[index] = _HURT_INTERVAL
			_take_contact_damage(index)
	_remove_dead()


func _try_attack(index: int, type: SummonType) -> void:
	var agents: HordeAgents = _army.agents
	var unit: int = agents.type_ids[index]
	var position: Vector3 = agents.positions[index]
	var aim: Vector3 = _army.aims[index]
	var to_aim: Vector3 = aim - position
	to_aim.y = 0.0
	if to_aim.length() > type.attack_range:
		return
	agents.attack_cooldowns[index] = type.attack_interval
	var radius: float = type.hit_radius * _army.area_scales[unit]
	var hit: HitInfo = _make_hit(unit, type)

	match type.attack:
		SummonType.Attack.MELEE:
			Hits.circle(_army, position + to_aim.normalized() * 0.8, radius, hit)
		SummonType.Attack.RANGED:
			Hits.circle(_army, aim, radius, hit)
			ArrowTrail.spawn(Level.of(_army), position + Vector3.UP * 1.3, aim + Vector3.UP * 0.9)
		SummonType.Attack.SLAM:
			Hits.circle(_army, position, radius, hit)
			# The Colossus is how a Necromancy build breaks walls.
			Destruction.blast(_army.get_tree(), position, radius, _SLAM_WALL_FORCE)
			BlastRing.spawn(Level.of(_army), position, radius)
			Sfx.play(&"impact", -6.0)


func _make_hit(unit: int, type: SummonType) -> HitInfo:
	var player: PlayerController = _army.player
	var hit: HitInfo = HitInfo.new()
	hit.damage = type.contact_damage * _army.damage_scales[unit] * player.stats.get_summon_damage_multiplier()
	if _army.is_commanded():
		hit.damage *= _army.command_damage_scale
	hit.force = type.hit_force
	hit.source = _SOURCES[unit]
	if type.attack == SummonType.Attack.SLAM:
		hit.lift = 0.5
	if unit == ArmySim.Unit.WARRIOR and player.traits.has(&"army_blades"):
		hit.kind = HitInfo.Kind.CUT
		hit.cut_height = SliceRules.random_cut_height()
	return hit


## The hardest-hitting enemy touching a summon hurts it.
func _take_contact_damage(index: int) -> void:
	var agents: HordeAgents = _army.agents
	var horde: HordeSim = _army.horde
	var damage: float = 0.0
	for enemy_index in horde.query_circle(agents.positions[index], agents.radii[index] + _HURT_REACH):
		damage = maxf(damage, horde.agents.damages[enemy_index])
	if damage <= 0.0 or agents.healths[index] <= 0.0:
		return
	agents.healths[index] -= damage * horde.damage_scale
	agents.flash_times[index] = MannequinSpec.FLASH_TIME
	if agents.healths[index] <= 0.0:
		_dead.append(index)


## Hurts every summon within `radius` of `center`.
func hurt_circle(center: Vector3, radius: float, damage: float) -> void:
	hurt_matching(func(position: Vector3, unit_radius: float) -> bool:
		var offset: Vector3 = position - center
		return Vector2(offset.x, offset.z).length() <= radius + unit_radius, damage)


## Hurts every summon that `is_inside` says the attack covers. It is called
## with a summon's position and radius. Boss attacks and explosions come
## through here, by way of EnemyAttacks.
func hurt_matching(is_inside: Callable, damage: float) -> void:
	var agents: HordeAgents = _army.agents
	for index in agents.count:
		if agents.healths[index] <= 0.0 or not is_inside.call(agents.positions[index], agents.radii[index]):
			continue
		agents.healths[index] -= damage
		agents.flash_times[index] = MannequinSpec.FLASH_TIME
		if agents.healths[index] <= 0.0:
			_dead.append(index)


## Highest index first, so removing one never moves another on the list.
func _remove_dead() -> void:
	if _dead.is_empty():
		return
	_dead.sort()
	for n in range(_dead.size() - 1, -1, -1):
		var index: int = _dead[n]
		_show_death(index)
		_army.remove(index)
	_dead.clear()


func _show_death(index: int) -> void:
	var gore: DeathDirector = DeathDirector.find(_army)
	if gore == null:
		return
	var agents: HordeAgents = _army.agents
	var type: SummonType = _army.get_type(agents.type_ids[index])
	var death: DeathInfo = DeathInfo.new()
	death.position = agents.positions[index]
	death.yaw = agents.yaws[index]
	death.body_scale = type.body_scale
	death.tint = type.tint
	death.velocity = Vector3(randf_range(-2.0, 2.0), 4.0, randf_range(-2.0, 2.0))
	gore.show_summon_death(death)
