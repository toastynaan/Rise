class_name ArmyCombat
extends RefCounted
## Makes summons attack.
##
## Owned by ArmySim. ArmyBrain has already chosen what each summon wants
## to hit (Summon.aim). A summon in reach raises its arms, and the blow
## lands after the type's `wind_up`.
##
## Damage grows with the player's Might, the ability's upgrades and an
## active Command. See ArmySim.make_hit().
##
## Traits handled here:
##   deathblade     warriors cut, so their kills slice
##   stolen_curses  summons pass statuses on. See StolenCurses

## How hard a slam hits walls. Breakable walls need their `break_force`.
const _SLAM_WALL_FORCE: float = 18.0
const _SLAM_IMPACT: float = 6.0
const _SLAM_SPIKES: int = 9
## How close to its aim a wraith archer executes.
const _ARROW_REAP: float = 0.7

var _army: ArmySim
var _rain: BlackRain
## Rift Legion: archers that shoot through graves. Null without it.
var below: ArrowsFromBelow


func _init(army: ArmySim) -> void:
	_army = army
	_rain = BlackRain.new(army)


func step(delta: float) -> void:
	_rain.step(delta)
	for summon in _army.summons:
		summon.curse_wait -= delta
		if summon.strike_age >= 0.0:
			_carry_on(summon, delta)
			continue
		var rate: float = 1.0
		if summon.unit >= 0:
			rate = _army.rate_scales[summon.unit]
		summon.attack_wait -= delta * rate
		if summon.attack_wait <= 0.0 and summon.aim.is_finite() and summon.is_up() and not summon.is_led:
			_begin(summon)


## A summon breaks out of the floor and hurts what stands there.
func break_out(summon: Summon) -> void:
	if summon.emerge_hit == null:
		return
	Hits.circle(_army, summon.position, 1.3 + summon.type.radius, summon.emerge_hit)
	summon.emerge_hit = null


func _begin(summon: Summon) -> void:
	var type: SummonType = summon.type
	if type.attack == SummonType.Attack.NONE:
		return
	var way: Vector3 = summon.aim - summon.position
	way.y = 0.0
	if way.length() > type.attack_range:
		return
	summon.face(way)
	summon.strike_age = 0.0
	summon.attack_wait = type.attack_interval


## Runs a strike. The blow lands in the middle of it.
func _carry_on(summon: Summon, delta: float) -> void:
	var before: float = summon.strike_age
	summon.strike_age += delta
	if before < summon.type.wind_up and summon.strike_age >= summon.type.wind_up and summon.is_up() and not summon.is_led:
		_land(summon)
	if summon.strike_age >= summon.type.get_strike_time():
		summon.strike_age = -1.0


func _land(summon: Summon) -> void:
	var type: SummonType = summon.type
	var radius: float = type.hit_radius
	if summon.unit >= 0:
		radius *= _army.area_scales[summon.unit]
	var hit: HitInfo = _army.make_hit(summon, type.contact_damage)
	hit.force = type.hit_force
	if type.cuts or (summon.unit == ArmySim.Unit.WARRIOR and _army.has_trait(&"deathblade")):
		hit.kind = HitInfo.Kind.CUT
		hit.cut_height = SliceRules.random_cut_height()
		hit.cut_way = summon.get_forward()
	match type.attack:
		SummonType.Attack.MELEE:
			var place: Vector3 = summon.position + summon.get_forward() * (0.45 + type.radius)
			StolenCurses.pass_on(_army, summon, summon.aim)
			_reap(summon, place, radius)
			if summon.kind == ArmySim.Kind.WARRIOR:
				_strike_few(place, radius, hit, _army.target_counts[summon.unit])
			else:
				Hits.circle(_army, place, radius, hit)
		SummonType.Attack.RANGED:
			if summon.aim.is_finite():
				_reap(summon, summon.aim, _ARROW_REAP)
			_shoot(summon, hit, radius)
		SummonType.Attack.SLAM:
			_slam(summon, hit, radius)
	_army.struck.emit(summon)


## A warrior's sword stops in the first body it meets. Upgrades let it cut through more.
func _strike_few(place: Vector3, radius: float, hit: HitInfo, count: int) -> void:
	var struck: Dictionary = {}
	for n in count:
		var foe: Foe = LightningTargets.nearest(_army, place, radius, struck)
		if foe == null:
			return
		struck[foe.get_key()] = true
		foe.strike(hit, foe.get_position() - place)


## A wraith executes the Fading where it strikes.
func _reap(summon: Summon, place: Vector3, radius: float) -> void:
	if not summon.is_wraith:
		return
	var rule: DeathDominionRule = DeathDominionRule.of(_army)
	if rule != null:
		rule.wraiths.reap(summon, place, radius)


func _shoot(summon: Summon, hit: HitInfo, radius: float) -> void:
	if below != null and below.shoot(_army, summon, hit, radius):
		return
	# The target may have died while the bow was drawn.
	if not summon.aim.is_finite():
		return
	var from: Vector3 = summon.position + Vector3.UP * 1.3 + summon.get_forward() * 0.6
	Sfx.play(&"arrow", -10.0)
	if _army.has_rule(&"black_rain") and _rain.count_shot(hit):
		return
	StolenCurses.pass_on(_army, summon, summon.aim)
	_army.arrows.shoot(from, summon.aim, hit, radius, _army.has_rule(&"piercing_kills"), _army.has_rule(&"blast_arrows"), _army.has_rule(&"pyre_arrows"), _army.target_counts[ArmySim.Unit.ARCHER])


func _slam(summon: Summon, hit: HitInfo, radius: float) -> void:
	radius *= summon.slam_bonus
	summon.slam_bonus = 1.0
	StolenCurses.pass_on(_army, summon, summon.aim)
	hit.lift = 0.7
	hit.throws = true
	hit.impact_damage = _SLAM_IMPACT
	Hits.circle(_army, summon.position, radius, hit)
	if _army.has_rule(&"buried_fist"):
		BuriedFists.strike(_army, summon, hit, radius)
	# The Colossus is how a Necromancy build breaks walls.
	Destruction.blast(_army.get_tree(), summon.position, radius, _SLAM_WALL_FORCE)
	var front: Vector3 = summon.position + summon.get_forward() * radius * 0.45
	GraveFlash.spawn(Level.of(_army), front, radius, 0.7)
	_army.sprouts.spears(front, radius * 0.6, _SLAM_SPIKES, 0.9, 0.15)
	_army.bones.dirt(front, 12, 6.0, radius * 0.5)
	if summon.position.distance_to(_army.player.global_position) < 14.0:
		GameEvents.camera_shake_requested.emit(0.18)
	Sfx.play(&"impact", -6.0)
