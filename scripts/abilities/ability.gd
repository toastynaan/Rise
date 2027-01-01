class_name Ability
extends Node3D
## Base script for an automatic ability. One node per ability the player
## owns, made by AbilityLoadout as a child of Player/Abilities.
##
## This base runs the cooldown. When it runs out, _activate() is called.
## A new ability extends this script and overrides _activate().
##
## Numbers come from the ability's data file through value(), for example
## value("damage"). Each upgrade card adds one rank and raises one number.
##
## Its grades say how well it uses the player's damage, attack speed and
## damage over time. make_hit() and get_rate() apply them. See AbilityGrades.
##
## Extra projectiles come from passives and finds. An ability that adds them
## to its own volley overrides adds_projectiles() and asks
## get_extra_count(). Any other one goes off again just after, at a lower
## strength: see _repeat().
##
## The tier decides what the ability does and how many ranks it can hold.
## What it gained at each tier is in get_milestones(). A script asks for a
## switch with is_on("cuts_walls"). See AbilityTier and AbilityMilestone.

## Seconds until an ability fires again when Blood Price repeats it.
const _ECHO_DELAY: float = 0.25
## No ability fires more often than this in a second. The attack speed that
## is left over makes it hit harder.
const MOST_PER_SECOND: float = 6.0
## What an extra projectile deals, and how many are shown at most. Any more
## make those shown stronger.
const EXTRA_SHARE: float = 0.6
const MOST_EXTRA: int = 8
## Damage each card gives after the ability is maxed.
const EXTRA_RANK_SHARE: float = 0.02
## Seconds between two repeats of an ability that has no projectiles.
const _REPEAT_GAP: float = 0.2

var definition: AbilityDefinition
var player: PlayerController
## 1 when first picked, plus one for every upgrade step taken.
var rank: int = 1
## Cards taken after it was maxed.
var extra_ranks: int = 0
var tier: AbilityTier.Tier = AbilityTier.Tier.COMMON
## How many of its tiers were bought with cards. See lift_tier().
var bought_tiers: int = 0
## Its name after a class has remade it, for example "Hellfire". Empty for
## an ability with its own name.
var new_name: String = ""
## The share of its damage that whatever it makes right now deals. Below 1
## for an extra projectile.
var shot_share: float = 1.0

var _cooldown_left: float = 0.6
## Steps taken of each upgrade, by stat name.
var _steps: Dictionary = {}
var _values: Dictionary = {}
## What the ability gained at each tier, oldest first.
var _milestones: Array[AbilityMilestone] = []
## Its grades now, by AbilityGrades.Kind.
var _grades: Array[int] = [0, 0, 0]
## Steps each grade was raised during the run. See raise_grade().
var _raises: Array[int] = [0, 0, 0]
## The grades of a merged ability, which come from its two parts. Empty for
## any other.
var _inherited: Array[int] = []
var _repeats_left: int = 0
var _repeat_wait: float = 0.0
var _repeat_gap: float = 0.0
var _repeat_share: float = 1.0


## Called by AbilityLoadout before the node enters the scene.
func setup(ability_definition: AbilityDefinition, owner_player: PlayerController) -> void:
	definition = ability_definition
	player = owner_player
	name = String(ability_definition.id).to_pascal_case()
	_work_out()


## The number called `key` at the ability's current upgrades.
func value(key: String, fallback: float = 0.0) -> float:
	return _values.get(key, fallback)


## True when a switch that a tier sets is on.
func is_on(key: String) -> bool:
	return value(key) >= 1.0


func get_steps() -> Dictionary:
	return _steps


func get_milestones() -> Array[AbilityMilestone]:
	return _milestones


## How well it uses one kind of bonus: an AbilityGrades.Grade.
func get_grade(kind: AbilityGrades.Kind) -> int:
	return _grades[kind]


func get_grades() -> Array[int]:
	return _grades


## What its grades would be with one more form.
func get_grades_with(form: AbilityMilestone) -> Array[int]:
	if form.grades.is_empty():
		return _grades
	return _add_raises(form.grades)


## Raises a grade by one letter for the rest of the run. False when it is an
## A already, or a dash.
func raise_grade(kind: AbilityGrades.Kind) -> bool:
	if _grades[kind] == AbilityGrades.Grade.NONE or _grades[kind] == AbilityGrades.Grade.A:
		return false
	_raises[kind] += 1
	refresh()
	return true


