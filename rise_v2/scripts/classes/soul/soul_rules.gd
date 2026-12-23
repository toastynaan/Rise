class_name SoulRules
extends BladeRules
## Runs the Soul passives and class steps, and sets the line at which Marked
## enemies fade.
##
## Add as a child of Player, named "SoulRules". It expects siblings named
## "Traits" and "Abilities". A trait listed in SOUL_RULES has a script that
## lives here as a child node while the player has it.
##
## The line is raised by the ranks of Soul Devour and by Gluttony, for every
## Soul power. weary_flesh lifts it for enemies with a state of another
## school.
##
## Handled elsewhere: soul_feast in Souls; full_harvest, nothing_wasted and
## the_pale_reaper in reap.gd; borrowed_curse, crossfire and two_bodies in
## divided_soul.gd; the_way_back in SoulDoubles; beside_yourself in
## spirit_doppelganger.gd.

const SOUL_RULES: Dictionary = {
	&"death_dominion": preload("res://scripts/abilities/death_dominion/death_dominion_rule.gd"),
	&"out_of_body": preload("res://scripts/abilities/out_of_body/out_of_body_rule.gd"),
	&"death_warrant": preload("res://scripts/abilities/death_warrant/death_warrant_rule.gd"),
	&"death_knell": preload("res://scripts/classes/soul/death_knell.gd"),
	&"the_toll": preload("res://scripts/classes/soul/the_toll.gd"),
	&"deaths_due": preload("res://scripts/classes/soul/deaths_due.gd"),
	&"divided_soul": preload("res://scripts/classes/soul/divided_soul.gd"),
	&"devouring_abyss": preload("res://scripts/abilities/devouring_abyss/abyss_rule.gd"),
}
const LOOSED_DAMAGE: float = 4.0
const _DEVOUR: StringName = &"soul_devour"
const _WEARY_LINE: float = 0.4

var _was_restless: bool = false


## A finished Soul hit that Marks, for a class step.
static func make_hit(player: PlayerController, source: StringName, damage: float, force: float = 0.0) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.SOUL)
	hit.source = source
	player.offense.add_status(hit, Status.Kind.MARKED, MarkRules.MARK_TIME, MarkRules.MARK_POWER)
	return hit


## The hit of a loosed soul. See SoulFlights.
static func make_loosed(player: PlayerController) -> HitInfo:
	return make_hit(player, Souls.LOOSED, LOOSED_DAMAGE)


func _get_rules() -> Dictionary:
	return SOUL_RULES


func _physics_process(_delta: float) -> void:
	var marks: MarkRules = MarkRules.find(self)
	if marks == null:
		return
	marks.line = _get_line()
	marks.weary_line = _WEARY_LINE if _traits.has(&"weary_flesh") else 0.0
	var is_restless: bool = _traits.has(&"restless_souls")
	if is_restless or _was_restless:
		SoulFlights.of(self).is_restless = is_restless
	_was_restless = is_restless


func _get_line() -> float:
	for ability in (get_parent() as PlayerController).loadout.get_abilities():
		if ability.definition.id == _DEVOUR:
			return clampf(ability.value("line", MarkRules.BASE_LINE), MarkRules.BASE_LINE, MarkRules.MOST_LINE)
	return MarkRules.BASE_LINE
