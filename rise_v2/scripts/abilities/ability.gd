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
## The tier decides what the ability does and how many ranks it can hold.
## What it gained at each tier is in get_milestones(). A script asks for a
## switch with is_on("cuts_walls"). See AbilityTier and AbilityMilestone.

## Seconds until an ability fires again when Blood Price repeats it.
const _ECHO_DELAY: float = 0.25

var definition: AbilityDefinition
var player: PlayerController
## 1 when first picked, plus one for every upgrade step taken.
var rank: int = 1
var tier: AbilityTier.Tier = AbilityTier.Tier.COMMON
## How many of its tiers were bought with cards. See lift_tier().
var bought_tiers: int = 0
## Its name after a class has remade it, for example "Hellfire". Empty for
## an ability with its own name.
var new_name: String = ""

var _cooldown_left: float = 0.6
## Steps taken of each upgrade, by stat name.
var _steps: Dictionary = {}
var _values: Dictionary = {}
## What the ability gained at each tier, oldest first.
var _milestones: Array[AbilityMilestone] = []


## Called by AbilityLoadout before the node enters the scene.
func setup(ability_definition: AbilityDefinition, owner_player: PlayerController) -> void:
	definition = ability_definition
	player = owner_player
	name = String(ability_definition.id).to_pascal_case()
	_values = definition.get_values(_steps, _milestones)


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
	var next: int = definition.get_next_tier(tier, player.fusions.get_held())
	if next > AbilityTier.HIGHEST_BY_CARD:
		return -1
	return next


## True when no card can improve it any more.
func is_maxed() -> bool:
	return is_capped() and get_next_tier() == -1


## Raises the tier. Anything there is no choice about is gained at once.
## The rest is owed: see get_owed_options().
func set_tier(new_tier: int) -> void:
	tier = maxi(tier, new_tier) as AbilityTier.Tier
	for step in range(1, tier + 1):
		var options: Array[AbilityMilestone] = definition.get_options(step, player.fusions.get_held())
		if options.size() == 1 and not _has_gained(step):
			_milestones.append(options[0])
	refresh()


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
			var options: Array[AbilityMilestone] = definition.get_options(step, player.fusions.get_held())
			if not options.is_empty():
				return options
	return []


## A Fusion transformation the ability could take now, or null. Used for
## an ability that was already Epic when its Fusion was unlocked.
func get_open_transformation() -> AbilityMilestone:
	for form in _milestones:
		if form.fusion != &"":
			return null
	for form in definition.milestones:
		if form.fusion in player.fusions.get_held() and form.fusion != &"" and form.tier <= tier:
			return form
	return null


func choose_milestone(form: AbilityMilestone) -> void:
	_milestones.append(form)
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
	_values = definition.get_values(_steps, _milestones)
	rank = _count_rank()
	_on_upgraded()


## Ends the cooldown at once.
func make_ready() -> void:
	_cooldown_left = 0.0


## 0 when the ability is about to fire, 1 just after it fired.
func get_cooldown_ratio() -> float:
	var cooldown: float = value("cooldown", 1.0)
	return clampf(_cooldown_left / cooldown, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta * player.stats.get_school_rate(definition.school)
	if _cooldown_left > 0.0:
		return
	if _activate():
		_fire_from_second_place()
		player.offense.report_fired(self)
		_cooldown_left = value("cooldown", 1.0)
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


## Override: do the ability's effect. Return false if there was no target.
func _activate() -> bool:
	return false


## Override to react to an upgrade, for example to add blades.
func _on_upgraded() -> void:
	pass


## Shorthand for abilities: a finished hit with the player's bonuses,
## marked as dealt by this ability and carrying the ability's status.
func make_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(kind, damage, force, definition.school)
	hit.source = definition.id
	player.offense.add_status(hit, definition.status, value("status_time", 3.0), value("status_power", 0.0))
	return hit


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