func get_raises() -> Array[int]:
	return _raises


func get_inherited_grades() -> Array[int]:
	return _inherited


## Puts back grades from another ability, or from the floor below.
func set_grades(raises: Array[int], inherited: Array[int]) -> void:
	_raises = raises.duplicate()
	_inherited = inherited.duplicate()
	refresh()


## The names of what it gained by choice, for example "  ·  Crosscut".
func get_form_text() -> String:
	var text: String = ""
	for form in _milestones:
		var is_shown: bool = form.tier == AbilityTier.Tier.RARE or form.fusion != &""
		if is_shown and form.title != get_display_name():
			text += "  ·  " + form.title
	return text


## Its name for the screens.
func get_display_name() -> String:
	if new_name.is_empty():
		return definition.display_name
	return new_name


## The highest rank its tier allows.
func get_max_rank() -> int:
	var limits: Array[int] = AbilityTier.MAX_RANK
	if definition.is_merged:
		limits = AbilityTier.MERGED_MAX_RANK
	return mini(limits[tier], definition.get_total_ranks())


## True when it cannot gain a rank before its tier goes up.
func is_capped() -> bool:
	return rank >= get_max_rank()


## The tier a card would raise it to next, or -1.
func get_next_tier() -> int:
	var next: int = definition.get_next_tier(tier, player.fusions.get_held(), _get_mixed(), _milestones)
	if next > AbilityTier.HIGHEST_BY_CARD:
		return -1
	return next


## True when its ranks and its tier are as high as cards can raise them. Each
## further card then gives a little damage. See add_extra_rank().
func is_maxed() -> bool:
	return is_capped() and get_next_tier() == -1


## Every card it has had, for the screens.
func get_shown_rank() -> int:
	return rank + extra_ranks


## One card more than the ability has ranks for.
func add_extra_rank() -> void:
	extra_ranks += 1


## What the ability could gain at a tier.
func get_tier_options(step: int) -> Array[AbilityMilestone]:
	return definition.get_options(step, player.fusions.get_held(), _get_mixed(), _milestones)


func _get_mixed() -> Array[StringName]:
	return player.fusions.get_mixed_for(definition.school)


## Raises the tier. Anything there is no choice about is gained at once.
## The rest is owed: see get_owed_options().
func set_tier(new_tier: int) -> void:
	tier = maxi(tier, new_tier) as AbilityTier.Tier
	_gain_all_given()
	refresh()


## Gains every tier's entry that is the only one there. A choice can bring
## one along, such as the sun that grows out of a form of Fireball.
func _gain_all_given() -> void:
	for step in range(1, tier + 1):
		var options: Array[AbilityMilestone] = get_tier_options(step)
		if options.size() == 1 and not _has_gained(step):
			_milestones.append(options[0])


## Raises the tier for free, because of the player's class. Tiers the
## player had bought with cards come back as ranks.
func lift_tier(new_tier: int) -> void:
	if new_tier <= tier:
		return
	set_tier(new_tier)
	var refund: int = bought_tiers
	bought_tiers = 0
	upgrade_evenly(refund)


## The choice the ability owes the player, lowest tier first. Empty when
## it owes none.
func get_owed_options() -> Array[AbilityMilestone]:
	for step in range(1, tier + 1):
		if not _has_gained(step):
			var options: Array[AbilityMilestone] = get_tier_options(step)
			if not options.is_empty():
				return options
	return []


## A Fusion transformation the ability could take now, or null. Used for
## an ability that was already Epic when it became possible.
func get_open_transformation() -> AbilityMilestone:
	for form in _milestones:
		if form.fusion != &"":
			return null
	for step in range(1, tier + 1):
		for form in get_tier_options(step):
			if form.fusion != &"":
				return form
	return null


func choose_milestone(form: AbilityMilestone) -> void:
	_milestones.append(form)
	_gain_all_given()
	refresh()


## Puts back upgrades, tier and forms carried over from the floor below.
func restore(steps: Dictionary, milestones: Array[AbilityMilestone], carried_tier: int = 0) -> void:
	_steps = steps.duplicate()
	_milestones = milestones.duplicate()
	tier = carried_tier as AbilityTier.Tier
	refresh()


func _has_gained(step: int) -> bool:
	for form in _milestones:
		if form.tier == step:
			return true
	return false


## Adds upgrade steps. `rolls` maps a stat name to the steps to add.
func upgrade(rolls: Dictionary) -> void:
	for stat: String in rolls:
		var entry: AbilityUpgrade = definition.find_upgrade(stat)
		if entry != null:
			_steps[stat] = mini(_steps.get(stat, 0) + int(rolls[stat]), entry.max_steps)
	refresh()


## Adds `count` steps, one to each upgrade in turn. For the sandbox and
## tests, where the result should not depend on luck.
func upgrade_evenly(count: int) -> void:
	var left: int = count
	while left > 0 and rank < definition.get_total_ranks():
		for entry in definition.upgrades:
			if left > 0 and entry.has_room(_steps.get(entry.stat, 0), _count_rank()):
				_steps[entry.stat] = _steps.get(entry.stat, 0) + 1
				left -= 1
		rank = _count_rank()
	refresh()


## Works the numbers out again. Called after every upgrade, and once by
## AbilityLoadout when the ability has entered the scene.
func refresh() -> void:
	_work_out()
	rank = _count_rank()
	_on_upgraded()


func _work_out() -> void:
	_values = definition.get_values(_steps, _milestones)
	_grades = _inherited.duplicate()
	if _grades.is_empty():
		_grades = AbilityGrades.of(definition, _milestones)
	_grades = _add_raises(_grades)


## `grades` with the steps it was raised by.
func _add_raises(grades: Array[int]) -> Array[int]:
	var result: Array[int] = grades.duplicate()
	for kind in AbilityGrades.COUNT:
		if result[kind] != AbilityGrades.Grade.NONE:
			result[kind] = mini(result[kind] + _raises[kind], AbilityGrades.Grade.A)
	return result


## Ends the cooldown at once.
func make_ready() -> void:
	_cooldown_left = 0.0


## 0 when the ability is about to fire, 1 just after it fired.
func get_cooldown_ratio() -> float:
	var cooldown: float = value("cooldown", 1.0)
	return clampf(_cooldown_left / cooldown, 0.0, 1.0)


## How fast its cooldown runs, with its grade for attack speed. 1 is normal.
func get_rate() -> float:
	return player.stats.get_school_rate(definition.school, _get_scale(AbilityGrades.Kind.SPEED))


## How much harder it hits because it cannot fire any faster. 1 is normal.
## Override in an ability that does not fire on its cooldown.
func get_overflow() -> float:
	return maxf(get_rate() / (MOST_PER_SECOND * value("cooldown", 1.0)), 1.0)


func _physics_process(delta: float) -> void:
	_step_repeats(delta)
	_cooldown_left -= delta * get_rate()
	if _cooldown_left > 0.0:
		return
	if _activate():
		_fire_from_second_place()
		player.offense.report_fired(self)
		_cooldown_left = maxf(value("cooldown", 1.0), get_rate() / MOST_PER_SECOND)
		_plan_repeats(_cooldown_left / get_rate())
		if player.blood.claim_echo(definition.school) or player.offense.claim_double_cast():
			_cooldown_left = minf(_ECHO_DELAY, _cooldown_left)
	else:
		# Nothing to aim at. Look again shortly.
		_cooldown_left = 0.15


## Fires once more from the place the player has just left, if the Stormrunner's
## Two Places at Once asks for it.
func _fire_from_second_place() -> void:
	var place: Vector3 = player.offense.claim_second_place(definition.school)
	if not place.is_finite():
		return
	var here: Vector3 = player.global_position
	player.global_position = place
	_activate()
	player.global_position = here
	LightningFx.burst(self, place, 1.2)


## Override and return true in an ability that adds extra projectiles to its
## own volley.
func adds_projectiles() -> bool:
	return false


## How many extra projectiles to show, at most `most`.
func get_extra_count(most: int = MOST_EXTRA) -> int:
	return mini(_count_extra(), most)


## Sets how hard projectile `n` of a volley hits, counted from 0. The ability
## has `own` of them without the extra ones. Set shot_share back to 1 after
## the volley.
func set_share(n: int, own: int, most: int = MOST_EXTRA) -> void:
	shot_share = 1.0
	if n >= own:
		shot_share = _get_extra_share(get_extra_count(most))


## What one hit deals that stands for a whole volley: `own` projectiles and
## the extra ones, which are weaker.
func get_volley_share(own: int) -> float:
	return (own + EXTRA_SHARE * _count_extra()) / (own + get_extra_count())


## Where projectile `n` flies in a fan, counted from the middle. The extra
## ones join on the outside, in turns.
static func get_fan_place(n: int, own: int) -> float:
	if n < own:
		return n - (own - 1) * 0.5
	var place: float = (own - 1) * 0.5 + (n - own) / 2 + 1.0
	if (n - own) % 2 == 1:
		return -place
	return place


func _count_extra() -> int:
	return int(player.stats.get_bonus(PlayerStats.Bonus.PROJECTILES))


## What each of `shown` extra projectiles deals, so that none is lost.
func _get_extra_share(shown: int) -> float:
	return EXTRA_SHARE * _count_extra() / maxi(shown, 1)


## Books the repeats that take the place of extra projectiles. `wait` is the
## time until the ability fires again.
func _plan_repeats(wait: float) -> void:
	if adds_projectiles() or _count_extra() == 0:
		return
	_repeats_left = clampi(floori(wait / _REPEAT_GAP), 1, get_extra_count())
	_repeat_share = _get_extra_share(_repeats_left)
	_repeat_gap = minf(_REPEAT_GAP, wait / (_repeats_left + 1))
	_repeat_wait = _repeat_gap


func _step_repeats(delta: float) -> void:
	if _repeats_left <= 0:
		return
	_repeat_wait -= delta
	if _repeat_wait > 0.0:
		return
	_repeats_left -= 1
	_repeat_wait = _repeat_gap
	shot_share = _repeat_share
	_repeat()
	shot_share = 1.0


## Override if an extra projectile should do less than fire the ability again.
func _repeat() -> void:
	_activate()


## Override: do the ability's effect. Return false if there was no target.
func _activate() -> bool:
	return false


## Override to react to an upgrade, for example to add blades.
func _on_upgraded() -> void:
	pass


## Shorthand for abilities: a finished hit with the player's bonuses,
## marked as dealt by this ability and carrying the ability's status.
func make_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = make_other_hit(definition.school, kind, damage, force)
	_add_own_status(hit)
	return hit


## The same for damage that keeps coming, such as a pool or burning ground. It
## grows with Intelligence instead of Might.
func make_lasting_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = make_other_lasting_hit(definition.school, kind, damage, force)
	_add_own_status(hit)
	return hit


## A hit that belongs to another school, without a status.
func make_other_hit(school: int, kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(kind, damage * _get_strength(), force, school, _get_scale(AbilityGrades.Kind.HIT), _get_scale(AbilityGrades.Kind.OVER_TIME))
	hit.source = definition.id
	return hit


func make_other_lasting_hit(school: int, kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_lasting_hit(kind, damage * _get_strength(), force, school, _get_scale(AbilityGrades.Kind.OVER_TIME))
	hit.source = definition.id
	return hit


## Puts a status on a hit of this ability, with its grade.
func add_status(hit: HitInfo, kind: Status.Kind, time: float, power: float) -> void:
	player.offense.add_status(hit, kind, time, power, _get_scale(AbilityGrades.Kind.OVER_TIME))


## How much longer its states and prisons hold.
func get_hold_scale() -> float:
	return player.stats.get_duration_multiplier() * player.stats.get_state_time_multiplier(_get_scale(AbilityGrades.Kind.OVER_TIME))


func _add_own_status(hit: HitInfo) -> void:
	add_status(hit, definition.status, value("status_time", 3.0), value("status_power", 0.0))


## Everything of its own that multiplies the ability's damage.
func _get_strength() -> float:
	return shot_share * get_overflow() * (1.0 + EXTRA_RANK_SHARE * extra_ranks)


func _get_scale(kind: AbilityGrades.Kind) -> float:
	return AbilityGrades.SCALES[_grades[kind]]


## The colour of the ability's school, for its effects.
func get_color() -> Color:
	return Schools.color_of(definition.school)


## A radius or size with the player's area bonus, and for a Blade ability the
## bonus of a row of beheadings.
func scaled_area(size: float) -> float:
	if definition.school == Schools.School.BLADE:
		size *= player.offense.cut_length
	return size * player.stats.get_area_multiplier()


func _count_rank() -> int:
	var total: int = 1
	for stat: String in _steps:
		total += _steps[stat]
	return total
